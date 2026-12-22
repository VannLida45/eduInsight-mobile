import 'package:material_ui/material_ui.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/circle_icon_button.dart';
import '../../../../shared/widgets/motion_kit.dart';
import '../../../auth/data/repositories/auth_repository.dart';
import '../../../student/data/models/student_models.dart';
import '../../../student/data/repositories/student_repository.dart';

/// Figma `13 · AI Assistant` backed by `POST /ai/chat`, `GET /ai/chat/sessions`,
/// and `GET /ai/chat/sessions/{id}/messages`.
class AiAssistantScreen extends StatefulWidget {
  const AiAssistantScreen({
    super.key,
    this.embedded = false,
    this.onBackToHome,
  });

  final bool embedded;
  final VoidCallback? onBackToHome;

  @override
  State<AiAssistantScreen> createState() => _AiAssistantScreenState();
}

class _AiAssistantScreenState extends State<AiAssistantScreen> {
  final _repository = StudentRepository();
  final _authRepository = AuthRepository();
  final _inputController = TextEditingController();
  final _scrollController = ScrollController();

  String? _sessionId;
  String _studentFirstName = 'there';
  bool _isSending = false;
  String? _lastPrompt;
  String _lastIntent = 'FREE_CHAT';
  final List<AiChatMessage> _messages = [];

  @override
  void initState() {
    super.initState();
    _loadGreetingContext();
  }

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadGreetingContext() async {
    try {
      final user = await _authRepository.getCurrentUser();
      if (!mounted) return;
      final parts = user.name.trim().split(RegExp(r'\s+'));
      setState(() {
        _studentFirstName = parts.isNotEmpty && parts.last.isNotEmpty
            ? parts.last
            : user.name;
      });
    } catch (_) {}
  }

  Future<void> _sendPrompt({
    required String text,
    String intent = 'FREE_CHAT',
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || _isSending) return;

    _inputController.clear();
    setState(() {
      _isSending = true;
      _lastPrompt = trimmed;
      _lastIntent = intent;
      _messages.add(
        AiChatMessage(
          id: 'u_${DateTime.now().microsecondsSinceEpoch}',
          isUser: true,
          content: trimmed,
        ),
      );
    });
    _scrollToBottom();

    try {
      final res = await _repository.chatWithAi(
        sessionId: _sessionId,
        intent: intent,
        message: trimmed,
      );
      if (!mounted) return;
      setState(() {
        _sessionId = res.sessionId;
        _messages.add(res.reply);
        _isSending = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _messages.add(
          AiChatMessage(
            id: 'err_${DateTime.now().microsecondsSinceEpoch}',
            isUser: false,
            content: e.message,
          ),
        );
        _isSending = false;
      });
    }
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _showSessionsSheet() async {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => FutureBuilder<List<AiChatSessionItem>>(
        future: _repository.getAiChatSessions(),
        builder: (context, snapshot) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Previous Chats', style: AppTextStyles.title),
                    TextButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        setState(() {
                          _sessionId = null;
                          _messages.clear();
                        });
                      },
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('New chat'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (snapshot.connectionState == ConnectionState.waiting)
                  const Center(child: CircularProgressIndicator())
                else if (!snapshot.hasData || snapshot.data!.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      'No previous AI sessions yet.',
                      style: AppTextStyles.body,
                    ),
                  )
                else
                  ...snapshot.data!.take(6).map(
                        (s) => ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const CircleAvatar(
                            backgroundColor: AppColors.primarySoft,
                            child: Icon(
                              Icons.auto_awesome_rounded,
                              color: AppColors.primary,
                              size: 18,
                            ),
                          ),
                          title: Text(
                            s.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          onTap: () async {
                            Navigator.pop(ctx);
                            final msgs =
                                await _repository.getAiSessionMessages(s.id);
                            if (!mounted) return;
                            setState(() {
                              _sessionId = s.id;
                              _messages
                                ..clear()
                                ..addAll(msgs);
                            });
                          },
                        ),
                      ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomReserve = widget.embedded ? 104.0 : 14.0;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: !widget.embedded,
        child: Column(
          children: [
            // Exact Figma Chat Header
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              child: Row(
                children: [
                  CircleIconButton(
                    icon: Icons.chevron_left_rounded,
                    onPressed: widget.onBackToHome ??
                        () => Navigator.maybePop(context),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    width: 42,
                    height: 42,
                    decoration: const BoxDecoration(
                      gradient: AppColors.aiGradient,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.auto_awesome_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'EduInsight AI',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        SizedBox(height: 1),
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 3.5,
                              backgroundColor: AppColors.successBright,
                            ),
                            SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'Knows your academic record',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.caption,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 40,
                    height: 40,
                    decoration: const BoxDecoration(
                      color: AppColors.surface,
                      shape: BoxShape.circle,
                      boxShadow: AppColors.cardShadow,
                    ),
                    child: PopupMenuButton<String>(
                      padding: EdgeInsets.zero,
                      icon: const Icon(
                        Icons.more_vert_rounded,
                        size: 20,
                        color: AppColors.textPrimary,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      onSelected: (value) {
                        switch (value) {
                          case 'analytics':
                            Navigator.pushNamed(context, AppRoutes.aiAnalytics);
                          case 'plan':
                            Navigator.pushNamed(context, AppRoutes.aiStudyPlan);
                          case 'sessions':
                            _showSessionsSheet();
                          case 'new':
                            setState(() {
                              _sessionId = null;
                              _messages.clear();
                            });
                        }
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(
                          value: 'analytics',
                          child: Text('AI Analytics'),
                        ),
                        PopupMenuItem(
                          value: 'plan',
                          child: Text('Study Recommendations'),
                        ),
                        PopupMenuItem(
                          value: 'sessions',
                          child: Text('Chat Sessions'),
                        ),
                        PopupMenuItem(
                          value: 'new',
                          child: Text('New Conversation'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Chat list
            Expanded(
              child: ListView(
                controller: _scrollController,
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                children: [
                  Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceSubtle,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        'Today',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Initial welcome card with quick intent chips
                  _AiBubbleShell(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Hi $_studentFirstName 👋 I\'ve reviewed your academic record. What would you like to know?',
                          style: const TextStyle(
                            fontSize: 14.5,
                            height: 1.45,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _PromptChip(
                              icon: Icons.trending_up_rounded,
                              label: 'GPA & performance',
                              onTap: () => _sendPrompt(
                                text: 'Analyze my GPA and recent performance',
                                intent: 'ANALYZE_PERFORMANCE',
                              ),
                            ),
                            _PromptChip(
                              icon: Icons.school_outlined,
                              label: 'Predict next GPA',
                              onTap: () => _sendPrompt(
                                text: 'Predict my next semester GPA',
                                intent: 'PREDICT_GPA',
                              ),
                            ),
                            _PromptChip(
                              icon: Icons.track_changes_rounded,
                              label: 'Strengths & risks',
                              onTap: () => _sendPrompt(
                                text: 'Check my academic risk and weak subjects',
                                intent: 'CHECK_ACADEMIC_RISK',
                              ),
                            ),
                            _PromptChip(
                              icon: Icons.menu_book_outlined,
                              label: 'Study plan',
                              onTap: () => _sendPrompt(
                                text: 'How should I prioritize my study plan?',
                                intent: 'STUDY_RECOMMENDATION',
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  ..._messages.map((msg) {
                    if (msg.isUser) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 14, left: 48),
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: GentleReveal(
                            key: ValueKey(msg.id),
                            offsetY: 8,
                            fromScale: 0.96,
                            duration: const Duration(milliseconds: 240),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              decoration: const BoxDecoration(
                                color: AppColors.primary,
                                borderRadius: BorderRadius.only(
                                  topLeft: Radius.circular(18),
                                  topRight: Radius.circular(18),
                                  bottomLeft: Radius.circular(18),
                                  bottomRight: Radius.circular(6),
                                ),
                              ),
                              child: Text(
                                msg.content,
                                style: const TextStyle(
                                  fontSize: 14,
                                  height: 1.43,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: GentleReveal(
                        key: ValueKey(msg.id),
                        offsetY: 8,
                        fromScale: 0.96,
                        duration: const Duration(milliseconds: 280),
                        child: _AiBubbleShell(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              msg.content,
                              style: const TextStyle(
                                fontSize: 14.5,
                                height: 1.5,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            if (msg.highlights.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              ...msg.highlights.map(
                                (h) => Padding(
                                  padding: const EdgeInsets.only(bottom: 4),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        '• ',
                                        style: TextStyle(
                                          color: AppColors.successBright,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      Expanded(
                                        child: Text(h, style: AppTextStyles.body),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                            if (msg.tip != null && msg.tip!.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AppColors.warningSoft,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Icon(
                                      Icons.lightbulb_outline_rounded,
                                      size: 18,
                                      color: AppColors.warningText,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        msg.tip!,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          color: AppColors.warningText,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                if (_lastPrompt != null)
                                  GestureDetector(
                                    onTap: () => _sendPrompt(
                                      text: _lastPrompt!,
                                      intent: _lastIntent,
                                    ),
                                    child: const Row(
                                      children: [
                                        Icon(
                                          Icons.refresh_rounded,
                                          size: 14,
                                          color: AppColors.textSecondary,
                                        ),
                                        SizedBox(width: 4),
                                        Text(
                                          'Regenerate',
                                          style: AppTextStyles.caption,
                                        ),
                                      ],
                                    ),
                                  ),
                                const SizedBox(width: 16),
                                GestureDetector(
                                  onTap: () => Navigator.pushNamed(
                                    context,
                                    AppRoutes.aiStudyPlan,
                                  ),
                                  child: const Row(
                                    children: [
                                      Icon(
                                        Icons.menu_book_outlined,
                                        size: 14,
                                        color: AppColors.primary,
                                      ),
                                      SizedBox(width: 4),
                                      Text(
                                        'Study plan',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      ),
                    );
                  }),

                  if (_isSending)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 12),
                      child: _AiBubbleShell(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            TypingDots(),
                            SizedBox(width: 10),
                            Text(
                              'Analyzing your record',
                              style: AppTextStyles.caption,
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // Exact Figma Composer bar
            Padding(
              padding: EdgeInsets.fromLTRB(16, 6, 16, bottomReserve),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 50,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(26),
                        boxShadow: AppColors.cardShadow,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _inputController,
                              textInputAction: TextInputAction.send,
                              onSubmitted: (v) => _sendPrompt(text: v),
                              decoration: const InputDecoration(
                                hintText: 'Ask about your grades, credits…',
                                hintStyle: TextStyle(
                                  fontSize: 14,
                                  color: AppColors.textMuted,
                                ),
                                fillColor: Colors.transparent,
                                contentPadding: EdgeInsets.zero,
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                              ),
                            ),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(
                              Icons.history_rounded,
                              color: AppColors.textSecondary,
                              size: 20,
                            ),
                            onPressed: _showSessionsSheet,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  PressableScale(
                    scale: 0.91,
                    onTap: () => _sendPrompt(text: _inputController.text),
                    child: Container(
                      width: 50,
                      height: 50,
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                        boxShadow: AppColors.primaryShadow,
                      ),
                      child: const Icon(
                        Icons.send_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AiBubbleShell extends StatelessWidget {
  const _AiBubbleShell({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: const BoxDecoration(
            gradient: AppColors.aiGradient,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.auto_awesome_rounded,
            size: 14,
            color: Colors.white,
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(18),
                topRight: Radius.circular(18),
                bottomRight: Radius.circular(18),
                bottomLeft: Radius.circular(6),
              ),
              boxShadow: AppColors.cardShadow,
            ),
            child: child,
          ),
        ),
      ],
    );
  }
}

class _PromptChip extends StatelessWidget {
  const _PromptChip({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.primarySoft,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: AppColors.primary),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
