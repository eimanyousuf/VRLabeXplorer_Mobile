import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/website_floating_doodles.dart';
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
      icon: Icons.biotech_rounded,
      prompt: 'How to use a microscope?',
      color: AppColors.scienceBlue,
    ),
    _SuggestedPrompt(
      icon: Icons.science_rounded,
      prompt: 'What is the pH testing procedure?',
      color: AppColors.biology,
    ),
    _SuggestedPrompt(
      icon: Icons.bolt_rounded,
      prompt: "Explain Ohm's law experiment",
      color: AppColors.warning,
    ),
    _SuggestedPrompt(
      icon: Icons.layers_rounded,
      prompt: 'How to prepare an onion peel slide?',
      color: AppColors.secondary,
    ),
  ];

  bool _isSending = false;

  @override
  void initState() {
    super.initState();

    // So the latest messages stay visible instead of hiding behind
    // the keyboard the moment the input is focused, not just after
    // a message is sent. The short delay gives the keyboard's own
    // open animation time to finish resizing the viewport first —
    // scrolling immediately would target a scroll extent that's
    // still growing as the keyboard slides up.
    _messageFocusNode.addListener(() {
      if (_messageFocusNode.hasFocus) {
        Future.delayed(const Duration(milliseconds: 260), () {
          if (mounted) {
            _scrollToBottom();
          }
        });
      }
    });

    _messages.add(
      ChatMessage(
        id: 'welcome',
        text:
        "Hello! I'm your Virtual Lab Instructor for Class 9 "
            'practicals. I can help you with lab experiments, '
            'procedures, apparatus, observations, safety '
            'precautions, and viva questions for Physics, '
            'Chemistry, and Biology labs. What would you like '
            'to know?',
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

    // Built from the conversation as it stood *before* this message,
    // matching the website: the current question is sent separately
    // as the primary message, and history only supplies prior turns.
    final conversationHistory = _buildConversationHistory();

    setState(() {
      _messages.add(userMessage);
      _isSending = true;
    });

    _scrollToBottom();

    try {
      final reply =
      await _chatbotService.sendMessage(
        message: message,
        history: conversationHistory,
        role: ChatRole.student,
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

    // The backend expects the same shape the website sends:
    // { role: 'user' | 'model', text: string }.
    return recentMessages.map((message) {
      return {
        'role':
        message.isUser ? 'user' : 'model',
        'text': message.text,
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
        final dialogTheme = Theme.of(dialogContext);

        return Dialog(
          backgroundColor: dialogTheme.colorScheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.delete_sweep_rounded,
                    color: AppColors.error,
                    size: 30,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Clear conversation?',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: dialogTheme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'All messages in this conversation will be removed.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.4,
                    color:
                    dialogTheme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          Navigator.of(dialogContext)
                              .pop(false);
                        },
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            vertical: 13,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius:
                            BorderRadius.circular(14),
                          ),
                          side: BorderSide(
                            color: dialogTheme.dividerColor,
                          ),
                        ),
                        child: const Text(
                          'Cancel',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: () {
                          Navigator.of(dialogContext)
                              .pop(true);
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.error,
                          padding: const EdgeInsets.symmetric(
                            vertical: 13,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius:
                            BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          'Clear',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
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
    return SafeArea(
      bottom: false,
      child: Stack(
        children: [
          // Full-screen backdrop — sits behind the header, the
          // scrollable content, and the composer alike, so the
          // doodles actually show in the margins around all three
          // instead of being confined to just the area below the
          // header, where an opaque card was covering nearly all
          // of it.
          const Positioned.fill(child: _ChatBackground()),

          Column(
            children: [
              _ChatHeader(
                messageCount: _messages.length - 1,
                isTyping: _isSending,
                showTagline: _messages.length == 1,
                onClear:
                _confirmClearConversation,
              ),

              Expanded(
                child: _messages.length == 1
                    ? _WelcomePanel(
                  prompts: _suggestedPrompts,
                  onPromptSelected:
                  _sendMessage,
                )
                    : ListView.builder(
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
              ),

              _MessageComposer(
                controller: _messageController,
                focusNode: _messageFocusNode,
                isSending: _isSending,
                onSend: _sendMessage,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ChatHeader extends StatelessWidget {
  const _ChatHeader({
    required this.messageCount,
    required this.isTyping,
    required this.showTagline,
    required this.onClear,
  });

  final int messageCount;
  final bool isTyping;
  final bool showTagline;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Padding(
      // A floating, margined card — same placement as the Dashboard
      // and Profile hero sections — instead of a flush, edge-to-edge
      // app bar.
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenPadding,
        12,
        AppSpacing.screenPadding,
        10,
      ),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          // Same blue → indigo → purple identity as the website's
          // hero banner.
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColors.scienceBlue,
              AppColors.primary,
              AppColors.secondary,
            ],
          ),
          // Same rounded-card radius as the Dashboard/Profile heroes.
          borderRadius: BorderRadius.circular(26),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.26),
              blurRadius: 22,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.smart_toy_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                ),

                const SizedBox(width: 11),

                Expanded(
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'AI Lab Assistant',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 16.5,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Row(
                        crossAxisAlignment:
                        CrossAxisAlignment.start,
                        children: [
                          if (!isTyping) ...[
                            Padding(
                              padding: const EdgeInsets.only(
                                top: 5,
                              ),
                              child: Container(
                                width: 7,
                                height: 7,
                                decoration: const BoxDecoration(
                                  color: AppColors.success,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                          ],
                          // No maxLines cap — "Ready to help with
                          // your practicals" doesn't reliably fit
                          // this row on one line next to the icon
                          // and the clear button, and truncating it
                          // isn't acceptable, so it wraps instead.
                          Expanded(
                            child: Text(
                              isTyping
                                  ? 'Assistant is typing...'
                                  : messageCount == 0
                                  ? 'Ready to help with your practicals'
                                  : '$messageCount message${messageCount == 1 ? '' : 's'} in this chat',
                              style: TextStyle(
                                color: Colors.white
                                    .withValues(alpha: 0.85),
                                fontSize: 12,
                                height: 1.25,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                IconButton(
                  tooltip: 'Clear conversation',
                  onPressed:
                  messageCount == 0 ? null : onClear,
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    color: Colors.white.withValues(
                      alpha: messageCount == 0 ? 0.4 : 0.92,
                    ),
                  ),
                ),
              ],
            ),

            // Only shown before the first real exchange — once the
            // conversation is underway this collapses away so the
            // header stays compact and out of the chat's way. Full
            // website wording, unabbreviated, across its original
            // two lines — just set a touch smaller so restoring the
            // full text doesn't make the card taller than before.
            if (showTagline) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    Icon(
                      Icons.auto_awesome_rounded,
                      size: 12,
                      color: Colors.white,
                    ),
                    SizedBox(width: 5),
                    Text(
                      'AI Study Assistant',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Your Virtual Lab Instructor for Class 9 Science Practicals',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                '💡 Ask me anything about Physics, Chemistry, and Biology practicals',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.82),
                  fontSize: 10.5,
                  height: 1.3,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Same floating-icon system, density, and opacity as the Dashboard
/// and Sign-In screens — full parity this time, not a dimmed-down
/// version. Structurally this now spans the whole screen (not just
/// the area below the header), so it has the same margins to work
/// with that those other screens do.
const List<WebsiteDoodleSpec> _kChatDoodleLayout = [
  WebsiteDoodleSpec(top: 0.02, left: 0.08, size: 26, rotationDeg: -12, delaySeconds: 0.0, speedSeconds: 7.0),
  WebsiteDoodleSpec(top: 0.03, left: 0.84, size: 22, rotationDeg: 18, delaySeconds: 0.6, speedSeconds: 8.5),
  WebsiteDoodleSpec(top: 0.14, left: 0.03, size: 20, rotationDeg: 8, delaySeconds: 1.1, speedSeconds: 6.2),
  WebsiteDoodleSpec(top: 0.17, left: 0.92, size: 28, rotationDeg: -18, delaySeconds: 0.3, speedSeconds: 9.0),
  WebsiteDoodleSpec(top: 0.28, left: 0.05, size: 18, rotationDeg: 10, delaySeconds: 1.6, speedSeconds: 7.4),
  WebsiteDoodleSpec(top: 0.32, left: 0.90, size: 24, rotationDeg: -8, delaySeconds: 0.9, speedSeconds: 8.0),
  WebsiteDoodleSpec(top: 0.44, left: 0.04, size: 22, rotationDeg: 14, delaySeconds: 0.2, speedSeconds: 6.8),
  WebsiteDoodleSpec(top: 0.48, left: 0.93, size: 18, rotationDeg: -16, delaySeconds: 1.3, speedSeconds: 7.9),
  WebsiteDoodleSpec(top: 0.58, left: 0.06, size: 24, rotationDeg: 12, delaySeconds: 0.7, speedSeconds: 8.7),
  WebsiteDoodleSpec(top: 0.62, left: 0.88, size: 20, rotationDeg: -10, delaySeconds: 1.8, speedSeconds: 6.5),
  WebsiteDoodleSpec(top: 0.74, left: 0.04, size: 20, rotationDeg: 16, delaySeconds: 1.0, speedSeconds: 7.6),
  WebsiteDoodleSpec(top: 0.78, left: 0.90, size: 26, rotationDeg: -14, delaySeconds: 1.4, speedSeconds: 9.2),
  WebsiteDoodleSpec(top: 0.90, left: 0.08, size: 22, rotationDeg: 8, delaySeconds: 0.5, speedSeconds: 7.1),
  WebsiteDoodleSpec(top: 0.93, left: 0.86, size: 18, rotationDeg: -12, delaySeconds: 1.2, speedSeconds: 8.3),
];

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
          Positioned.fill(
            child: WebsiteFloatingDoodles(
              layout: _kChatDoodleLayout,
              isDark: isDark,
              baseOpacity: kDoodleBaseOpacityVisible,
              showMascot: false,
              // No override — same default blue-50 / blue-100 /
              // indigo-100 backdrop the Dashboard and Sign-In use,
              // so the doodle colors read the same way here too.
            ),
          ),
          Positioned(
            top: -70,
            right: -70,
            child: _GlowCircle(
              size: 180,
              color: AppColors.sciencePurple,
              opacity: isDark ? 0.12 : 0.05,
            ),
          ),
          Positioned(
            top: 260,
            left: -90,
            child: _GlowCircle(
              size: 190,
              color: AppColors.scienceCyan,
              opacity: isDark ? 0.10 : 0.04,
            ),
          ),
          Positioned(
            bottom: 30,
            right: -75,
            child: _GlowCircle(
              size: 170,
              color: AppColors.scienceBlue,
              opacity: isDark ? 0.09 : 0.04,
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
        14,
        AppSpacing.screenPadding,
        16,
      ),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: theme.dividerColor),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: AppColors.warning
                        .withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: const Icon(
                    Icons.lightbulb_rounded,
                    color: AppColors.warning,
                    size: 15,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'Quick Questions',
                  style: AppTextStyles.headingSmall.copyWith(
                    fontSize: 14.5,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 3),
            Padding(
              padding: const EdgeInsets.only(left: 36),
              child: Text(
                'Try these example prompts:',
                style: AppTextStyles.bodySmall.copyWith(
                  fontSize: 11.5,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(height: 12),
            for (var i = 0; i < prompts.length; i++) ...[
              if (i > 0) const SizedBox(height: 8),
              _PromptCard(
                prompt: prompts[i],
                onTap: () {
                  onPromptSelected(prompts[i].prompt);
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SuggestedPrompt {
  const _SuggestedPrompt({
    required this.icon,
    required this.prompt,
    required this.color,
  });

  final IconData icon;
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
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 9,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: theme.dividerColor),
          ),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: prompt.color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  prompt.icon,
                  color: prompt.color,
                  size: 16,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  prompt.prompt,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyMedium.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.chevron_right_rounded,
                size: 16,
                color: theme.colorScheme.onSurfaceVariant
                    .withValues(alpha: 0.5),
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
            child: Column(
              crossAxisAlignment: isUser
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.start,
              children: [
                Container(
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
                const SizedBox(height: 4),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                  ),
                  child: Text(
                    _formatTimestamp(message.createdAt),
                    style: AppTextStyles.caption.copyWith(
                      fontSize: 10.5,
                    ),
                  ),
                ),
              ],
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

String _formatTimestamp(DateTime dt) {
  final hour24 = dt.hour;
  final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
  final minute = dt.minute.toString().padLeft(2, '0');
  final period = hour24 >= 12 ? 'PM' : 'AM';
  return '$hour12:$minute $period';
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
        // Same robot icon used in the header and on the
        // website, instead of a sparkle — sparkles are reserved
        // for the "AI Study Assistant" badge, not the
        // assistant's own identity.
            : Icons.smart_toy_rounded,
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
    final isDark = theme.brightness == Brightness.dark;

    // Scaffold(extendBody: true, bottomNavigationBar: ...) makes
    // Flutter inflate MediaQuery's *padding*.bottom for this body to
    // already include the nav bar's rendered height (that's the whole
    // point of extendBody — so a SafeArea placed in the body clears a
    // custom nav bar automatically). Reading `padding.bottom` here and
    // then adding the nav bar's height again on top of it was double
    // counting that height — that's what was actually causing the
    // large gap, not the previous SafeArea-based version.
    // `viewPadding.bottom` is the raw, unadjusted device inset (home
    // indicator / gesture bar) that Scaffold never touches, so it's
    // safe to add our own explicit nav-bar clearance on top of it.
    final rawDeviceBottomInset =
        MediaQuery.of(context).viewPadding.bottom;
    // Every literal here is a double (12.0, not 12) so the ternary's
    // two branches share one type and the whole expression stays a
    // double all the way through — mixing in a bare int literal makes
    // Dart infer the combined type as `num`, which EdgeInsets.fromLTRB
    // then rejects since it requires an actual `double`.
    final navBarClearance =
        (rawDeviceBottomInset > 12.0
            ? rawDeviceBottomInset
            : 12.0) +
            70.0 +
            14.0;

    // The nav-bar clearance is only relevant while the keyboard is
    // closed — StudentShell now hides the floating nav bar itself
    // whenever any keyboard is open (see student_shell.dart), so
    // once this reads true there's no nav bar left to clear at all,
    // just the keyboard, which only needs a small fixed gap.
    //
    // This used to also treat `focusNode.hasFocus` as "keyboard
    // open," which backfired: focus can outlive the keyboard being
    // dismissed (e.g. Android's back button hides the keyboard but
    // doesn't clear focus).
    //
    // The next problem was `MediaQuery.of(context).viewInsets.bottom`
    // itself: Scaffold's resizeToAvoidBottomInset (the default, and
    // what makes the whole screen correctly "ride up" above the
    // keyboard) works by consuming the keyboard inset on the body's
    // behalf and hands its *descendants* — this composer included —
    // a MediaQuery where viewInsets.bottom already reads back as 0.
    // That's not a timing glitch, it's Scaffold's documented behavior;
    // it's exactly why this kept reading "closed" even with the
    // keyboard visibly open, still showing the footer text and the
    // large nav-bar-height gap above a keyboard that had no nav bar
    // left to clear. `View.of(context)` reads the platform's own
    // window state directly, bypassing that consumption entirely, so
    // it reflects the keyboard correctly from anywhere in the tree.
    final keyboardOpen =
        View.of(context).viewInsets.bottom > 0;
    final bottomPadding =
    keyboardOpen ? 6.0 : navBarClearance;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      padding: EdgeInsets.fromLTRB(
        AppSpacing.screenPadding,
        10,
        AppSpacing.screenPadding,
        bottomPadding,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          top: BorderSide(
            color: theme.dividerColor,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: controller,
            focusNode: focusNode,
            minLines: 1,
            maxLines: 5,
            textCapitalization:
            TextCapitalization.sentences,
            keyboardType: TextInputType.multiline,
            textInputAction: TextInputAction.newline,
            decoration: InputDecoration(
              hintText:
              'Ask about experiments, procedures, or safety...',
              filled: true,
              fillColor: isDark
                  ? theme.colorScheme.surfaceContainerHighest
                  : Colors.white,
              isDense: true,
              constraints: const BoxConstraints(
                minHeight: 52,
              ),
              contentPadding: const EdgeInsets.fromLTRB(
                20,
                14,
                6,
                14,
              ),
              // The send button now lives inside the field itself
              // (ChatGPT-style) instead of sitting outside it as a
              // separate button — one continuous rounded box rather
              // than two unevenly-aligned pieces.
              suffixIconConstraints: const BoxConstraints(
                minWidth: 44,
                minHeight: 44,
              ),
              suffixIcon: Padding(
                padding: const EdgeInsets.all(5),
                child: Material(
                  color: isSending
                      ? AppColors.primary
                      .withValues(alpha: 0.40)
                      : AppColors.primary,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: isSending ? null : onSend,
                    child: Padding(
                      padding: const EdgeInsets.all(9),
                      child: isSending
                          ? const SizedBox(
                        width: 16,
                        height: 16,
                        child:
                        CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                          : const Icon(
                        Icons.arrow_upward_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                    ),
                  ),
                ),
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(27),
                borderSide: BorderSide(
                  color: theme.dividerColor,
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(27),
                borderSide: BorderSide(
                  color: theme.dividerColor,
                ),
              ),
              focusedBorder: const OutlineInputBorder(
                borderRadius:
                BorderRadius.all(Radius.circular(27)),
                borderSide: BorderSide(
                  color: AppColors.primary,
                  width: 1.6,
                ),
              ),
            ),
          ),
          // Hidden while the keyboard is open: on shorter screens
          // the header + this footer left just barely enough room
          // for the message list to lay out, occasionally overflowing
          // by a pixel or two once the keyboard ate into the
          // available height. It's non-essential branding text, so
          // the simplest fix is to not compete for that space while
          // the user is actively typing.
          if (!keyboardOpen) ...[
            const SizedBox(height: 8),
            Text(
              'POWERED BY AI LAB ASSISTANT ENGINE',
              textAlign: TextAlign.center,
              style: AppTextStyles.caption.copyWith(
                fontSize: 9.5,
                letterSpacing: 0.6,
                color: theme.colorScheme.onSurfaceVariant
                    .withValues(alpha: 0.7),
              ),
            ),
          ],
        ],
      ),
    );
  }
}