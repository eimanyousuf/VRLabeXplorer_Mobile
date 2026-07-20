class ChatbotService {
  const ChatbotService();

  Future<String> sendMessage({
    required String message,
    required List<Map<String, String>> history,
  }) async {
    await Future<void>.delayed(
      const Duration(milliseconds: 900),
    );

    return '''
The AI chatbot interface is working, but the secure chatbot backend has not been deployed yet.

Your question was:

"$message"

Once the Node/Express backend is deployed, this screen will connect to the same science assistant used by the LabeXplorer website.
''';
  }
}