import 'package:flutter/material.dart';

import '../data/cultivation_paths.dart';
import '../models/learning_catalog.dart';
import '../models/learning_content.dart';
import '../models/learning_node.dart';
import '../models/learning_quest.dart';
import '../models/module_achievement.dart';
import '../models/quest_reward.dart';
import '../services/ai_backend_client.dart';
import '../services/achievement_service.dart';
import '../services/game_controller.dart';
import '../services/learning_content_repository.dart';
import '../widgets/game_widgets.dart';
import 'quest_reader_screen.dart';

const _moduleOpenDelay = Duration(milliseconds: 360);

class LearningTreeScreen extends StatefulWidget {
  const LearningTreeScreen({
    super.key,
    required this.controller,
    required this.selectedPathId,
    this.onDetailOpenChanged,
  });

  final GameController controller;
  final String selectedPathId;
  final ValueChanged<bool>? onDetailOpenChanged;

  @override
  State<LearningTreeScreen> createState() => _LearningTreeScreenState();
}

class _LearningTreeScreenState extends State<LearningTreeScreen> {
  final LearningContentRepository _repository = LearningContentRepository();
  final AchievementService _achievementService = const AchievementService();
  final AiBackendClient _client = AiBackendClient();
  late Future<_AchievementPayload> _payloadFuture;
  _OpenedModule? _openedModule;
  _NodeQuest? _openedNodeQuest;

  @override
  void initState() {
    super.initState();
    _payloadFuture = _loadPayload();
  }

  @override
  void didUpdateWidget(covariant LearningTreeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedPathId != widget.selectedPathId) {
      _openedModule = null;
      _openedNodeQuest = null;
      _notifyDetailOpenChanged(false);
    }
  }

  @override
  void dispose() {
    _notifyDetailOpenChanged(false);
    super.dispose();
  }

  Future<_AchievementPayload> _loadPayload() async {
    final catalog = await _repository.loadCatalog();
    final nodes = await _repository.loadNodes();
    return _AchievementPayload(catalog: catalog, nodes: nodes);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _openedModule == null && _openedNodeQuest == null,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) {
          return;
        }
        _handleBack();
      },
      child: FutureBuilder<_AchievementPayload>(
        future: _payloadFuture,
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(strokeWidth: 1.5),
            );
          }
          final payload = snapshot.data!;
          final paths = [...cultivationPaths]
            ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
          final selectedPath = paths.firstWhere(
            (path) => path.id == widget.selectedPathId,
          );
          final completedNodeIds =
              widget.controller.state.completedLearningTreeNodeIds;
          final achievements = _achievementService.moduleAchievements(
            catalog: payload.catalog,
            nodes: payload.nodes,
            completedNodeIds: completedNodeIds,
            appPathId: selectedPath.id,
          );
          final resourceAmount = widget.controller.learningResourceForPath(
            selectedPath.id,
          );
          if (_openedNodeQuest != null) {
            return QuestReaderScreen(
              client: _client,
              localContentLoader: _loadContentForNodeId,
              quest: _openedNodeQuest!.quest,
              alreadyCompleted: true,
              readOnly: true,
              onClose: () => setState(() => _openedNodeQuest = null),
              onCompleted: (_) {},
              onBottomBarChanged: (_) {},
            );
          }
          if (_openedModule != null) {
            return _ModuleNodeList(
              openedModule: _openedModule!,
              completedNodeIds: completedNodeIds,
              onBack: _closeModule,
              onOpenNode: _openCompletedNode,
            );
          }
          return ListView(
            key: Key('learningTreePage_${widget.selectedPathId}'),
            padding: const EdgeInsets.fromLTRB(2, 32, 2, 154),
            children: [
              _AchievementOverview(
                pathName: selectedPath.name,
                pathId: selectedPath.id,
                resourceAmount: resourceAmount,
                achievements: achievements,
              ),
              const SizedBox(height: 16),
              if (achievements.isEmpty)
                const _EmptyAchievementState()
              else
                ..._groupedAchievementSections(context, achievements),
            ],
          );
        },
      ),
    );
  }

  List<Widget> _groupedAchievementSections(
    BuildContext context,
    List<ModuleAchievement> achievements,
  ) {
    final sections = <Widget>[];
    String? currentSubject;
    for (final achievement in achievements) {
      if (achievement.subjectId != currentSubject) {
        currentSubject = achievement.subjectId;
        if (sections.isNotEmpty) {
          sections.add(const SizedBox(height: 6));
        }
      }
      sections.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _AchievementCard(
            achievement: achievement,
            onOpen: () => _openModule(achievement),
          ),
        ),
      );
    }
    return sections;
  }

  Future<LearningContent?> _loadContentForNodeId(String nodeId) async {
    final node = _openedNodeQuest?.node;
    if (node == null || node.id != nodeId) {
      return null;
    }
    return _repository.contentForNode(node);
  }

  void _openModule(ModuleAchievement achievement) async {
    _notifyDetailOpenChanged(true);
    await Future<void>.delayed(_moduleOpenDelay);
    final payload = await _payloadFuture;
    if (!mounted) {
      return;
    }
    final nodes = payload.nodes
        .where(
          (node) =>
              _appPathId(node.pathId) == achievement.pathId &&
              node.subjectId == achievement.subjectId &&
              node.areaId == achievement.areaId &&
              node.moduleId == achievement.moduleId,
        )
        .toList(growable: false);
    setState(() {
      _openedModule = _OpenedModule(achievement: achievement, nodes: nodes);
    });
  }

  void _closeModule() {
    setState(() {
      _openedModule = null;
      _openedNodeQuest = null;
    });
    _notifyDetailOpenChanged(false);
  }

  void _handleBack() {
    if (_openedNodeQuest != null) {
      setState(() => _openedNodeQuest = null);
      return;
    }
    if (_openedModule != null) {
      _closeModule();
    }
  }

  void _openCompletedNode(LearningNode node) {
    setState(() {
      _openedNodeQuest = _NodeQuest(node: node, quest: _questFromNode(node));
    });
  }

  LearningQuest _questFromNode(LearningNode node) {
    return LearningQuest(
      id: 'completed_${node.id}',
      nodeId: node.id,
      pathId: _appPathId(node.pathId),
      subjectId: node.subjectId,
      areaId: node.areaId,
      moduleId: node.moduleId,
      title: node.title,
      topic: node.learningObjective,
      description: node.shortDescription,
      estimatedMinutes: node.estimatedMinutes,
      difficulty: _difficultyLabel(node.difficulty),
      rewardType: node.rewardType,
      rewardAmount: node.rewardAmount,
      reward: QuestReward.forType(node.rewardType, node.rewardAmount),
      status: 'completed',
    );
  }

  String _difficultyLabel(int difficulty) {
    if (difficulty >= 5) {
      return 'hard';
    }
    if (difficulty >= 3) {
      return 'medium';
    }
    return 'easy';
  }

  String _appPathId(String pathId) {
    return switch (pathId) {
      'sapere' => 'knowledge',
      'mondo' => 'world',
      'se' => 'self',
      _ => pathId,
    };
  }

  void _notifyDetailOpenChanged(bool open) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.onDetailOpenChanged?.call(open);
    });
  }
}

class _OpenedModule {
  const _OpenedModule({required this.achievement, required this.nodes});

  final ModuleAchievement achievement;
  final List<LearningNode> nodes;
}

class _NodeQuest {
  const _NodeQuest({required this.node, required this.quest});

  final LearningNode node;
  final LearningQuest quest;
}

class _ModuleNodeList extends StatelessWidget {
  const _ModuleNodeList({
    required this.openedModule,
    required this.completedNodeIds,
    required this.onBack,
    required this.onOpenNode,
  });

  final _OpenedModule openedModule;
  final Set<String> completedNodeIds;
  final VoidCallback onBack;
  final ValueChanged<LearningNode> onOpenNode;

  @override
  Widget build(BuildContext context) {
    final achievement = openedModule.achievement;
    final nodes = [...openedModule.nodes]
      ..sort((a, b) {
        final byDifficulty = a.difficulty.compareTo(b.difficulty);
        if (byDifficulty != 0) {
          return byDifficulty;
        }
        return a.title.compareTo(b.title);
      });
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 2),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: Stack(
          fit: StackFit.expand,
          children: [
            ListView(
              key: Key('moduleNodes_${achievement.moduleId}'),
              clipBehavior: Clip.hardEdge,
              padding: const EdgeInsets.fromLTRB(2, 12, 6, 190),
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: Container(
                    width: 42,
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: .5),
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      tooltip: 'Chiudi',
                      onPressed: onBack,
                      icon: const Icon(Icons.close_rounded),
                      iconSize: 20,
                      color: Colors.white70,
                      padding: EdgeInsets.zero,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                InkCard(
                  padding: const EdgeInsets.fromLTRB(14, 8, 14, 15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        achievement.title,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              color: Colors.white.withValues(alpha: .94),
                              fontWeight: FontWeight.w800,
                              height: 1.16,
                            ),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        achievement.description,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.white.withValues(alpha: .62),
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _ProgressLine(
                        progress: achievement.progress,
                        unlocked: achievement.unlocked,
                      ),
                      const SizedBox(height: 10),
                      _MetricLine(
                        completed: achievement.completedNodes,
                        total: achievement.totalNodes,
                        rewardValue: achievement.totalRewardValue,
                        rewardType: achievement.rewardType,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                if (nodes.isEmpty)
                  const _EmptyModuleNodeState()
                else
                  ...nodes.map(
                    (node) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _ModuleNodeCard(
                        node: node,
                        completed: completedNodeIds.contains(node.id),
                        onOpen: () => onOpenNode(node),
                      ),
                    ),
                  ),
              ],
            ),
            const Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _ModuleBottomShadow(),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModuleBottomShadow extends StatelessWidget {
  const _ModuleBottomShadow();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        height: 124,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.black.withValues(alpha: 0),
              Colors.black.withValues(alpha: .42),
              Colors.black.withValues(alpha: .78),
            ],
            stops: const [0, .56, 1],
          ),
        ),
      ),
    );
  }
}

class _ModuleNodeCard extends StatelessWidget {
  const _ModuleNodeCard({
    required this.node,
    required this.completed,
    required this.onOpen,
  });

  final LearningNode node;
  final bool completed;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final rewardLabel = QuestReward.resourceLabelForType(node.rewardType);
    final textAlpha = completed ? .88 : .52;
    return InkCard(
      padding: const EdgeInsets.fromLTRB(13, 13, 13, 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: completed ? .14 : .07),
              shape: BoxShape.circle,
            ),
            child: Icon(
              completed
                  ? Icons.check_rounded
                  : Icons.radio_button_unchecked_rounded,
              size: 17,
              color: Colors.white.withValues(alpha: completed ? .86 : .48),
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  node.title,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: Colors.white.withValues(alpha: textAlpha),
                    fontWeight: FontWeight.w700,
                    height: 1.18,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  node.shortDescription,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.white.withValues(alpha: completed ? .6 : .42),
                    height: 1.32,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 7,
                  runSpacing: 6,
                  children: [
                    _InfoPill(label: 'livello', value: '${node.difficulty}'),
                    _InfoPill(
                      label: rewardLabel,
                      value: '${node.rewardAmount}',
                    ),
                    _InfoPill(
                      label: completed ? 'rileggibile' : 'non completata',
                      value: completed ? 'OK' : 'NO',
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          FilledButton.tonal(
            onPressed: completed ? onOpen : null,
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              minimumSize: const Size(0, 36),
            ),
            child: Text(completed ? 'Rileggi' : 'Locked'),
          ),
        ],
      ),
    );
  }
}

class _EmptyModuleNodeState extends StatelessWidget {
  const _EmptyModuleNodeState();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 34),
      child: Text(
        'Nessun nodo collegato a questo achievement.',
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: Colors.white.withValues(alpha: .62),
        ),
      ),
    );
  }
}

class _AchievementOverview extends StatelessWidget {
  const _AchievementOverview({
    required this.pathName,
    required this.pathId,
    required this.resourceAmount,
    required this.achievements,
  });

  final String pathName;
  final String pathId;
  final int resourceAmount;
  final List<ModuleAchievement> achievements;

  @override
  Widget build(BuildContext context) {
    final unlocked = achievements.where((item) => item.unlocked).length;
    final total = achievements.length;
    final progress = total == 0 ? 0.0 : unlocked / total;
    final resourceLabel = QuestReward.resourceLabelForPath(pathId);
    return InkCard(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _OverviewProgressRing(progress: progress, unlocked: unlocked),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pathName,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: Colors.white.withValues(alpha: .9),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '$unlocked/$total achievement sbloccati',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: Colors.white.withValues(alpha: .58),
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              _InfoPill(label: resourceLabel, value: '$resourceAmount'),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 5,
              backgroundColor: Colors.white.withValues(alpha: .08),
              color: Colors.white.withValues(alpha: .78),
            ),
          ),
        ],
      ),
    );
  }
}

class _OverviewProgressRing extends StatelessWidget {
  const _OverviewProgressRing({required this.progress, required this.unlocked});

  final double progress;
  final int unlocked;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 42,
      height: 42,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CircularProgressIndicator(
            value: progress,
            strokeWidth: 2,
            backgroundColor: Colors.white.withValues(alpha: .08),
            color: Colors.white.withValues(alpha: .8),
          ),
          Icon(
            unlocked > 0
                ? Icons.workspace_premium_rounded
                : Icons.lock_outline_rounded,
            size: 18,
            color: Colors.white.withValues(alpha: .78),
          ),
        ],
      ),
    );
  }
}

class _AchievementPayload {
  const _AchievementPayload({required this.catalog, required this.nodes});

  final List<LearningPath> catalog;
  final List<LearningNode> nodes;
}

class _InfoPill extends StatelessWidget {
  const _InfoPill({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(9, 6, 10, 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .07),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: Colors.white.withValues(alpha: .82),
              fontFeatures: const [FontFeature.tabularFigures()],
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: Colors.white.withValues(alpha: .55),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _AchievementIcon extends StatelessWidget {
  const _AchievementIcon({required this.icon, required this.unlocked});

  final IconData icon;
  final bool unlocked;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: unlocked ? .14 : .07),
        shape: BoxShape.circle,
      ),
      child: Icon(
        icon,
        size: 18,
        color: Colors.white.withValues(alpha: unlocked ? .9 : .58),
      ),
    );
  }
}

class _MetricLine extends StatelessWidget {
  const _MetricLine({
    required this.completed,
    required this.total,
    required this.rewardValue,
    required this.rewardType,
  });

  final int completed;
  final int total;
  final int rewardValue;
  final String rewardType;

  @override
  Widget build(BuildContext context) {
    final label = QuestReward.resourceLabelForType(rewardType);
    return Wrap(
      spacing: 8,
      runSpacing: 6,
      children: [
        _InfoPill(label: 'nodi', value: '$completed/$total'),
        _InfoPill(label: label, value: '$rewardValue'),
      ],
    );
  }
}

class _ProgressLine extends StatelessWidget {
  const _ProgressLine({required this.progress, required this.unlocked});

  final double progress;
  final bool unlocked;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 5,
              backgroundColor: Colors.white.withValues(alpha: .08),
              color: Colors.white.withValues(alpha: unlocked ? .9 : .62),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          '${(progress * 100).round()}%',
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: Colors.white.withValues(alpha: .56),
            fontFeatures: const [FontFeature.tabularFigures()],
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _AchievementCard extends StatelessWidget {
  const _AchievementCard({required this.achievement, required this.onOpen});

  final ModuleAchievement achievement;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: onOpen,
      child: InkCard(
        padding: const EdgeInsets.fromLTRB(13, 13, 13, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _AchievementIcon(
                  icon: _statusIcon,
                  unlocked: achievement.unlocked,
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        achievement.title,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: Colors.white.withValues(
                            alpha: achievement.unlocked ? .96 : .82,
                          ),
                          fontWeight: FontWeight.w700,
                          height: 1.18,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: Colors.white.withValues(alpha: .45),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _ProgressLine(
              progress: achievement.progress,
              unlocked: achievement.unlocked,
            ),
            const SizedBox(height: 10),
            _MetricLine(
              completed: achievement.completedNodes,
              total: achievement.totalNodes,
              rewardValue: achievement.totalRewardValue,
              rewardType: achievement.rewardType,
            ),
          ],
        ),
      ),
    );
  }

  IconData get _statusIcon {
    if (achievement.unlocked) {
      return Icons.workspace_premium_rounded;
    }
    if (achievement.started) {
      return Icons.timelapse_rounded;
    }
    return Icons.lock_outline_rounded;
  }
}

class _EmptyAchievementState extends StatelessWidget {
  const _EmptyAchievementState();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 42),
      child: Text(
        'Nessun achievement disponibile per questa Via.',
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: Colors.white.withValues(alpha: .62),
        ),
      ),
    );
  }
}
