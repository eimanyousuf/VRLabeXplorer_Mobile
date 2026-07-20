import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../models/chat_message.dart';
import '../../services/chatbot_service.dart';

class StudentChatbotScreen extends StatefulWidget {
  const StudentChatbotScreen({super.key});

  @override
  State<StudentChatbotScreen> createState() {
    return _StudentChatbotScreenState();
  }
}

class _StudentChatbotScreenState
    extends State<StudentChatbotScreen> {
  final ChatbotService _chatbotService =
  const ChatbotService();

  final TextEditingController _messageController =
  TextEditingController();

  final ScrollController _scrollController =
  ScrollController();

  final List<ChatMessage> _messages = [];

  final List<String> _suggestedQuestions = const [
    'Explain acid-base titration.',
    'What precautions should I take in a chemistry lab?',
    'Explain the function of stomata.',
    'How does a simple pendulum work?',
  ];

  bool _isSending = false;

  @override
  void initState() {
    super.initState();

    _messages.add(
      ChatMessage(
        id: 'welcome',
        text:
        'Hello! I am your LabeXplorer AI assistant. '
            'Ask me about Physics, Chemistry, Biology, '
            'virtual experiments, apparatus, procedures, '
            'or lab safety.',
        sender: ChatSender.assistant,
        createdAt: DateTime.now(),
      ),
    );
  }

  Future<void> _sendMessage([
    String? suggestedMessage,
  ]) async {
    if (_isSending) {
      return;
    }

    final message = suggestedMessage?.trim() ??
        _messageController.text.trim();

    if (message.isEmpty) {
      return;
    }

    FocusScope.of(context).unfocus();
    _messageController.clear();

    final userMessage = ChatMessage(
      id: DateTime.now()
          .microsecondsSinceEpoch
          .toString(),
      text: message,
      sender: ChatSender.user,
      createdAt: DateTime.now(),
    );

    setState(() {
      _messages.add(userMessage);
      _isSending = true;
    });

    _scrollToBottom();

    try {
      final reply =
      await _chatbotService.sendMessage(
        message: message,
        history: _buildConversationHistory(),
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _messages.add(
          ChatMessage(
            id: DateTime.now()
                .microsecondsSinceEpoch
                .toString(),
            text: reply,
            sender: ChatSender.assistant,
            createdAt: DateTime.now(),
          ),
        );
      });
    } catch (_) {
      if (!mounted) {
        return;
      }

      setState(() {
        _messages.add(
          ChatMessage(
            id: DateTime.now()
                .microsecondsSinceEpoch
                .toString(),
            text:
            'I could not process your message. '
                'Please try again.',
            sender: ChatSender.assistant,
            createdAt: DateTime.now(),
            isError: true,
          ),
        );
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSending = false;
        });

        _scrollToBottom();
      }
    }
  }

  List<Map<String, String>>
  _buildConversationHistory() {
    final recentMessages = _messages.length > 6
        ? _messages.sublist(
      _messages.length - 6,
    )
        : _messages;

    return recentMessages.map((message) {
      return {
        'role':
        message.isUser ? 'user' : 'assistant',
        'content': message.text,
      };
    }).toList();
  }

  void _clearConversation() {
    setState(() {
      _messages
        ..clear()
        ..add(
          ChatMessage(
            id: 'welcome',
            text:
            'Conversation cleared. What would '
                'you like to learn about?',
            sender: ChatSender.assistant,
            createdAt: DateTime.now(),
          ),
        );
    });
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback(
          (_) {
        if (!_scrollController.hasClients) {
          return;
        }

        _scrollController.animateTo(
          _scrollController
              .position
              .maxScrollExtent,
          duration:
          const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      },
    );
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          _ChatHeader(
            onClear: _clearConversation,
          ),

          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenPadding,
                16,
                AppSpacing.screenPadding,
                20,
              ),
              itemCount: _messages.length +
                  (_isSending ? 1 : 0),
              itemBuilder: (context, index) {
                if (_isSending &&
                    index == _messages.length) {
                  return const _TypingIndicator();
                }

                final message =
                _messages[index];

                return _ChatBubble(
                  message: message,
                );
              },
            ),
          ),

          if (_messages.length <= 1)
            _SuggestedQuestions(
              questions: _suggestedQuestions,
              onSelected: _sendMessage,
            ),

          _MessageComposer(
            controller: _messageController,
            isSending: _isSending,
            onSend: _sendMessage,
          ),
        ],
      ),
    );
  }
}

class _ChatHeader extends StatelessWidget {
  const _ChatHeader({
    required this.onClear,
  });

  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenPadding,
        18,
        AppSpacing.screenPadding,
        16,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(
          bottom: BorderSide(
            color: AppColors.border,
          ),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(
                alpha: 0.10,
              ),
              borderRadius:
              BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.smart_toy_rounded,
              color: AppColors.primary,
              size: 27,
            ),
          ),
          const SizedBox(width: 13),
          const Expanded(
            child: Column(
              crossAxisAlignment:
              CrossAxisAlignment.start,
              children: [
                Text(
                  'AI Lab Assistant',
                  style:
                  AppTextStyles.headingSmall,
                ),
                SizedBox(height: 3),
                Text(
                  'Science and practical guidance',
                  style: AppTextStyles.bodySmall,
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Clear conversation',
            onPressed: onClear,
            icon: const Icon(
              Icons.delete_outline_rounded,
            ),
          ),
        ],
      ),
    );
  }
}

class _ChatBubble extends StatelessWidget {
  const _ChatBubble({
    required this.message,
  });

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final isUser = message.isUser;

    final backgroundColor = isUser
        ? AppColors.primary
        : message.isError
        ? AppColors.error.withValues(
      alpha: 0.08,
    )
        : AppColors.surface;

    final textColor = isUser
        ? Colors.white
        : message.isError
        ? AppColors.error
        : AppColors.textPrimary;

    return Align(
      alignment: isUser
          ? Alignment.centerRight
          : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth:
          MediaQuery.sizeOf(context).width *
              0.80,
        ),
        margin:
        const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 13,
        ),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.only(
            topLeft:
            const Radius.circular(18),
            topRight:
            const Radius.circular(18),
            bottomLeft: Radius.circular(
              isUser ? 18 : 5,
            ),
            bottomRight: Radius.circular(
              isUser ? 5 : 18,
            ),
          ),
          border: isUser
              ? null
              : Border.all(
            color: message.isError
                ? AppColors.error
                .withValues(alpha: 0.25)
                : AppColors.border,
          ),
        ),
        child: Text(
          message.text,
          style:
          AppTextStyles.bodyMedium.copyWith(
            color: textColor,
          ),
        ),
      ),
    );
  }
}

class _TypingIndicator extends StatelessWidget {
  const _TypingIndicator();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin:
        const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 15,
        ),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius:
          BorderRadius.circular(18),
          border: Border.all(
            color: AppColors.border,
          ),
        ),
        child: const SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(
            strokeWidth: 2.4,
          ),
        ),
      ),
    );
  }
}

class _SuggestedQuestions
    extends StatelessWidget {
  const _SuggestedQuestions({
    required this.questions,
    required this.onSelected,
  });

  final List<String> questions;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 54,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(
          horizontal:
          AppSpacing.screenPadding,
        ),
        scrollDirection: Axis.horizontal,
        itemCount: questions.length,
        separatorBuilder: (_, _) {
          return const SizedBox(width: 9);
        },
        itemBuilder: (context, index) {
          return ActionChip(
            label: Text(
              questions[index],
            ),
            onPressed: () {
              onSelected(
                questions[index],
              );
            },
          );
        },
      ),
    );
  }
}

class _MessageComposer extends StatelessWidget {
  const _MessageComposer({
    required this.controller,
    required this.isSending,
    required this.onSend,
  });

  final TextEditingController controller;
  final bool isSending;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenPadding,
        12,
        AppSpacing.screenPadding,
        14,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(
          top: BorderSide(
            color: AppColors.border,
          ),
        ),
      ),
      child: Row(
        crossAxisAlignment:
        CrossAxisAlignment.end,
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              minLines: 1,
              maxLines: 4,
              textInputAction:
              TextInputAction.newline,
              decoration:
              const InputDecoration(
                hintText:
                'Ask about a lab or science topic...',
              ),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 52,
            height: 52,
            child: IconButton.filled(
              onPressed:
              isSending ? null : onSend,
              icon: isSending
                  ? const SizedBox(
                width: 20,
                height: 20,
                child:
                CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2.2,
                ),
              )
                  : const Icon(
                Icons.send_rounded,
              ),
            ),
          ),
        ],
      ),
    );
  }
}