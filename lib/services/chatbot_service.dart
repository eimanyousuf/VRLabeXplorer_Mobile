import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// Which portal is asking. The backend uses it to pick the assistant's
/// instructions: the student prompt keeps answers to Class 9 lab work,
/// the teacher prompt also allows lesson planning, grading, rubrics and
/// lab management. Website: `ChatRole` in `chatbotService.ts`.
enum ChatRole {
  student,
  teacher;

  String get wireValue => name; // 'student' | 'teacher'
}

/// Talks to the exact same backend the website uses — a Vercel
/// serverless function that holds the AI key server-side. Same
/// endpoint, same request/response shape, same 30 s timeout and the same
/// fallback texts as the website's `chatbotService.ts`.
class ChatbotService {
  const ChatbotService();

  /// The website's `BACKEND_URL` (moved from `translate-api-sage` to
  /// `translate-api-rouge` when the chatbot was repaired).
  static const String _endpoint =
      'https://translate-api-rouge.vercel.app/api/chat';

  /// The server itself tries for up to ~26 s (retry + backup provider),
  /// so the app waits 30 s — the website's `REQUEST_TIMEOUT_MS`.
  static const Duration _timeout = Duration(seconds: 30);

  // The website sends the last 6 messages as history.
  static const int _maxHistoryMessages = 6;

  static const String _genericError =
      "⚠️ Sorry, I'm having trouble connecting right now. "
      'Please try again in a moment.';

  static const String _offlineError =
      "⚠️ Sorry, I couldn't connect to the assistant right now. "
      'Please check your internet connection and try again.';

  static const String _timeoutError =
      '⚠️ The assistant is taking too long to answer. Please try again.';

  Future<String> sendMessage({
    required String message,
    required List<Map<String, String>> history,
    ChatRole role = ChatRole.student,
  }) async {
    final cleanMessage = message.trim();

    if (cleanMessage.isEmpty) {
      throw const ChatbotException('Please enter a question.');
    }

    final client = HttpClient();
    client.connectionTimeout = _timeout;

    try {
      // ONE overall deadline for connect + send + read (the website uses a
      // single AbortController for the whole request).
      return await _post(client, cleanMessage, history, role)
          .timeout(_timeout);
    } on TimeoutException {
      return _timeoutError;
    } catch (_) {
      // Network failure, malformed response, etc.
      return _offlineError;
    } finally {
      client.close(force: true);
    }
  }

  Future<String> _post(
      HttpClient client,
      String message,
      List<Map<String, String>> history,
      ChatRole role,
      ) async {
    final request = await client.postUrl(Uri.parse(_endpoint));
    request.headers.set(
      HttpHeaders.contentTypeHeader,
      'application/json; charset=utf-8',
    );
    request.write(
      jsonEncode({
        'message': message,
        'history': _sanitizeHistory(_trimHistory(history)),
        'role': role.wireValue,
      }),
    );

    final response = await request.close();
    final body = await response.transform(utf8.decoder).join();

    Object? decoded;
    try {
      decoded = jsonDecode(body);
    } catch (_) {
      decoded = null;
    }

    final reply = decoded is Map ? decoded['reply'] : null;

    if (response.statusCode < 200 || response.statusCode >= 300) {
      // The server answers a failure with a short, friendly `reply`
      // (e.g. "The AI assistant is busy right now…") — show it, exactly as
      // the website does; otherwise the generic message.
      return reply is String && reply.trim().isNotEmpty
          ? reply.trim()
          : _genericError;
    }

    if (reply is String && reply.trim().isNotEmpty) {
      return reply.trim();
    }

    return role == ChatRole.teacher
        ? "I'm not sure how to respond to that. Could you rephrase your "
        'question about lab teaching or assessment?'
        : "I'm not sure how to respond to that. Could you rephrase your "
        'question about the lab practicals?';
  }

  List<Map<String, String>> _trimHistory(
      List<Map<String, String>> history,
      ) {
    if (history.length <= _maxHistoryMessages) {
      return history;
    }

    return history.sublist(history.length - _maxHistoryMessages);
  }

  /// Website: `sanitizeHistory` — drops empty messages and any bot
  /// message at the very start (the greeting), because the conversation
  /// the AI sees must begin with a *user* turn.
  List<Map<String, String>> _sanitizeHistory(
      List<Map<String, String>> history,
      ) {
    final cleaned = history
        .where((m) => (m['text'] ?? '').trim().isNotEmpty)
        .toList();

    while (cleaned.isNotEmpty && cleaned.first['role'] == 'model') {
      cleaned.removeAt(0);
    }

    return cleaned;
  }
}

class ChatbotException implements Exception {
  const ChatbotException(this.message);

  final String message;

  @override
  String toString() => message;
}
