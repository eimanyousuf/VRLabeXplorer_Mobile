import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';

/// English -> Urdu for practical content — a port of the website's
/// `translateToUrdu.ts` + `getPracticalWithUrdu()`.
///
/// A practical document keeps its Urdu in `*_ur` fields (`title_ur`,
/// `aim_ur`, …). The first time a practical is opened and those are
/// missing, they are translated through the translation API and cached
/// back on the document, so every later reader — on the website or the
/// app — gets the Urdu instantly.
class PracticalTranslationService {
  PracticalTranslationService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  /// The website's `BACKEND_URL` in `translateToUrdu.ts` (moved from
  /// `translate-api-sage` to `translate-api-rouge`).
  static const String _backendUrl =
      'https://translate-api-rouge.vercel.app/api/translate';

  /// Website: `URDU_TRANSLATABLE_FIELDS`.
  static const List<String> translatableFields = [
    'title',
    'description',
    'aim',
    'apparatus',
    'procedure',
    'observations',
    'precautions',
    'conclusion',
  ];

  static final RegExp _urduScript = RegExp(r'[\u0600-\u06FF\u0750-\u077F]');

  static bool looksLikeUrdu(String? text) =>
      _urduScript.hasMatch(text ?? '');

  /// Website: `isUrduTranslationComplete`.
  static bool isTranslationComplete(Map<String, dynamic> data) {
    for (final field in translatableFields) {
      final source = data[field]?.toString().trim() ?? '';
      if (source.isEmpty) continue;

      if (!looksLikeUrdu(data['${field}_ur']?.toString())) return false;
    }

    return true;
  }

  /// One piece of text to Urdu; falls back to the original English if the
  /// service is down, so the student never sees a blank card.
  Future<String> translateToUrdu(String text) async {
    if (text.trim().isEmpty) return '';

    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 15);

    try {
      final request = await client
          .postUrl(Uri.parse(_backendUrl))
          .timeout(const Duration(seconds: 15));

      request.headers.contentType = ContentType.json;
      request.write(jsonEncode({'text': text}));

      final response =
      await request.close().timeout(const Duration(seconds: 15));
      final body = await response
          .transform(utf8.decoder)
          .join()
          .timeout(const Duration(seconds: 15));

      final decoded = jsonDecode(body);
      final translated =
      decoded is Map ? decoded['translated']?.toString() : null;

      return (translated != null && translated.trim().isNotEmpty)
          ? translated
          : text;
    } catch (_) {
      return text;
    } finally {
      client.close(force: true);
    }
  }

  /// Returns [data] plus its `_ur` fields, translating (and caching on the
  /// document) when they aren't there yet. Never throws — on any failure
  /// the English document comes back unchanged.
  Future<Map<String, dynamic>> ensureUrdu(
      String practicalId,
      Map<String, dynamic> data,
      ) async {
    if (data['translationStatus'] == 'done' && isTranslationComplete(data)) {
      return data;
    }

    try {
      final translated = await Future.wait(
        translatableFields.map(
              (field) => translateToUrdu(data[field]?.toString() ?? ''),
        ),
      );

      final urduFields = <String, dynamic>{
        for (var i = 0; i < translatableFields.length; i++)
          '${translatableFields[i]}_ur': translated[i],
      };

      final looksReal = translatableFields.any((field) {
        final source = data[field]?.toString().trim() ?? '';
        if (source.isEmpty) return false;
        return looksLikeUrdu(urduFields['${field}_ur']?.toString());
      });

      if (looksReal && practicalId.isNotEmpty) {
        try {
          await _firestore.collection('practicals').doc(practicalId).update({
            ...urduFields,
            'translationStatus': 'done',
          });
        } catch (_) {
          // Caching is a bonus; the translation itself is still shown.
        }

        return {...data, ...urduFields, 'translationStatus': 'done'};
      }

      // The service answered with the English unchanged — show it, but
      // don't cache it as a finished translation.
      return {...data, ...urduFields};
    } catch (_) {
      return data;
    }
  }
}
