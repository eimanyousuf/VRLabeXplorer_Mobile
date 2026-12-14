import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

/// A tiny, dependency-free `.xlsx` (Office Open XML) writer — just enough
/// for the Teacher progress report: several sheets with styled cells,
/// merged cells, custom column widths / row heights and frozen header
/// rows. Output opens in Excel, Google Sheets, Numbers and LibreOffice.

// ============================================================
// STYLE
// ============================================================

/// One cell format. Colours are ARGB hex strings such as `FF166534`.
class XlsxStyle {
  const XlsxStyle({
    this.bold = false,
    this.italic = false,
    this.fontSize = 11,
    this.fontColor,
    this.fillColor,
    this.border = false,
    this.horizontal,
    this.vertical,
    this.wrapText = false,
    this.indent = 0,
    this.numberFormat,
  });

  final bool bold;
  final bool italic;
  final int fontSize;
  final String? fontColor;
  final String? fillColor;

  /// Thin border on all four sides, in [XlsxWorkbook.borderColor].
  final bool border;

  /// left | center | right
  final String? horizontal;

  /// top | center | bottom
  final String? vertical;
  final bool wrapText;
  final int indent;

  /// A custom number format code, e.g. `0"%"`.
  final String? numberFormat;

  String get _key => [
    bold,
    italic,
    fontSize,
    fontColor,
    fillColor,
    border,
    horizontal,
    vertical,
    wrapText,
    indent,
    numberFormat,
  ].join('|');
}

// ============================================================
// CELLS, ROWS, SHEETS
// ============================================================

class XlsxCell {
  const XlsxCell(this.value, {this.style});

  /// A [String], a [num], or null for an empty (but styled) cell.
  final Object? value;
  final XlsxStyle? style;
}

class XlsxRow {
  const XlsxRow(this.cells, {this.height});

  final List<XlsxCell> cells;

  /// Row height in points (null = default).
  final double? height;
}

class XlsxSheet {
  XlsxSheet({
    required this.name,
    required this.columnWidths,
    required this.rows,
    this.merges = const [],
    this.frozenRows = 0,
  });

  /// Max 31 characters, none of  \ / ? * [ ] :
  final String name;

  /// Width of each column in characters.
  final List<double> columnWidths;
  final List<XlsxRow> rows;

  /// Merged ranges, e.g. `A1:J1`.
  final List<String> merges;

  /// Number of rows to keep visible while scrolling (0 = none).
  final int frozenRows;
}

// ============================================================
// WORKBOOK
// ============================================================

class XlsxWorkbook {
  XlsxWorkbook({
    required this.sheets,
    this.creator = 'VR LabExplorer',
    this.borderColor = 'FFA7F3D0',
    DateTime? created,
  }) : created = created ?? DateTime.now().toUtc();

  final List<XlsxSheet> sheets;
  final String creator;
  final String borderColor;
  final DateTime created;

  // ---------- style tables, filled while the sheets are written ----------

  final List<String> _fonts = [];
  final List<String> _fills = [];
  final List<String> _xfs = [];
  final List<String> _numFormats = [];
  final Map<String, int> _styleIndex = {};

  static const String _ns =
      'http://schemas.openxmlformats.org/spreadsheetml/2006/main';
  static const String _relNs =
      'http://schemas.openxmlformats.org/officeDocument/2006/relationships';
  static const String _xmlHeader =
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>\n';

  /// The finished `.xlsx` file.
  Uint8List build() {
    _resetStyles();

    final sheetXml = [for (final s in sheets) _sheetXml(s)];

    final files = <String, List<int>>{
      '[Content_Types].xml': utf8.encode(_contentTypes()),
      '_rels/.rels': utf8.encode(_rootRels()),
      'docProps/core.xml': utf8.encode(_coreProps()),
      'xl/workbook.xml': utf8.encode(_workbookXml()),
      'xl/_rels/workbook.xml.rels': utf8.encode(_workbookRels()),
      'xl/styles.xml': utf8.encode(_stylesXml()),
      for (var i = 0; i < sheetXml.length; i++)
        'xl/worksheets/sheet${i + 1}.xml': utf8.encode(sheetXml[i]),
    };

    return _zipStored(files);
  }

  // ============================================================
  // STYLES
  // ============================================================

  void _resetStyles() {
    _fonts
      ..clear()
      ..add(_fontXml(
        bold: false,
        italic: false,
        size: 11,
        color: null,
      ));

    // Excel requires fills 0 (none) and 1 (gray125) to exist.
    _fills
      ..clear()
      ..add('<fill><patternFill patternType="none"/></fill>')
      ..add('<fill><patternFill patternType="gray125"/></fill>');

    _numFormats.clear();
    _xfs
      ..clear()
      ..add('<xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/>');
    _styleIndex.clear();
  }

  static String _fontXml({
    required bool bold,
    required bool italic,
    required int size,
    required String? color,
  }) {
    return '<font>'
        '${bold ? '<b/>' : ''}'
        '${italic ? '<i/>' : ''}'
        '<sz val="$size"/>'
        '<color rgb="${color ?? 'FF000000'}"/>'
        '<name val="Calibri"/>'
        '<family val="2"/>'
        '</font>';
  }

  int _indexIn(List<String> table, String xml) {
    final found = table.indexOf(xml);
    if (found >= 0) return found;
    table.add(xml);
    return table.length - 1;
  }

  /// Index of [style] in `cellXfs` (0 = the default format).
  int _styleId(XlsxStyle? style) {
    if (style == null) return 0;

    final known = _styleIndex[style._key];
    if (known != null) return known;

    final fontId = _indexIn(
      _fonts,
      _fontXml(
        bold: style.bold,
        italic: style.italic,
        size: style.fontSize,
        color: style.fontColor,
      ),
    );

    final fillId = style.fillColor == null
        ? 0
        : _indexIn(
      _fills,
      '<fill><patternFill patternType="solid">'
          '<fgColor rgb="${style.fillColor}"/><bgColor indexed="64"/>'
          '</patternFill></fill>',
    );

    var numFmtId = 0;
    if (style.numberFormat != null) {
      final code = _escape(style.numberFormat!);
      final entry = '<numFmt numFmtId="@ID@" formatCode="$code"/>';
      var position = _numFormats.indexWhere(
            (e) => e.contains('formatCode="$code"'),
      );
      if (position < 0) {
        _numFormats.add(entry);
        position = _numFormats.length - 1;
      }
      numFmtId = 164 + position;
    }

    final hasAlignment = style.horizontal != null ||
        style.vertical != null ||
        style.wrapText ||
        style.indent > 0;

    final alignment = hasAlignment
        ? '<alignment'
        '${style.horizontal != null ? ' horizontal="${style.horizontal}"' : ''}'
        '${style.vertical != null ? ' vertical="${style.vertical}"' : ''}'
        '${style.wrapText ? ' wrapText="1"' : ''}'
        '${style.indent > 0 ? ' indent="${style.indent}"' : ''}'
        '/>'
        : '';

    final xf = '<xf numFmtId="$numFmtId" fontId="$fontId" fillId="$fillId" '
        'borderId="${style.border ? 1 : 0}" xfId="0"'
        '${numFmtId != 0 ? ' applyNumberFormat="1"' : ''}'
        ' applyFont="1"'
        '${fillId != 0 ? ' applyFill="1"' : ''}'
        '${style.border ? ' applyBorder="1"' : ''}'
        '${hasAlignment ? ' applyAlignment="1"' : ''}'
        '${hasAlignment ? '>$alignment</xf>' : '/>'}';

    _xfs.add(xf);
    final id = _xfs.length - 1;
    _styleIndex[style._key] = id;
    return id;
  }

  String _stylesXml() {
    final numFmts = _numFormats.isEmpty
        ? ''
        : '<numFmts count="${_numFormats.length}">'
        '${[
      for (var i = 0; i < _numFormats.length; i++)
        _numFormats[i].replaceFirst('@ID@', '${164 + i}'),
    ].join()}'
        '</numFmts>';

    return '$_xmlHeader'
        '<styleSheet xmlns="$_ns">'
        '$numFmts'
        '<fonts count="${_fonts.length}">${_fonts.join()}</fonts>'
        '<fills count="${_fills.length}">${_fills.join()}</fills>'
        '<borders count="2">'
        '<border><left/><right/><top/><bottom/><diagonal/></border>'
        '<border>'
        '<left style="thin"><color rgb="$borderColor"/></left>'
        '<right style="thin"><color rgb="$borderColor"/></right>'
        '<top style="thin"><color rgb="$borderColor"/></top>'
        '<bottom style="thin"><color rgb="$borderColor"/></bottom>'
        '<diagonal/>'
        '</border>'
        '</borders>'
        '<cellStyleXfs count="1">'
        '<xf numFmtId="0" fontId="0" fillId="0" borderId="0"/>'
        '</cellStyleXfs>'
        '<cellXfs count="${_xfs.length}">${_xfs.join()}</cellXfs>'
        '<cellStyles count="1">'
        '<cellStyle name="Normal" xfId="0" builtinId="0"/>'
        '</cellStyles>'
        '</styleSheet>';
  }

  // ============================================================
  // SHEET
  // ============================================================

  String _sheetXml(XlsxSheet sheet) {
    final isFirst = identical(sheet, sheets.first);

    final pane = sheet.frozenRows > 0
        ? '<pane ySplit="${sheet.frozenRows}" '
        'topLeftCell="A${sheet.frozenRows + 1}" '
        'activePane="bottomLeft" state="frozen"/>'
        '<selection pane="bottomLeft"/>'
        : '';

    final cols = sheet.columnWidths.isEmpty
        ? ''
        : '<cols>${[
      for (var i = 0; i < sheet.columnWidths.length; i++)
        '<col min="${i + 1}" max="${i + 1}" '
            'width="${sheet.columnWidths[i]}" customWidth="1"/>',
    ].join()}</cols>';

    final rows = StringBuffer();

    for (var r = 0; r < sheet.rows.length; r++) {
      final row = sheet.rows[r];
      final rowNumber = r + 1;
      final height = row.height == null
          ? ''
          : ' ht="${row.height}" customHeight="1"';

      if (row.cells.isEmpty) {
        rows.write('<row r="$rowNumber"$height/>');
        continue;
      }

      rows.write('<row r="$rowNumber"$height>');

      for (var c = 0; c < row.cells.length; c++) {
        final cell = row.cells[c];
        final ref = '${_columnLetters(c)}$rowNumber';
        final s = _styleId(cell.style);
        final styleAttr = s == 0 ? '' : ' s="$s"';
        final value = cell.value;

        if (value == null) {
          rows.write('<c r="$ref"$styleAttr/>');
        } else if (value is num) {
          rows.write('<c r="$ref"$styleAttr><v>$value</v></c>');
        } else {
          rows.write(
            '<c r="$ref"$styleAttr t="inlineStr">'
                '<is><t xml:space="preserve">${_escape('$value')}</t></is>'
                '</c>',
          );
        }
      }

      rows.write('</row>');
    }

    final merges = sheet.merges.isEmpty
        ? ''
        : '<mergeCells count="${sheet.merges.length}">${[
      for (final m in sheet.merges) '<mergeCell ref="$m"/>',
    ].join()}</mergeCells>';

    return '$_xmlHeader'
        '<worksheet xmlns="$_ns" xmlns:r="$_relNs">'
        '<sheetViews>'
        '<sheetView workbookViewId="0"${isFirst ? ' tabSelected="1"' : ''}>'
        '$pane'
        '</sheetView>'
        '</sheetViews>'
        '<sheetFormatPr defaultRowHeight="15"/>'
        '$cols'
        '<sheetData>$rows</sheetData>'
        '$merges'
        '</worksheet>';
  }

  // ============================================================
  // PACKAGE PARTS
  // ============================================================

  String _contentTypes() {
    return '$_xmlHeader'
        '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
        '<Default Extension="rels" '
        'ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
        '<Default Extension="xml" ContentType="application/xml"/>'
        '<Override PartName="/xl/workbook.xml" '
        'ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>'
        '${[
      for (var i = 0; i < sheets.length; i++)
        '<Override PartName="/xl/worksheets/sheet${i + 1}.xml" '
            'ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>',
    ].join()}'
        '<Override PartName="/xl/styles.xml" '
        'ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>'
        '<Override PartName="/docProps/core.xml" '
        'ContentType="application/vnd.openxmlformats-package.core-properties+xml"/>'
        '</Types>';
  }

  String _rootRels() {
    return '$_xmlHeader'
        '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        '<Relationship Id="rId1" '
        'Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" '
        'Target="xl/workbook.xml"/>'
        '<Relationship Id="rId2" '
        'Type="http://schemas.openxmlformats.org/package/2006/relationships/metadata/core-properties" '
        'Target="docProps/core.xml"/>'
        '</Relationships>';
  }

  String _coreProps() {
    final stamp = created.toIso8601String().split('.').first;

    return '$_xmlHeader'
        '<cp:coreProperties '
        'xmlns:cp="http://schemas.openxmlformats.org/package/2006/metadata/core-properties" '
        'xmlns:dc="http://purl.org/dc/elements/1.1/" '
        'xmlns:dcterms="http://purl.org/dc/terms/" '
        'xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">'
        '<dc:creator>${_escape(creator)}</dc:creator>'
        '<dcterms:created xsi:type="dcterms:W3CDTF">${stamp}Z</dcterms:created>'
        '</cp:coreProperties>';
  }

  String _workbookXml() {
    return '$_xmlHeader'
        '<workbook xmlns="$_ns" xmlns:r="$_relNs">'
        '<bookViews><workbookView/></bookViews>'
        '<sheets>${[
      for (var i = 0; i < sheets.length; i++)
        '<sheet name="${_escape(sheets[i].name)}" '
            'sheetId="${i + 1}" r:id="rId${i + 1}"/>',
    ].join()}</sheets>'
        '</workbook>';
  }

  String _workbookRels() {
    return '$_xmlHeader'
        '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        '${[
      for (var i = 0; i < sheets.length; i++)
        '<Relationship Id="rId${i + 1}" '
            'Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" '
            'Target="worksheets/sheet${i + 1}.xml"/>',
    ].join()}'
        '<Relationship Id="rId${sheets.length + 1}" '
        'Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" '
        'Target="styles.xml"/>'
        '</Relationships>';
  }

  // ============================================================
  // HELPERS
  // ============================================================

  /// 0 -> A, 25 -> Z, 26 -> AA …
  static String _columnLetters(int index) {
    var n = index + 1;
    var letters = '';

    while (n > 0) {
      final rem = (n - 1) % 26;
      letters = String.fromCharCode(65 + rem) + letters;
      n = (n - 1) ~/ 26;
    }

    return letters;
  }

  /// XML-escapes [text] and drops characters XML 1.0 can't contain.
  static String _escape(String text) {
    final buffer = StringBuffer();

    for (final rune in text.runes) {
      final allowed = rune == 0x09 ||
          rune == 0x0A ||
          rune == 0x0D ||
          (rune >= 0x20 && rune <= 0xD7FF) ||
          (rune >= 0xE000 && rune <= 0xFFFD) ||
          (rune >= 0x10000 && rune <= 0x10FFFF);

      if (!allowed) continue;

      switch (rune) {
        case 0x26:
          buffer.write('&amp;');
        case 0x3C:
          buffer.write('&lt;');
        case 0x3E:
          buffer.write('&gt;');
        case 0x22:
          buffer.write('&quot;');
        default:
          buffer.writeCharCode(rune);
      }
    }

    return buffer.toString();
  }
}

// ============================================================
// ZIP (stored / uncompressed) — an .xlsx is a zip of XML parts
// ============================================================

final List<int> _crcTable = List<int>.generate(256, (n) {
  var c = n;
  for (var k = 0; k < 8; k++) {
    c = (c & 1) != 0 ? (0xEDB88320 ^ (c >> 1)) : (c >> 1);
  }
  return c;
});

int _crc32(List<int> bytes) {
  var crc = 0xFFFFFFFF;
  for (final b in bytes) {
    crc = _crcTable[(crc ^ b) & 0xFF] ^ (crc >> 8);
  }
  return crc ^ 0xFFFFFFFF;
}

Uint8List _zipStored(Map<String, List<int>> files) {
  final out = BytesBuilder();
  final central = BytesBuilder();

  final now = DateTime.now();
  final dosTime = (now.hour << 11) | (now.minute << 5) | (now.second ~/ 2);
  final dosYear = math.max(0, math.min(127, now.year - 1980));
  final dosDate = (dosYear << 9) | (now.month << 5) | now.day;

  var offset = 0;

  void u16(BytesBuilder b, int v) =>
      b.add([v & 0xFF, (v >> 8) & 0xFF]);
  void u32(BytesBuilder b, int v) => b.add([
    v & 0xFF,
    (v >> 8) & 0xFF,
    (v >> 16) & 0xFF,
    (v >> 24) & 0xFF,
  ]);

  files.forEach((name, data) {
    final nameBytes = utf8.encode(name);
    final crc = _crc32(data);

    // Local file header
    u32(out, 0x04034b50);
    u16(out, 20); // version needed
    u16(out, 0x0800); // UTF-8 names
    u16(out, 0); // method: stored
    u16(out, dosTime);
    u16(out, dosDate);
    u32(out, crc);
    u32(out, data.length);
    u32(out, data.length);
    u16(out, nameBytes.length);
    u16(out, 0);
    out.add(nameBytes);
    out.add(data);

    // Central directory entry
    u32(central, 0x02014b50);
    u16(central, 20); // version made by
    u16(central, 20); // version needed
    u16(central, 0x0800);
    u16(central, 0);
    u16(central, dosTime);
    u16(central, dosDate);
    u32(central, crc);
    u32(central, data.length);
    u32(central, data.length);
    u16(central, nameBytes.length);
    u16(central, 0); // extra
    u16(central, 0); // comment
    u16(central, 0); // disk
    u16(central, 0); // internal attrs
    u32(central, 0); // external attrs
    u32(central, offset);
    central.add(nameBytes);

    offset += 30 + nameBytes.length + data.length;
  });

  final centralBytes = central.toBytes();

  out.add(centralBytes);

  // End of central directory
  u32(out, 0x06054b50);
  u16(out, 0);
  u16(out, 0);
  u16(out, files.length);
  u16(out, files.length);
  u32(out, centralBytes.length);
  u32(out, offset);
  u16(out, 0);

  return out.toBytes();
}
