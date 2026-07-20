import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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

  final FocusNode _messageFocusNode = FocusNode();

  final List<ChatMessage> _messages = [];

  final List<_SuggestedPrompt> _suggestedPrompts = const [
    _SuggestedPrompt(
      icon: Icons.science_rounded,
      title: 'Chemistry',
      prompt: 'Explain acid-base titration step by step.',
      color: AppColors.chemistry,
    ),
    _SuggestedPrompt(
      icon: Icons.bolt_rounded,
      title: 'Physics',
      prompt: 'How does a simple pendulum experiment work?',
      color: AppColors.physics,
    ),
    _SuggestedPrompt(
      icon: Icons.biotech_rounded,
      title: 'Biology',
      prompt: 'Explain the function of stomata.',
      color: AppColors.biology,
    ),
    _SuggestedPrompt(
      icon: Icons.health_and_safety_rounded,
      title: 'Lab Safety',
      prompt: 'What safety precautions should I follow in a lab?',
      color: AppColors.warning,
    ),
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
            'laboratory procedures, apparatus, safety, '
            'or viva preparation.',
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

    HapticFeedback.lightImpact();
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
            text: reply.trim(),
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
            'I could not process that message. '
                'Please check your connection and try again.',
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
    final availableMessages =
    _messages.where((message) {
      return message.id != 'welcome';
    }).toList();

    final recentMessages =
    availableMessages.length > 6
        ? availableMessages.sublist(
      availableMessages.length - 6,
    )
        : availableMessages;

    return recentMessages.map((message) {
      return {
        'role':
        message.isUser ? 'user' : 'assistant',
        'content': message.text,
      };
    }).toList();
  }

  Future<void> _confirmClearConversation() async {
    if (_messages.length <= 1) {
      return;
    }

    final shouldClear = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          icon: const Icon(
            Icons.delete_sweep_outlined,
            color: AppColors.error,
          ),
          title: const Text(
            'Clear conversation?',
          ),
          content: const Text(
            'All messages in this conversation will be removed.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(true);
              },
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.error,
              ),
              child: const Text('Clear'),
            ),
          ],
        );
      },
    );

    if (shouldClear == true && mounted) {
      _clearConversation();
    }
  }

  void _clearConversation() {
    HapticFeedback.mediumImpact();

    setState(() {
      _messages
        ..clear()
        ..add(
          ChatMessage(
            id: 'welcome',
            text:
            'Conversation cleared. What science topic would you like to explore?',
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
          const Duration(milliseconds: 320),
          curve: Curves.easeOutCubic,
        );
      },
    );
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    _messageFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SafeArea(
      bottom: false,
      child: ColoredBox(
        color: theme.scaffoldBackgroundColor,
        child: Column(
          children: [
            _ChatHeader(
              messageCount: _messages.length - 1,
              onClear:
              _confirmClearConversation,
            ),

            Expanded(
              child: Stack(
                children: [
                  const Positioned.fill(
                    child: _ChatBackground(),
                  ),

                  if (_messages.length == 1)
                    _WelcomePanel(
                      prompts: _suggestedPrompts,
                      onPromptSelected:
                      _sendMessage,
                    )
                  else
                    ListView.builder(
                      controller:
                      _scrollController,
                      keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior
                          .onDrag,
                      padding:
                      const EdgeInsets.fromLTRB(
                        AppSpacing.screenPadding,
                        18,
                        AppSpacing.screenPadding,
                        26,
                      ),
                      itemCount:
                      _messages.length +
                          (_isSending ? 1 : 0),
                      itemBuilder:
                          (context, index) {
                        if (_isSending &&
                            index ==
                                _messages.length) {
                          return const _TypingBubble();
                        }

                        final message =
                        _messages[index];

                        return _ChatMessageBubble(
                          message: message,
                        );
                      },
                    ),
                ],
              ),
            ),

            _MessageComposer(
              controller: _messageController,
              focusNode: _messageFocusNode,
              isSending: _isSending,
              onSend: _sendMessage,
            ),
          ],
        ),
      ),
    );
  }
}

class _ChatHeader extends StatelessWidget {
  const _ChatHeader({
    required this.messageCount,
    required this.onClear,
  });

  final int messageCount;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenPadding,
        16,
        AppSpacing.screenPadding,
        14,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          bottom: BorderSide(
            color: theme.dividerColor,
          ),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.secondary,
                  AppColors.primary,
                ],
              ),
              borderRadius:
              BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: AppColors.secondary
                      .withValues(alpha: 0.22),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: const Icon(
              Icons.auto_awesome_rounded,
              color: Colors.white,
              size: 27,
            ),
          ),

          const SizedBox(width: 13),

          Expanded(
            child: Column(
              crossAxisAlignment:
              CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        'AI Lab Assistant',
                        maxLines: 1,
                        overflow:
                        TextOverflow.ellipsis,
                        style: AppTextStyles
                            .headingSmall
                            .copyWith(
                          color: theme
                              .colorScheme.onSurface,
                        ),
                      ),
                    ),
                    const SizedBox(width: 7),
                    Container(
                      width: 8,
                      height: 8,
                      decoration:
                      const BoxDecoration(
                        color: AppColors.success,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  messageCount == 0
                      ? 'Ready to help with science'
                      : '$messageCount message${messageCount == 1 ? '' : 's'} in this chat',
                  style:
                  AppTextStyles.bodySmall
                      .copyWith(
                    color: theme.colorScheme
                        .onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),

          IconButton(
            tooltip: 'Clear conversation',
            onPressed:
            messageCount == 0 ? null : onClear,
            icon: const Icon(
              Icons.delete_outline_rounded,
            ),
          ),
        ],
      ),
    );
  }
}

class _ChatBackground extends StatelessWidget {
  const _ChatBackground();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final isDark =
        theme.brightness == Brightness.dark;

    return ColoredBox(
      color: theme.scaffoldBackgroundColor,
      child: Stack(
        children: [
          Positioned(
            top: -70,
            right: -70,
            child: _GlowCircle(
              size: 180,
              color: AppColors.sciencePurple,
              opacity: isDark ? 0.12 : 0.06,
            ),
          ),
          Positioned(
            top: 260,
            left: -90,
            child: _GlowCircle(
              size: 190,
              color: AppColors.scienceCyan,
              opacity: isDark ? 0.10 : 0.05,
            ),
          ),
          Positioned(
            bottom: 30,
            right: -75,
            child: _GlowCircle(
              size: 170,
              color: AppColors.scienceBlue,
              opacity: isDark ? 0.09 : 0.05,
            ),
          ),
          Positioned(
            top: 130,
            right: 22,
            child: Icon(
              Icons.bubble_chart_rounded,
              size: 78,
              color: AppColors.secondary
                  .withValues(alpha: 0.035),
            ),
          ),
        ],
      ),
    );
  }
}

class _GlowCircle extends StatelessWidget {
  const _GlowCircle({
    required this.size,
    required this.color,
    required this.opacity,
  });

  final double size;
  final Color color;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(
          alpha: opacity,
        ),
      ),
    );
  }
}

class _WelcomePanel extends StatelessWidget {
  const _WelcomePanel({
    required this.prompts,
    required this.onPromptSelected,
  });

  final List<_SuggestedPrompt> prompts;
  final ValueChanged<String> onPromptSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenPadding,
        24,
        AppSpacing.screenPadding,
        30,
      ),
      child: Column(
        children: [
          Container(
            width: 92,
            height: 92,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.secondary
                      .withValues(alpha: 0.18),
                  AppColors.primary
                      .withValues(alpha: 0.11),
                ],
              ),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.smart_toy_rounded,
              size: 45,
              color: AppColors.secondary,
            ),
          ),

          const SizedBox(height: 20),

          Text(
            'How can I help you today?',
            textAlign: TextAlign.center,
            style:
            AppTextStyles.headingMedium.copyWith(
              color: theme.colorScheme.onSurface,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            'Ask about practical procedures, science concepts, apparatus, safety precautions or viva questions.',
            textAlign: TextAlign.center,
            style:
            AppTextStyles.bodyMedium.copyWith(
              color: theme
                  .colorScheme.onSurfaceVariant,
            ),
          ),

          const SizedBox(height: 28),

          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Try asking',
              style:
              AppTextStyles.headingSmall.copyWith(
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),

          const SizedBox(height: 14),

          LayoutBuilder(
            builder: (context, constraints) {
              final width =
                  (constraints.maxWidth - 12) / 2;

              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: prompts.map((prompt) {
                  return SizedBox(
                    width: width,
                    child: _PromptCard(
                      prompt: prompt,
                      onTap: () {
                        onPromptSelected(
                          prompt.prompt,
                        );
                      },
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _SuggestedPrompt {
  const _SuggestedPrompt({
    required this.icon,
    required this.title,
    required this.prompt,
    required this.color,
  });

  final IconData icon;
  final String title;
  final String prompt;
  final Color color;
}

class _PromptCard extends StatelessWidget {
  const _PromptCard({
    required this.prompt,
    required this.onTap,
  });

  final _SuggestedPrompt prompt;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: prompt.color.withValues(
                alpha: 0.20,
              ),
            ),
          ),
          child: Column(
            crossAxisAlignment:
            CrossAxisAlignment.start,
            children: [
              Container(
                width: 43,
                height: 43,
                decoration: BoxDecoration(
                  color: prompt.color.withValues(
                    alpha: 0.11,
                  ),
                  borderRadius:
                  BorderRadius.circular(14),
                ),
                child: Icon(
                  prompt.icon,
                  color: prompt.color,
                  size: 23,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                prompt.title,
                style:
                AppTextStyles.headingSmall
                    .copyWith(
                  fontSize: 16,
                  color:
                  theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                prompt.prompt,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style:
                AppTextStyles.bodySmall.copyWith(
                  color: theme.colorScheme
                      .onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChatMessageBubble extends StatelessWidget {
  const _ChatMessageBubble({
    required this.message,
  });

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isUser = message.isUser;

    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Row(
        crossAxisAlignment:
        CrossAxisAlignment.start,
        mainAxisAlignment: isUser
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        children: [
          if (!isUser) ...[
            _MessageAvatar(
              isUser: false,
              isError: message.isError,
            ),
            const SizedBox(width: 10),
          ],

          Flexible(
            child: Container(
              constraints: BoxConstraints(
                maxWidth:
                MediaQuery.sizeOf(context).width *
                    0.77,
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 13,
              ),
              decoration: BoxDecoration(
                gradient: isUser
                    ? const LinearGradient(
                  colors: [
                    AppColors.primary,
                    AppColors.secondary,
                  ],
                )
                    : null,
                color: isUser
                    ? null
                    : message.isError
                    ? AppColors.error
                    .withValues(alpha: 0.08)
                    : theme.colorScheme.surface,
                borderRadius: BorderRadius.only(
                  topLeft:
                  const Radius.circular(20),
                  topRight:
                  const Radius.circular(20),
                  bottomLeft: Radius.circular(
                    isUser ? 20 : 5,
                  ),
                  bottomRight: Radius.circular(
                    isUser ? 5 : 20,
                  ),
                ),
                border: isUser
                    ? null
                    : Border.all(
                  color: message.isError
                      ? AppColors.error
                      .withValues(
                    alpha: 0.28,
                  )
                      : theme.dividerColor,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(
                      alpha: 0.035,
                    ),
                    blurRadius: 12,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Text(
                message.text,
                style:
                AppTextStyles.bodyMedium.copyWith(
                  color: isUser
                      ? Colors.white
                      : message.isError
                      ? AppColors.error
                      : theme
                      .colorScheme.onSurface,
                  height: 1.55,
                ),
              ),
            ),
          ),

          if (isUser) ...[
            const SizedBox(width: 10),
            const _MessageAvatar(
              isUser: true,
              isError: false,
            ),
          ],
        ],
      ),
    );
  }
}

class _MessageAvatar extends StatelessWidget {
  const _MessageAvatar({
    required this.isUser,
    required this.isError,
  });

  final bool isUser;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final color = isError
        ? AppColors.error
        : isUser
        ? AppColors.primary
        : AppColors.secondary;

    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(
        isUser
            ? Icons.person_rounded
            : isError
            ? Icons.error_outline_rounded
            : Icons.auto_awesome_rounded,
        color: color,
        size: 19,
      ),
    );
  }
}

class _TypingBubble extends StatelessWidget {
  const _TypingBubble();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Row(
        crossAxisAlignment:
        CrossAxisAlignment.start,
        children: [
          const _MessageAvatar(
            isUser: false,
            isError: false,
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 17,
              vertical: 15,
            ),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius:
              BorderRadius.circular(20),
              border: Border.all(
                color: theme.dividerColor,
              ),
            ),
            child: const _TypingDots(),
          ),
        ],
      ),
    );
  }
}

class _TypingDots extends StatefulWidget {
  const _TypingDots();

  @override
  State<_TypingDots> createState() {
    return _TypingDotsState();
  }
}

class _TypingDotsState extends State<_TypingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(
        milliseconds: 900,
      ),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (index) {
            final phase =
            (_controller.value * 3 - index)
                .clamp(0.0, 1.0);

            return Container(
              width: 7,
              height: 7,
              margin: EdgeInsets.only(
                right: index == 2 ? 0 : 5,
              ),
              decoration: BoxDecoration(
                color: AppColors.secondary
                    .withValues(
                  alpha: 0.35 + (phase * 0.65),
                ),
                shape: BoxShape.circle,
              ),
            );
          }),
        );
      },
    );
  }
}

class _MessageComposer extends StatelessWidget {
  const _MessageComposer({
    required this.controller,
    required this.focusNode,
    required this.isSending,
    required this.onSend,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool isSending;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screenPadding,
          10,
          AppSpacing.screenPadding,
          96,
        ),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          border: Border(
            top: BorderSide(
              color: theme.dividerColor,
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
                focusNode: focusNode,
                minLines: 1,
                maxLines: 5,
                textCapitalization:
                TextCapitalization.sentences,
                keyboardType:
                TextInputType.multiline,
                textInputAction:
                TextInputAction.newline,
                decoration: const InputDecoration(
                  hintText:
                  'Ask about science or a practical...',
                  prefixIcon: Icon(
                    Icons.auto_awesome_outlined,
                  ),
                ),
              ),
            ),

            const SizedBox(width: 10),

            SizedBox(
              width: 54,
              height: 54,
              child: IconButton.filled(
                tooltip: 'Send message',
                onPressed:
                isSending ? null : onSend,
                style: IconButton.styleFrom(
                  backgroundColor:
                  AppColors.primary,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor:
                  AppColors.primary
                      .withValues(alpha: 0.40),
                ),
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
                  Icons.arrow_upward_rounded,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}