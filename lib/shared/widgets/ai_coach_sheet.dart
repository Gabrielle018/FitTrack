import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../features/nutrition/providers/nutrition_provider.dart';
import '../services/ai_coach_service.dart';

class _CoachChatMessage {
  final String text;
  final bool isUser;
  final AiCoachResponse? structuredReply;

  const _CoachChatMessage({
    required this.text,
    required this.isUser,
    this.structuredReply,
  });
}

class AiCoachSheet extends ConsumerStatefulWidget {
  final String initialGoal;

  const AiCoachSheet({
    super.key,
    this.initialGoal = 'Body Recomposition',
  });

  @override
  ConsumerState<AiCoachSheet> createState() => _AiCoachSheetState();
}

class _AiCoachSheetState extends ConsumerState<AiCoachSheet> {
  final _questionController = TextEditingController();
  final _scrollController = ScrollController();
  final _service = AiCoachService();

  final List<_CoachChatMessage> _messages = [
    const _CoachChatMessage(
      text:
          'Hey! Ask me about your macros, dinner/meal ideas, Pinoy meals, workouts/PRs, or hydration—in English or Tagalog.',
      isUser: false,
    ),
  ];

  bool _isTyping = false;
  String? _errorText;
  Timer? _typingTimer;

  static const _quickPrompts = [
    'Review my macros today and tell me what to adjust for dinner.',
    'Ano macros ko ngayon at ano maganda sa hapunan?',
    'Suggest a budget high-protein Pinoy meal under 500 kcal.',
    'How should I progress my Upper/Lower compound lifts this week?',
  ];

  @override
  void dispose() {
    _typingTimer?.cancel();
    _questionController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
      );
    });
  }

  Duration _computeTypingDelay(String headline, String summary) {
    final totalChars = headline.length + summary.length;
    final ms = (650 + totalChars * 6).clamp(700, 1450);
    return Duration(milliseconds: ms);
  }

  Future<void> _submit([String? presetQuestion]) async {
    final query = (presetQuestion ?? _questionController.text).trim();
    if (query.isEmpty || _isTyping) {
      if (query.isEmpty) {
        setState(() => _errorText = 'Enter a question or tap a quick prompt.');
      }
      return;
    }

    _typingTimer?.cancel();
    final nutrition = ref.read(nutritionProvider);

    setState(() {
      _errorText = null;
      _isTyping = true;
      _messages.add(_CoachChatMessage(text: query, isUser: true));
      if (presetQuestion == null) {
        _questionController.clear();
      }
    });
    _scrollToBottom();

    try {
      final result = await _service.askCoach(
        question: query,
        goal: widget.initialGoal,
        calories: nutrition.totalCalories,
        proteinG: nutrition.totalProteinG,
        carbsG: nutrition.totalCarbsG,
        fatG: nutrition.totalFatG,
        waterMl: nutrition.totalWaterMl,
        recentFoods: nutrition.foodLogs.map((e) => e.foodName).toList(),
      );

      if (!mounted) return;
      final delay = _computeTypingDelay(result.headline, result.summary);
      _scrollToBottom();

      _typingTimer = Timer(delay, () {
        if (!mounted) return;
        setState(() {
          _messages.add(
            _CoachChatMessage(
              text: '${result.headline}\n${result.summary}',
              isUser: false,
              structuredReply: result,
            ),
          );
          _isTyping = false;
        });
        _scrollToBottom();
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorText = e.toString().replaceFirst('Exception: ', '');
        _isTyping = false;
      });
    }
  }

  Widget _buildTypingBubble() {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(18),
            topRight: Radius.circular(18),
            bottomRight: Radius.circular(18),
            bottomLeft: Radius.circular(4),
          ),
          border: Border.all(
            color: AppColors.primaryAccent.withValues(alpha: 0.35),
          ),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _TypingDots(),
            SizedBox(width: 8),
            Text(
              'Coach is typing...',
              style: TextStyle(
                color: AppColors.secondaryText,
                fontSize: 12.5,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBubble(_CoachChatMessage msg) {
    if (msg.isUser) {
      return Align(
        alignment: Alignment.centerRight,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 290),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.primaryAccent,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(18),
              topRight: Radius.circular(18),
              bottomLeft: Radius.circular(18),
              bottomRight: Radius.circular(4),
            ),
          ),
          child: Text(
            msg.text,
            style: const TextStyle(
              color: AppColors.onPrimaryAccent,
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              height: 1.35,
            ),
          ),
        ),
      );
    }

    final reply = msg.structuredReply;
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 330),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(18),
            topRight: Radius.circular(18),
            bottomRight: Radius.circular(18),
            bottomLeft: Radius.circular(4),
          ),
          border: Border.all(
            color: reply != null
                ? AppColors.primaryAccent.withValues(alpha: 0.4)
                : AppColors.cardBorder,
          ),
        ),
        child: reply == null
            ? Text(
                msg.text,
                style: const TextStyle(
                  color: AppColors.primaryText,
                  fontSize: 13,
                  height: 1.4,
                ),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    reply.headline,
                    style: const TextStyle(
                      color: AppColors.primaryAccent,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    reply.summary,
                    style: const TextStyle(
                      color: AppColors.primaryText,
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                  if (reply.macroFocus.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primaryAccent.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        reply.macroFocus,
                        style: const TextStyle(
                          color: AppColors.primaryAccent,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                  if (reply.actionItems.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    ...reply.actionItems.map(
                      (item) => Padding(
                        padding: const EdgeInsets.only(bottom: 5),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              '• ',
                              style: TextStyle(
                                color: AppColors.primaryAccent,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Expanded(
                              child: Text(
                                item,
                                style: const TextStyle(
                                  color: AppColors.primaryText,
                                  fontSize: 12.5,
                                  height: 1.35,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final sheetHeight = MediaQuery.of(context).size.height * 0.78;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + bottomInset),
      child: SizedBox(
        height: sheetHeight,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: AppColors.cardBorder,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            Row(
              children: [
                const Icon(
                  Icons.auto_awesome_rounded,
                  color: AppColors.primaryAccent,
                ),
                const SizedBox(width: 8),
                Text(
                  'FitTrack AI Coach',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 34,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _quickPrompts.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, idx) {
                  final prompt = _quickPrompts[idx];
                  return ActionChip(
                    label: Text(
                      prompt,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11.5),
                    ),
                    backgroundColor: AppColors.cardBackground,
                    side: const BorderSide(color: AppColors.cardBorder),
                    onPressed: _isTyping ? null : () => _submit(prompt),
                  );
                },
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: ListView.separated(
                controller: _scrollController,
                itemCount: _messages.length + (_isTyping ? 1 : 0),
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (_, idx) {
                  if (idx == _messages.length) {
                    return _buildTypingBubble();
                  }
                  return _buildBubble(_messages[idx]);
                },
              ),
            ),
            if (_errorText != null) ...[
              const SizedBox(height: 6),
              Text(
                _errorText!,
                style: const TextStyle(color: AppColors.error, fontSize: 12),
              ),
            ],
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _questionController,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (val) => _submit(val),
                    decoration: InputDecoration(
                      hintText: 'Message FitTrack Coach...',
                      filled: true,
                      fillColor: AppColors.cardBackground,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(999),
                        borderSide:
                            const BorderSide(color: AppColors.cardBorder),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(999),
                        borderSide:
                            const BorderSide(color: AppColors.cardBorder),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: _isTyping ? null : () => _submit(),
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.primaryAccent,
                    foregroundColor: AppColors.onPrimaryAccent,
                  ),
                  icon: const Icon(Icons.send_rounded, size: 18),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TypingDots extends StatefulWidget {
  const _TypingDots();

  @override
  State<_TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<_TypingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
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
      builder: (_, _) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (i) {
            final phase = (_controller.value - i * 0.18) % 1.0;
            final norm = phase < 0 ? phase + 1.0 : phase;
            final scale =
                (norm < 0.5 ? 0.7 + norm * 0.8 : 1.5 - norm * 0.8)
                    .clamp(0.65, 1.15);
            return Transform.scale(
              scale: scale,
              child: Container(
                width: 6,
                height: 6,
                margin: EdgeInsets.only(right: i < 2 ? 3 : 0),
                decoration: const BoxDecoration(
                  color: AppColors.primaryAccent,
                  shape: BoxShape.circle,
                ),
              ),
            );
          }),
        );
      },
    );
  }
}