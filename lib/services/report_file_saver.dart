import 'package:flutter/services.dart';

/// Where a saved file ended up.
class SavedFile {
  const SavedFile({required this.location, this.uri});

  /// Human-readable place, e.g. `Downloads/Teacher_Progress_Report_….xlsx`.
  final String location;

  /// Content URI the file can be opened with (Android only).
  final String? uri;
}

class FileSaveException implements Exception {
  const FileSaveException(this.message, {this.cancelled = false});

  final String message;

  /// The user dismissed the save dialog — not an error.
  final bool cancelled;

  @override
  String toString() => message;
}

/// Saves a finished file on the phone.
///
///  * Android: written straight into the public **Downloads** folder
///    (MediaStore — no storage permission needed on Android 10+), so it
///    shows up in the Files / Downloads app.
///  * iOS: opens the system sheet whose "Save to Files" action stores the
///    file where the user chooses.
///
/// Implemented by the native code in `MainActivity.kt` / `AppDelegate.swift`
/// over the `com.vrlabexplorer/files` channel.
class ReportFileSaver {
  const ReportFileSaver._();

  static const MethodChannel _channel =
  MethodChannel('com.vrlabexplorer/files');

  static Future<SavedFile> save({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
  }) async {
    try {
      final result = await _channel.invokeMapMethod<String, dynamic>(
        'saveFile',
        {
          'name': fileName,
          'mime': mimeType,
          'bytes': bytes,
        },
      );

      final location = result?['location']?.toString() ?? fileName;
      final uri = result?['uri']?.toString();

      return SavedFile(
        location: location,
        uri: (uri == null || uri.isEmpty) ? null : uri,
      );
    } on MissingPluginException {
      throw const FileSaveException(
        'Saving files is not supported on this device.',
      );
    } on PlatformException catch (error) {
      if (error.code == 'CANCELLED') {
        throw const FileSaveException('Export cancelled.', cancelled: true);
      }

      throw FileSaveException(
        error.message ?? 'The file could not be saved.',
      );
    }
  }

  /// Opens a saved file in an installed app (e.g. Excel, Google Sheets).
  /// Returns false when no app can open it.
  static Future<bool> open({
    required String uri,
    required String mimeType,
  }) async {
    try {
      final opened = await _channel.invokeMethod<bool>(
        'openFile',
        {'uri': uri, 'mime': mimeType},
      );

      return opened ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}
