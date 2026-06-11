import 'package:flutter/material.dart';

import '../models/comprehension_check.dart';
import '../models/learning_content.dart';
import '../models/learning_quest.dart';
import '../models/quest_reward.dart';
import '../services/ai_backend_client.dart';
import '../services/ai_correction_client.dart';
import '../widgets/game_widgets.dart';

class QuestReaderScreen extends StatefulWidget {
  const QuestReaderScreen({
    super.key,
    required this.client,
    required this.quest,
    required this.alreadyCompleted,
    required this.onClose,
    required this.onCompleted,
    required this.onBottomBarChanged,
    this.localContentLoader,
    this.readOnly = false,
  });

  final AiBackendClient client;
  final Future<LearningContent?> Function(String nodeId)? localContentLoader;
  final LearningQuest quest;
  final bool alreadyCompleted;
  final VoidCallback onClose;
  final ValueChanged<QuestReward> onCompleted;
  final ValueChanged<Widget?> onBottomBarChanged;
  final bool readOnly;

  @override
  State<QuestReaderScreen> createState() => _QuestReaderScreenState();
}

class _QuestReaderScreenState extends State<QuestReaderScreen> {
  final TextEditingController _answerController = TextEditingController();
  final AiCorrectionClient _correctionClient = AiCorrectionClient();
  LearningContent? _content;
  ComprehensionCheck? _check;
  String? _publishedBottomBarSignature;
  bool _loadingContent = true;
  bool _checking = false;
  bool _completed = false;

  @override
  void initState() {
    super.initState();
    _completed = widget.alreadyCompleted;
    _loadContent();
  }

  @override
  void dispose() {
    widget.onBottomBarChanged(null);
    _answerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final content = _content;
    _syncBottomBar(content);
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 2),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: Stack(
          key: Key('questReader_${widget.quest.id}'),
          fit: StackFit.expand,
          children: [
            if (_loadingContent)
              const Center(child: CircularProgressIndicator(strokeWidth: 1.5))
            else
              ListView(
                clipBehavior: Clip.hardEdge,
                padding: const EdgeInsets.fromLTRB(12, 58, 12, 34),
                children: [
                  if (content != null) ...[
                    _ReaderHeader(
                      quest: widget.quest,
                      title: content.title,
                      introduction: content.introduction,
                    ),
                    const SizedBox(height: 16),
                    ...content.sections.indexed.map(
                      (entry) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _ReadingSectionCard(
                          section: entry.$2,
                          number: entry.$1 + 1,
                        ),
                      ),
                    ),
                    _KeyIdeas(content.keyIdeas),
                    if (!widget.readOnly) ...[
                      const SizedBox(height: 16),
                      _ComprehensionPrompt(
                        question: content.comprehensionQuestion,
                      ),
                    ],
                    if (_check != null && !widget.readOnly) ...[
                      const SizedBox(height: 12),
                      _FeedbackCard(
                        check: _check!,
                        reward: widget.quest.reward.scaled(
                          _check!.rewardMultiplier,
                        ),
                      ),
                      const SizedBox(height: 10),
                      FilledButton.tonal(
                        onPressed: _check!.canComplete && !_completed
                            ? _complete
                            : null,
                        child: Text(
                          _completed ? 'Completata' : 'Completa pratica',
                        ),
                      ),
                    ],
                  ],
                ],
              ),
            const _ReaderEdgeShadow(alignment: Alignment.topCenter),
            Positioned(
              top: 10,
              right: 10,
              child: Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: .5),
                  shape: BoxShape.circle,
                ),
                child: IconButton(
                  tooltip: 'Chiudi',
                  onPressed: widget.onClose,
                  icon: const Icon(Icons.close_rounded),
                  iconSize: 20,
                  color: Colors.white70,
                  padding: EdgeInsets.zero,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _syncBottomBar(LearningContent? content) {
    final signature = content == null || _loadingContent
        ? 'hidden'
        : '${widget.quest.id}|$_completed|$_checking|${widget.readOnly}';
    if (_publishedBottomBarSignature == signature) {
      return;
    }
    _publishedBottomBarSignature = signature;
    final Widget? bottomBar =
        !_loadingContent && content != null && !widget.readOnly
        ? _AnswerComposer(
            key: Key('answerComposer_${widget.quest.id}'),
            controller: _answerController,
            enabled: !_completed,
            checking: _checking,
            onVerify: _completed || _checking ? null : _checkAnswer,
          )
        : null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      widget.onBottomBarChanged(bottomBar);
    });
  }

  Future<void> _loadContent() async {
    final content = await widget.localContentLoader?.call(widget.quest.nodeId);
    if (!mounted) {
      return;
    }
    setState(() {
      _content =
          content ?? widget.client.mockLearningContentFallback(widget.quest);
      _loadingContent = false;
    });
  }

  Future<void> _checkAnswer() async {
    final content = _content;
    if (content == null) {
      return;
    }
    if (_answerController.text.trim().isEmpty) {
      setState(() {
        _check = const ComprehensionCheck(
          passed: false,
          score: 0,
          feedback: 'Scrivi una risposta prima di verificare.',
          missingConcepts: <String>[],
          misconceptions: <String>[],
          suggestedRevision:
              'Aggiungi almeno una spiegazione personale di ciò che hai compreso.',
        );
      });
      return;
    }
    setState(() => _checking = true);
    final check = await _correctionClient.checkAnswer(
      quest: widget.quest,
      content: content,
      userAnswer: _answerController.text,
    );
    if (!mounted) {
      return;
    }
    setState(() {
      _check = check;
      _checking = false;
    });
  }

  void _complete() {
    final check = _check;
    if (check == null || !check.canComplete || _completed) {
      return;
    }
    final reward = widget.quest.reward.scaled(check.rewardMultiplier);
    setState(() => _completed = true);
    widget.onCompleted(reward);
  }
}

class _ReaderEdgeShadow extends StatelessWidget {
  const _ReaderEdgeShadow({required this.alignment});

  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    final top = alignment == Alignment.topCenter;
    return IgnorePointer(
      child: Align(
        alignment: alignment,
        child: Container(
          height: 74,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: top ? Alignment.topCenter : Alignment.bottomCenter,
              end: top ? Alignment.bottomCenter : Alignment.topCenter,
              colors: [
                Colors.black.withValues(alpha: .58),
                Colors.black.withValues(alpha: .28),
                Colors.black.withValues(alpha: 0),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ReaderHeader extends StatelessWidget {
  const _ReaderHeader({
    required this.quest,
    required this.title,
    required this.introduction,
  });

  final LearningQuest quest;
  final String title;
  final String introduction;

  @override
  Widget build(BuildContext context) {
    return InkCard(
      padding: const EdgeInsets.fromLTRB(14, 15, 14, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.menu_book_rounded,
                size: 15,
                color: Colors.white.withValues(alpha: .62),
              ),
              const SizedBox(width: 6),
              Text(
                '${quest.estimatedMinutes} min',
                style: _readerMetaStyle(context),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  quest.reward.displayLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                  style: _readerMetaStyle(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: Colors.white.withValues(alpha: .94),
              fontWeight: FontWeight.w700,
              height: 1.16,
            ),
          ),
          const SizedBox(height: 10),
          Text(introduction, style: _readerBodyStyle(context)),
        ],
      ),
    );
  }
}

class _ReadingSectionCard extends StatelessWidget {
  const _ReadingSectionCard({required this.section, required this.number});

  final LearningSection section;
  final int number;

  @override
  Widget build(BuildContext context) {
    return InkCard(
      padding: const EdgeInsets.fromLTRB(13, 14, 13, 15),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionNumber(number),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  section.heading,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: Colors.white.withValues(alpha: .9),
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 8),
                Text(section.body, style: _readerBodyStyle(context)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionNumber extends StatelessWidget {
  const _SectionNumber(this.number);

  final int number;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28,
      height: 28,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .08),
        shape: BoxShape.circle,
      ),
      child: Text(
        '$number',
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: Colors.white.withValues(alpha: .78),
          fontFeatures: const [FontFeature.tabularFigures()],
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _ComprehensionPrompt extends StatelessWidget {
  const _ComprehensionPrompt({required this.question});

  final String question;

  @override
  Widget build(BuildContext context) {
    return InkCard(
      padding: const EdgeInsets.fromLTRB(13, 14, 13, 15),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.psychology_alt_outlined,
            size: 18,
            color: Colors.white.withValues(alpha: .72),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Comprensione', style: _readerMetaStyle(context)),
                const SizedBox(height: 6),
                Text(
                  question,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: Colors.white.withValues(alpha: .9),
                    height: 1.3,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _KeyIdeas extends StatelessWidget {
  const _KeyIdeas(this.ideas);

  final List<String> ideas;

  @override
  Widget build(BuildContext context) {
    if (ideas.isEmpty) {
      return const SizedBox.shrink();
    }
    return InkCard(
      padding: const EdgeInsets.fromLTRB(13, 14, 13, 15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.auto_awesome_outlined,
                size: 15,
                color: Colors.white.withValues(alpha: .62),
              ),
              const SizedBox(width: 6),
              Text('Idee chiave', style: _readerMetaStyle(context)),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              for (final idea in ideas)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .07),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Text(idea, style: _ideaStyle(context)),
                ),
            ],
          ),
        ],
      ),
    );
  }

  TextStyle? _ideaStyle(BuildContext context) {
    return Theme.of(context).textTheme.labelSmall?.copyWith(
      color: Colors.white.withValues(alpha: .74),
      height: 1.15,
    );
  }
}

TextStyle? _readerMetaStyle(BuildContext context) {
  return Theme.of(context).textTheme.labelSmall?.copyWith(
    color: Colors.white.withValues(alpha: .58),
    fontFeatures: const [FontFeature.tabularFigures()],
    fontWeight: FontWeight.w600,
    letterSpacing: .2,
  );
}

TextStyle? _readerBodyStyle(BuildContext context) {
  return Theme.of(context).textTheme.bodySmall?.copyWith(
    color: Colors.white.withValues(alpha: .72),
    height: 1.44,
  );
}

class _AnswerComposer extends StatelessWidget {
  const _AnswerComposer({
    super.key,
    required this.controller,
    required this.enabled,
    required this.checking,
    required this.onVerify,
  });

  final TextEditingController controller;
  final bool enabled;
  final bool checking;
  final VoidCallback? onVerify;

  @override
  Widget build(BuildContext context) {
    final bubbleColor = Colors.black.withValues(alpha: .72);
    final borderColor = Colors.white.withValues(alpha: .16);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 22),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 22,
            bottom: -4,
            child: Transform.rotate(
              angle: .785398,
              child: Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: bubbleColor,
                  border: Border(
                    right: BorderSide(color: borderColor),
                    bottom: BorderSide(color: borderColor),
                  ),
                ),
              ),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: bubbleColor,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: borderColor),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: .34),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            padding: const EdgeInsets.fromLTRB(13, 8, 8, 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: TextField(
                    controller: controller,
                    enabled: enabled,
                    minLines: 1,
                    maxLines: 3,
                    keyboardType: TextInputType.multiline,
                    decoration: InputDecoration(
                      isDense: true,
                      border: InputBorder.none,
                      hintText: 'Scrivi qui...',
                      hintStyle: TextStyle(
                        color: Colors.white.withValues(alpha: .42),
                      ),
                      contentPadding: const EdgeInsets.symmetric(vertical: 9),
                    ),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.white.withValues(alpha: .86),
                      height: 1.32,
                    ),
                  ),
                ),
                const SizedBox(width: 7),
                Tooltip(
                  message: 'Verifica comprensione',
                  child: FilledButton(
                    onPressed: onVerify,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(38, 38),
                      padding: EdgeInsets.zero,
                      shape: const CircleBorder(),
                    ),
                    child: checking
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 1.7),
                          )
                        : const Icon(Icons.arrow_upward_rounded, size: 19),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FeedbackCard extends StatelessWidget {
  const _FeedbackCard({required this.check, required this.reward});

  final ComprehensionCheck check;
  final QuestReward reward;

  @override
  Widget build(BuildContext context) {
    return InkCard(
      padding: const EdgeInsets.all(13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${check.passed ? 'Compresa' : 'Da rivedere'} • ${check.scorePercent}%',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: Colors.white.withValues(alpha: .9),
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            check.feedback,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Colors.white.withValues(alpha: .72),
              height: 1.35,
            ),
          ),
          if (check.missingConcepts.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Concetti mancanti: ${check.missingConcepts.join(', ')}',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: Colors.white.withValues(alpha: .66),
              ),
            ),
          ],
          if (check.misconceptions.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Da correggere: ${check.misconceptions.join(', ')}',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: Colors.white.withValues(alpha: .66),
              ),
            ),
          ],
          if (!check.passed && check.suggestedRevision.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              check.suggestedRevision,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Colors.white.withValues(alpha: .72),
                height: 1.35,
              ),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            'Reward: ${reward.displayLabel}',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: Colors.white.withValues(alpha: .66),
            ),
          ),
        ],
      ),
    );
  }
}
