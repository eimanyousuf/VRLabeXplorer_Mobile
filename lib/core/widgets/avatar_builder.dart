import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Full custom avatar builder — a faithful port of the website's
/// Bitmoji-style system (Avatarpicker.tsx): same categories, same
/// option lists, same palettes, and the character itself is drawn from
/// the exact same shape coordinates (ellipses/circles/quadratic-bezier
/// paths on a 200x200 canvas), not a loose visual approximation.
///
/// Stored as `builder:` + a small JSON string in the `avatarUrl`
/// Firestore field — same convention the website uses, so an avatar
/// built here (or on the website) renders correctly on either.

// ════════════════════════════════════════════════════════════════════
// CONFIG
// ════════════════════════════════════════════════════════════════════

class AvatarConfig {
  const AvatarConfig({
    required this.skin,
    required this.hair,
    required this.hairColor,
    required this.headwear,
    required this.eyes,
    required this.eyebrows,
    required this.mouth,
    required this.facialHair,
    required this.glasses,
    required this.outfitShape,
    required this.outfitColor,
    required this.bg,
  });

  final String skin;
  final String hair;
  final String hairColor;
  final String headwear;
  final String eyes;
  final String eyebrows;
  final String mouth;
  final String facialHair;
  final String glasses;
  final String outfitShape;
  final String outfitColor;
  final int bg;

  static const AvatarConfig fallback = AvatarConfig(
    skin: 'medium',
    hair: 'short',
    hairColor: 'brown',
    headwear: 'none',
    eyes: 'happy',
    eyebrows: 'straight',
    mouth: 'smile',
    facialHair: 'none',
    glasses: 'none',
    outfitShape: 'tee',
    outfitColor: 'indigo',
    bg: 0,
  );

  AvatarConfig copyWith({
    String? skin,
    String? hair,
    String? hairColor,
    String? headwear,
    String? eyes,
    String? eyebrows,
    String? mouth,
    String? facialHair,
    String? glasses,
    String? outfitShape,
    String? outfitColor,
    int? bg,
  }) {
    return AvatarConfig(
      skin: skin ?? this.skin,
      hair: hair ?? this.hair,
      hairColor: hairColor ?? this.hairColor,
      headwear: headwear ?? this.headwear,
      eyes: eyes ?? this.eyes,
      eyebrows: eyebrows ?? this.eyebrows,
      mouth: mouth ?? this.mouth,
      facialHair: facialHair ?? this.facialHair,
      glasses: glasses ?? this.glasses,
      outfitShape: outfitShape ?? this.outfitShape,
      outfitColor: outfitColor ?? this.outfitColor,
      bg: bg ?? this.bg,
    );
  }

  Map<String, dynamic> toJson() => {
    'skin': skin,
    'hair': hair,
    'hairColor': hairColor,
    'headwear': headwear,
    'eyes': eyes,
    'eyebrows': eyebrows,
    'mouth': mouth,
    'facialHair': facialHair,
    'glasses': glasses,
    'outfitShape': outfitShape,
    'outfitColor': outfitColor,
    'bg': bg,
  };

  factory AvatarConfig.fromJson(Map<String, dynamic> json) {
    return AvatarConfig(
      skin: json['skin'] as String? ?? fallback.skin,
      hair: json['hair'] as String? ?? fallback.hair,
      hairColor: json['hairColor'] as String? ?? fallback.hairColor,
      headwear: json['headwear'] as String? ?? fallback.headwear,
      eyes: json['eyes'] as String? ?? fallback.eyes,
      eyebrows: json['eyebrows'] as String? ?? fallback.eyebrows,
      mouth: json['mouth'] as String? ?? fallback.mouth,
      facialHair:
      json['facialHair'] as String? ?? fallback.facialHair,
      glasses: json['glasses'] as String? ?? fallback.glasses,
      outfitShape:
      json['outfitShape'] as String? ?? fallback.outfitShape,
      outfitColor:
      json['outfitColor'] as String? ?? fallback.outfitColor,
      bg: (json['bg'] as num?)?.toInt() ?? fallback.bg,
    );
  }

  /// Parses a Firestore avatarUrl value; returns null if it isn't a
  /// `builder:` config (real image, preset, or empty).
  static AvatarConfig? parse(String? avatarUrl) {
    if (avatarUrl == null || !avatarUrl.startsWith('builder:')) {
      return null;
    }
    try {
      final decoded = jsonDecode(
        avatarUrl.substring('builder:'.length),
      ) as Map<String, dynamic>;
      return AvatarConfig.fromJson(decoded);
    } catch (_) {
      return null;
    }
  }

  String toAvatarUrl() => 'builder:${jsonEncode(toJson())}';

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AvatarConfig &&
        other.skin == skin &&
        other.hair == hair &&
        other.hairColor == hairColor &&
        other.headwear == headwear &&
        other.eyes == eyes &&
        other.eyebrows == eyebrows &&
        other.mouth == mouth &&
        other.facialHair == facialHair &&
        other.glasses == glasses &&
        other.outfitShape == outfitShape &&
        other.outfitColor == outfitColor &&
        other.bg == bg;
  }

  @override
  int get hashCode => Object.hash(
    skin,
    hair,
    hairColor,
    headwear,
    eyes,
    eyebrows,
    mouth,
    facialHair,
    glasses,
    outfitShape,
    outfitColor,
    bg,
  );
}

// ════════════════════════════════════════════════════════════════════
// PALETTES & OPTION LISTS — mirrors the website exactly
// ════════════════════════════════════════════════════════════════════

class AvatarSwatch {
  const AvatarSwatch(this.id, this.color);
  final String id;
  final Color color;
}

const List<AvatarSwatch> kSkinTones = [
  AvatarSwatch('porcelain', Color(0xFFFFE0C7)),
  AvatarSwatch('fair', Color(0xFFF1C27D)),
  AvatarSwatch('light', Color(0xFFE0AC69)),
  AvatarSwatch('medium', Color(0xFFC68642)),
  AvatarSwatch('tan', Color(0xFF8D5524)),
  AvatarSwatch('deep', Color(0xFF4A2C17)),
];

const List<AvatarSwatch> kHairColors = [
  AvatarSwatch('black', Color(0xFF241C15)),
  AvatarSwatch('darkbrown', Color(0xFF3B2A1E)),
  AvatarSwatch('brown', Color(0xFF6B4423)),
  AvatarSwatch('chestnut', Color(0xFF8B5E3C)),
  AvatarSwatch('blonde', Color(0xFFD9B382)),
  AvatarSwatch('auburn', Color(0xFFA6472A)),
  AvatarSwatch('gray', Color(0xFFB8B8B8)),
  AvatarSwatch('blue', Color(0xFF4A90D9)),
  AvatarSwatch('pink', Color(0xFFE195C4)),
];

const List<AvatarSwatch> kOutfitColors = [
  AvatarSwatch('indigo', Color(0xFF4F46E5)),
  AvatarSwatch('teal', Color(0xFF0D9488)),
  AvatarSwatch('rose', Color(0xFFE11D48)),
  AvatarSwatch('amber', Color(0xFFD97706)),
  AvatarSwatch('emerald', Color(0xFF059669)),
  AvatarSwatch('slate', Color(0xFF475569)),
  AvatarSwatch('violet', Color(0xFF7C3AED)),
  AvatarSwatch('sky', Color(0xFF0284C7)),
];

/// Same 10 Tailwind gradients as the website's BACKGROUNDS array.
const List<List<Color>> kAvatarBackgrounds = [
  [Color(0xFF3B82F6), Color(0xFF4F46E5)],
  [Color(0xFF10B981), Color(0xFF0D9488)],
  [Color(0xFFF97316), Color(0xFFDB2777)],
  [Color(0xFFA855F7), Color(0xFF7C3AED)],
  [Color(0xFFF43F5E), Color(0xFFDC2626)],
  [Color(0xFF06B6D4), Color(0xFF2563EB)],
  [Color(0xFFF59E0B), Color(0xFFEA580C)],
  [Color(0xFF14B8A6), Color(0xFF16A34A)],
  [Color(0xFF64748B), Color(0xFF374151)],
  [Color(0xFFD946EF), Color(0xFFDB2777)],
];

const List<String> kHairStyles = [
  'bald', 'buzz', 'short', 'wavy', 'curly', 'afro', 'long', 'ponytail', 'bun',
];
const List<String> kHeadwearStyles = [
  'none', 'cap', 'gradcap', 'headband', 'hijab', 'beanie',
];
const List<String> kEyeStyles = [
  'dot', 'happy', 'sleepy', 'wink', 'wide',
];
const List<String> kEyebrowStyles = [
  'straight', 'arched', 'thick', 'soft',
];
const List<String> kMouthStyles = [
  'smile', 'grin', 'neutral', 'open', 'smirk',
];
const List<String> kFacialHairStyles = [
  'none', 'mustache', 'goatee', 'beard', 'stubble',
];
const List<String> kGlassesStyles = [
  'none', 'round', 'square', 'sunglasses',
];
const List<String> kOutfitShapes = ['tee', 'polo', 'blazer'];

const Map<String, Color> kHeadwearColors = {
  'cap': Color(0xFF2C3E50),
  'gradcap': Color(0xFF1F2937),
  'beanie': Color(0xFF7C2D3E),
};

Color _colorFor(List<AvatarSwatch> list, String id) {
  for (final swatch in list) {
    if (swatch.id == id) {
      return swatch.color;
    }
  }
  return list.first.color;
}

Color _shade(Color color, double amount) {
  final hsl = HSLColor.fromColor(color);
  final lightness = (hsl.lightness + amount).clamp(0.0, 1.0);
  return hsl.withLightness(lightness).toColor();
}

AvatarConfig randomAvatarConfig() {
  final random = math.Random();
  T pick<T>(List<T> list) => list[random.nextInt(list.length)];

  return AvatarConfig(
    skin: pick(kSkinTones).id,
    hair: pick(kHairStyles),
    hairColor: pick(kHairColors).id,
    headwear: pick(kHeadwearStyles),
    eyes: pick(kEyeStyles),
    eyebrows: pick(kEyebrowStyles),
    mouth: pick(kMouthStyles),
    facialHair: pick(kFacialHairStyles),
    glasses: pick(kGlassesStyles),
    outfitShape: pick(kOutfitShapes),
    outfitColor: pick(kOutfitColors).id,
    bg: random.nextInt(kAvatarBackgrounds.length),
  );
}

// ════════════════════════════════════════════════════════════════════
// PAINTER — ported 1:1 from CharacterAvatar's SVG (viewBox 0 0 200 200)
// ════════════════════════════════════════════════════════════════════

class CharacterAvatarPainter extends CustomPainter {
  CharacterAvatarPainter(this.config);

  final AvatarConfig config;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 200;
    canvas.save();
    canvas.scale(s, s);

    final skin = _colorFor(kSkinTones, config.skin);
    final hairColor = _colorFor(kHairColors, config.hairColor);
    final outfitColor = _colorFor(kOutfitColors, config.outfitColor);
    final isHijab = config.headwear == 'hijab';

    _paintOutfit(canvas, config.outfitShape, outfitColor);

    canvas.drawRect(
      const Rect.fromLTWH(88, 104, 24, 34),
      Paint()..color = skin,
    );

    if (!isHijab) {
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(59, 80), width: 16, height: 22),
        Paint()..color = skin,
      );
      canvas.drawOval(
        Rect.fromCenter(
            center: const Offset(141, 80), width: 16, height: 22),
        Paint()..color = skin,
      );
    }

    if (isHijab) {
      final hijabPath = Path()
        ..moveTo(100, 20)
        ..cubicTo(62, 20, 44, 52, 44, 92)
        ..lineTo(44, 148)
        ..lineTo(156, 148)
        ..lineTo(156, 92)
        ..cubicTo(156, 52, 138, 20, 100, 20)
        ..close();
      canvas.drawPath(hijabPath, Paint()..color = hairColor);
    }

    if (!isHijab && config.hair == 'afro') {
      canvas.drawCircle(
        const Offset(100, 72),
        58,
        Paint()..color = hairColor,
      );
    }

    canvas.drawCircle(
      const Offset(100, 76),
      42,
      Paint()..color = skin,
    );

    if (config.facialHair != 'none') {
      _paintFacialHair(canvas, config.facialHair, hairColor);
    }

    _paintEyebrows(canvas, config.eyebrows, hairColor);
    _paintEyes(canvas, config.eyes);
    _paintMouth(canvas, config.mouth);

    if (!isHijab) {
      _paintHairFront(canvas, config.hair, hairColor);
    }

    if (!isHijab && config.headwear != 'none') {
      final headwearColor = config.headwear == 'headband'
          ? outfitColor
          : (kHeadwearColors[config.headwear] ?? hairColor);
      _paintHeadwear(canvas, config.headwear, headwearColor);
    }

    _paintGlasses(canvas, config.glasses);

    canvas.restore();
  }

  void _paintOutfit(Canvas canvas, String shape, Color color) {
    final dark = _shade(color, -0.22);

    final base = Path()
      ..moveTo(15, 200)
      ..cubicTo(15, 155, 55, 136, 100, 136)
      ..cubicTo(145, 136, 185, 155, 185, 200)
      ..close();
    canvas.drawPath(base, Paint()..color = color);

    if (shape == 'polo') {
      final leftCollar = Path()
        ..moveTo(80, 138)
        ..lineTo(100, 158)
        ..lineTo(92, 138)
        ..close();
      final rightCollar = Path()
        ..moveTo(120, 138)
        ..lineTo(100, 158)
        ..lineTo(108, 138)
        ..close();
      canvas.drawPath(leftCollar, Paint()..color = dark);
      canvas.drawPath(rightCollar, Paint()..color = dark);
      canvas.drawCircle(
          const Offset(100, 168), 2.5, Paint()..color = dark);
      canvas.drawCircle(
          const Offset(100, 178), 2.5, Paint()..color = dark);
    } else if (shape == 'blazer') {
      final leftLapel = Path()
        ..moveTo(70, 140)
        ..lineTo(100, 200)
        ..lineTo(100, 150)
        ..close();
      final rightLapel = Path()
        ..moveTo(130, 140)
        ..lineTo(100, 200)
        ..lineTo(100, 150)
        ..close();
      canvas.drawPath(leftLapel, Paint()..color = dark);
      canvas.drawPath(rightLapel, Paint()..color = dark);
      canvas.drawRect(
        const Rect.fromLTWH(94, 150, 12, 50),
        Paint()..color = Colors.white,
      );
    }
  }

  void _paintHairFront(Canvas canvas, String style, Color color) {
    final paint = Paint()..color = color;

    switch (style) {
      case 'buzz':
        canvas.drawOval(
          Rect.fromCenter(
              center: const Offset(100, 36), width: 86, height: 44),
          paint,
        );
        break;
      case 'short':
        canvas.drawOval(
          Rect.fromCenter(
              center: const Offset(100, 33), width: 90, height: 50),
          paint,
        );
        canvas.drawOval(
          Rect.fromCenter(
              center: const Offset(60, 58), width: 18, height: 32),
          paint,
        );
        canvas.drawOval(
          Rect.fromCenter(
              center: const Offset(140, 58), width: 18, height: 32),
          paint,
        );
        break;
      case 'wavy':
        canvas.drawOval(
          Rect.fromCenter(
              center: const Offset(100, 32), width: 92, height: 48),
          paint,
        );
        final left = Path()
          ..moveTo(56, 45)
          ..quadraticBezierTo(42, 72, 54, 105)
          ..quadraticBezierTo(64, 95, 60, 70)
          ..close();
        final right = Path()
          ..moveTo(144, 45)
          ..quadraticBezierTo(158, 72, 146, 105)
          ..quadraticBezierTo(136, 95, 140, 70)
          ..close();
        canvas.drawPath(left, paint);
        canvas.drawPath(right, paint);
        break;
      case 'curly':
        const bumps = [
          [62.0, 34.0, 15.0],
          [84.0, 20.0, 17.0],
          [100.0, 16.0, 18.0],
          [116.0, 20.0, 17.0],
          [138.0, 34.0, 15.0],
          [54.0, 52.0, 13.0],
          [146.0, 52.0, 13.0],
        ];
        for (final bump in bumps) {
          canvas.drawCircle(
            Offset(bump[0], bump[1]),
            bump[2],
            paint,
          );
        }
        break;
      case 'long':
        canvas.drawOval(
          Rect.fromCenter(
              center: const Offset(100, 32), width: 90, height: 48),
          paint,
        );
        canvas.drawOval(
          Rect.fromCenter(
              center: const Offset(57, 100), width: 26, height: 88),
          paint,
        );
        canvas.drawOval(
          Rect.fromCenter(
              center: const Offset(143, 100), width: 26, height: 88),
          paint,
        );
        break;
      case 'ponytail':
        canvas.drawOval(
          Rect.fromCenter(
              center: const Offset(100, 34), width: 90, height: 48),
          paint,
        );
        canvas.drawOval(
          Rect.fromCenter(
              center: const Offset(60, 58), width: 16, height: 28),
          paint,
        );
        canvas.drawOval(
          Rect.fromCenter(
              center: const Offset(140, 58), width: 16, height: 28),
          paint,
        );
        final tail = Path()
          ..moveTo(146, 40)
          ..quadraticBezierTo(172, 58, 163, 112)
          ..quadraticBezierTo(150, 106, 149, 68)
          ..close();
        canvas.drawPath(tail, paint);
        break;
      case 'bun':
        canvas.drawOval(
          Rect.fromCenter(
              center: const Offset(100, 35), width: 88, height: 46),
          paint,
        );
        canvas.drawOval(
          Rect.fromCenter(
              center: const Offset(60, 58), width: 16, height: 26),
          paint,
        );
        canvas.drawOval(
          Rect.fromCenter(
              center: const Offset(140, 58), width: 16, height: 26),
          paint,
        );
        canvas.drawCircle(const Offset(100, 14), 14, paint);
        break;
      default:
        break;
    }
  }

  void _paintHeadwear(Canvas canvas, String style, Color color) {
    final paint = Paint()..color = color;

    switch (style) {
      case 'cap':
        canvas.drawOval(
          Rect.fromCenter(
              center: const Offset(100, 36), width: 92, height: 46),
          paint,
        );
        canvas.save();
        canvas.translate(140, 46);
        canvas.rotate(10 * math.pi / 180);
        canvas.drawOval(
          Rect.fromCenter(center: Offset.zero, width: 36, height: 14),
          paint,
        );
        canvas.restore();
        break;
      case 'gradcap':
        canvas.drawRect(const Rect.fromLTWH(58, 28, 84, 9), paint);
        final top = Path()
          ..moveTo(38, 24)
          ..lineTo(100, 7)
          ..lineTo(162, 24)
          ..lineTo(100, 41)
          ..close();
        canvas.drawPath(top, paint);
        canvas.drawLine(
          const Offset(150, 26),
          const Offset(150, 50),
          Paint()
            ..color = color
            ..strokeWidth = 2,
        );
        canvas.drawCircle(
          const Offset(150, 53),
          4,
          Paint()..color = const Color(0xFFD4AF37),
        );
        break;
      case 'headband':
        final band = Path()
          ..moveTo(52, 52)
          ..quadraticBezierTo(100, 26, 148, 52)
          ..lineTo(148, 40)
          ..quadraticBezierTo(100, 16, 52, 40)
          ..close();
        canvas.drawPath(band, paint);
        break;
      case 'beanie':
        canvas.drawOval(
          Rect.fromCenter(
              center: const Offset(100, 36), width: 92, height: 48),
          paint,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(53, 48, 94, 15),
            const Radius.circular(7),
          ),
          paint,
        );
        break;
    }
  }

  void _paintEyes(Canvas canvas, String style) {
    const c = Color(0xFF2B2118);

    switch (style) {
      case 'happy':
        final paint = Paint()
          ..color = c
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round;
        final left = Path()
          ..moveTo(72, 76)
          ..quadraticBezierTo(80, 66, 88, 76);
        final right = Path()
          ..moveTo(112, 76)
          ..quadraticBezierTo(120, 66, 128, 76);
        canvas.drawPath(left, paint);
        canvas.drawPath(right, paint);
        break;
      case 'sleepy':
        final paint = Paint()
          ..color = c
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(
            const Offset(72, 75), const Offset(88, 75), paint);
        canvas.drawLine(
            const Offset(112, 75), const Offset(128, 75), paint);
        break;
      case 'wink':
        final paint = Paint()
          ..color = c
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(
            const Offset(72, 75), const Offset(88, 75), paint);
        canvas.drawCircle(const Offset(120, 74), 6, Paint()..color = c);
        break;
      case 'wide':
        final ring = Paint()
          ..color = c
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2;
        canvas.drawCircle(
            const Offset(80, 74), 8, Paint()..color = Colors.white);
        canvas.drawCircle(const Offset(80, 74), 8, ring);
        canvas.drawCircle(const Offset(80, 74), 4, Paint()..color = c);
        canvas.drawCircle(
            const Offset(120, 74), 8, Paint()..color = Colors.white);
        canvas.drawCircle(const Offset(120, 74), 8, ring);
        canvas.drawCircle(const Offset(120, 74), 4, Paint()..color = c);
        break;
      default:
        canvas.drawCircle(const Offset(80, 74), 6, Paint()..color = c);
        canvas.drawCircle(const Offset(120, 74), 6, Paint()..color = c);
    }
  }

  void _paintEyebrows(Canvas canvas, String style, Color color) {
    switch (style) {
      case 'arched':
        final paint = Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round;
        final left = Path()
          ..moveTo(70, 60)
          ..quadraticBezierTo(80, 52, 90, 58);
        final right = Path()
          ..moveTo(110, 58)
          ..quadraticBezierTo(120, 52, 130, 60);
        canvas.drawPath(left, paint);
        canvas.drawPath(right, paint);
        break;
      case 'thick':
        final paint = Paint()..color = color;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(68, 55, 22, 7),
            const Radius.circular(3),
          ),
          paint,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(110, 55, 22, 7),
            const Radius.circular(3),
          ),
          paint,
        );
        break;
      case 'soft':
        final paint = Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..strokeCap = StrokeCap.round;
        final left = Path()
          ..moveTo(71, 60)
          ..quadraticBezierTo(80, 57, 89, 60);
        final right = Path()
          ..moveTo(111, 60)
          ..quadraticBezierTo(120, 57, 129, 60);
        canvas.drawPath(left, paint);
        canvas.drawPath(right, paint);
        break;
      default:
        final paint = Paint()..color = color;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(70, 58, 20, 4),
            const Radius.circular(2),
          ),
          paint,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(110, 58, 20, 4),
            const Radius.circular(2),
          ),
          paint,
        );
    }
  }

  void _paintMouth(Canvas canvas, String style) {
    switch (style) {
      case 'grin':
        final path = Path()
          ..moveTo(78, 96)
          ..quadraticBezierTo(100, 116, 122, 96)
          ..quadraticBezierTo(100, 106, 78, 96)
          ..close();
        canvas.drawPath(path, Paint()..color = Colors.white);
        canvas.drawPath(
          path,
          Paint()
            ..color = const Color(0xFF5C3A2E)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
        break;
      case 'neutral':
        canvas.drawLine(
          const Offset(86, 102),
          const Offset(114, 102),
          Paint()
            ..color = const Color(0xFF5C3A2E)
            ..strokeWidth = 4
            ..strokeCap = StrokeCap.round,
        );
        break;
      case 'open':
        canvas.drawOval(
          Rect.fromCenter(
              center: const Offset(100, 102), width: 24, height: 18),
          Paint()..color = const Color(0xFF7A3B3B),
        );
        break;
      case 'smirk':
        final path = Path()
          ..moveTo(85, 100)
          ..quadraticBezierTo(105, 106, 116, 96);
        canvas.drawPath(
          path,
          Paint()
            ..color = const Color(0xFF5C3A2E)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4
            ..strokeCap = StrokeCap.round,
        );
        break;
      default:
        final path = Path()
          ..moveTo(82, 98)
          ..quadraticBezierTo(100, 112, 118, 98);
        canvas.drawPath(
          path,
          Paint()
            ..color = const Color(0xFF5C3A2E)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4
            ..strokeCap = StrokeCap.round,
        );
    }
  }

  void _paintFacialHair(Canvas canvas, String style, Color color) {
    final paint = Paint()..color = color;

    switch (style) {
      case 'mustache':
        final path = Path()
          ..moveTo(84, 92)
          ..quadraticBezierTo(100, 86, 116, 92)
          ..quadraticBezierTo(100, 99, 100, 92)
          ..quadraticBezierTo(100, 99, 84, 92)
          ..close();
        canvas.drawPath(path, paint);
        break;
      case 'goatee':
        final path = Path()
          ..moveTo(90, 104)
          ..quadraticBezierTo(100, 124, 110, 104)
          ..quadraticBezierTo(104, 114, 100, 114)
          ..quadraticBezierTo(96, 114, 90, 104)
          ..close();
        canvas.drawPath(path, paint);
        break;
      case 'beard':
        final path = Path()
          ..moveTo(62, 80)
          ..quadraticBezierTo(60, 120, 100, 130)
          ..quadraticBezierTo(140, 120, 138, 80)
          ..quadraticBezierTo(138, 105, 100, 112)
          ..quadraticBezierTo(62, 105, 62, 80)
          ..close();
        canvas.drawPath(path, paint);
        break;
      case 'stubble':
        final path = Path()
          ..moveTo(65, 85)
          ..quadraticBezierTo(64, 115, 100, 124)
          ..quadraticBezierTo(136, 115, 135, 85)
          ..quadraticBezierTo(135, 105, 100, 110)
          ..quadraticBezierTo(65, 105, 65, 85)
          ..close();
        canvas.drawPath(
          path,
          Paint()..color = color.withValues(alpha: 0.35),
        );
        break;
    }
  }

  void _paintGlasses(Canvas canvas, String style) {
    const c = Color(0xFF2B2118);

    switch (style) {
      case 'round':
        final ring = Paint()
          ..color = c
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3;
        final bridge = Paint()
          ..color = c
          ..strokeWidth = 3;
        canvas.drawCircle(const Offset(80, 75), 14, ring);
        canvas.drawCircle(const Offset(120, 75), 14, ring);
        canvas.drawLine(
            const Offset(94, 75), const Offset(106, 75), bridge);
        canvas.drawLine(
            const Offset(66, 72), const Offset(58, 68), bridge);
        canvas.drawLine(
            const Offset(134, 72), const Offset(142, 68), bridge);
        break;
      case 'square':
        final ring = Paint()
          ..color = c
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(66, 63, 28, 22),
            const Radius.circular(4),
          ),
          ring,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(106, 63, 28, 22),
            const Radius.circular(4),
          ),
          ring,
        );
        canvas.drawLine(
          const Offset(94, 74),
          const Offset(106, 74),
          Paint()
            ..color = c
            ..strokeWidth = 3,
        );
        break;
      case 'sunglasses':
        final lens = Paint()..color = const Color(0xFF1A1A1A);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(64, 64, 32, 20),
            const Radius.circular(6),
          ),
          lens,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(104, 64, 32, 20),
            const Radius.circular(6),
          ),
          lens,
        );
        canvas.drawLine(
          const Offset(96, 72),
          const Offset(104, 72),
          Paint()
            ..color = const Color(0xFF1A1A1A)
            ..strokeWidth = 3,
        );
        break;
    }
  }

  @override
  bool shouldRepaint(covariant CharacterAvatarPainter oldDelegate) {
    return oldDelegate.config != config;
  }
}

/// Circular, background-gradient-filled avatar widget — the Flutter
/// equivalent of the website's `<AvatarDisplay>` when rendering a
/// `builder:` config.
class CharacterAvatarWidget extends StatelessWidget {
  const CharacterAvatarWidget({
    super.key,
    required this.config,
    required this.size,
  });

  final AvatarConfig config;
  final double size;

  @override
  Widget build(BuildContext context) {
    final gradientColors =
    kAvatarBackgrounds[config.bg % kAvatarBackgrounds.length];

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradientColors,
        ),
      ),
      child: SizedBox(
        width: size * 0.85,
        height: size * 0.85,
        child: CustomPaint(
          painter: CharacterAvatarPainter(config),
        ),
      ),
    );
  }
}
