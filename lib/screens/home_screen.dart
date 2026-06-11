import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../data/cultivation_paths.dart';
import '../services/game_controller.dart';
import '../widgets/cultivation_path_chip.dart';
import '../widgets/cosmic_reference_particle_wallpaper.dart';
import '../widgets/game_widgets.dart';
import 'breakthrough_screen.dart';
import 'learning_tree_screen.dart';
import 'quests_screen.dart';
import 'techniques_screen.dart';

const _pathButtonsFadeDuration = Duration(milliseconds: 360);

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.controller});

  final GameController controller;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _meditationPage = 1;
  static const _questsPage = 3;
  static const _learningTreePage = 4;
  static final _initialPathId = cultivationPaths.first.id;
  int _selectedPage = _meditationPage;
  String _selectedQuestPathId = _initialPathId;
  String _selectedLearningTreePathId = _initialPathId;
  bool _questReaderOpen = false;
  bool _learningTreeDetailOpen = false;
  Widget? _questReaderBottomBar;

  GameController get controller => widget.controller;

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    super.dispose();
  }

  void _selectPage(int page) {
    final previousPage = _selectedPage;
    setState(() {
      if (page != _questsPage) {
        _questReaderOpen = false;
        _questReaderBottomBar = null;
      }
      if (page != _learningTreePage) {
        _learningTreeDetailOpen = false;
      }
      _selectedPage = page;
    });
    if (previousPage != page) {
      _resetPathSelectionAfterExit(previousPage);
    }
  }

  Future<void> _resetPathSelectionAfterExit(int page) async {
    if (page != _questsPage && page != _learningTreePage) {
      return;
    }
    await Future<void>.delayed(_pathButtonsFadeDuration);
    if (!mounted || _selectedPage == page) {
      return;
    }
    setState(() {
      if (page == _questsPage) {
        _selectedQuestPathId = _initialPathId;
      } else {
        _selectedLearningTreePathId = _initialPathId;
      }
    });
  }

  void _meditate() {
    if (_selectedPage != _meditationPage) {
      _selectPage(_meditationPage);
    }
    controller.meditate();
  }

  void _selectPath(String pathId) {
    setState(() {
      _selectedQuestPathId = pathId;
      _questReaderOpen = false;
      _questReaderBottomBar = null;
    });
    _selectPage(_questsPage);
  }

  void _selectLearningTreePath(String pathId) {
    setState(() {
      _selectedLearningTreePathId = pathId;
      _learningTreeDetailOpen = false;
    });
    _selectPage(_learningTreePage);
  }

  void _openLearningTree() => _selectPage(_learningTreePage);

  void _setQuestReaderOpen(bool open) {
    _setStateOutsideBuild(() {
      if (_questReaderOpen == open) {
        return;
      }
      _questReaderOpen = open;
      if (!open) {
        _questReaderBottomBar = null;
      }
    });
  }

  void _setQuestReaderBottomBar(Widget? bottomBar) {
    _setStateOutsideBuild(() => _questReaderBottomBar = bottomBar);
  }

  void _setLearningTreeDetailOpen(bool open) {
    _setStateOutsideBuild(() {
      if (_learningTreeDetailOpen == open) {
        return;
      }
      _learningTreeDetailOpen = open;
    });
  }

  void _setStateOutsideBuild(VoidCallback update) {
    if (!mounted) {
      return;
    }
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) {
          return;
        }
        setState(update);
      });
      return;
    }
    setState(update);
  }

  @override
  Widget build(BuildContext context) {
    final state = controller.state;
    final qiProgress = (state.qi / controller.maxQi).clamp(0.0, 1.0);

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          CosmicReferenceParticleWallpaper(
            glowIntensity: (.46 + qiProgress).clamp(.46, 1),
            particleDensity: 1 + (state.realmIndex * .12),
            orbitalMotion: .7 + (state.harmony / 230),
            dantianPulse: controller.canAttemptBreakthrough ? 1.6 : 1,
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxHeight < 700;
                final showSidePathButtons = _selectedPage == _meditationPage;
                final showQuestPathButtons =
                    _selectedPage == _questsPage && !_questReaderOpen;
                final showLearningTreePathButtons =
                    _selectedPage == _learningTreePage &&
                    !_learningTreeDetailOpen;
                return Column(
                  children: [
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.zero,
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                _HudRing(
                                  tooltip: 'Qi',
                                  progress: qiProgress,
                                  icon: Icons.blur_on_rounded,
                                  value:
                                      '${formatNumber(state.qi)} / ${formatNumber(controller.maxQi)}',
                                  progressKey: const Key('qiProgress'),
                                ),
                                _HudRing(
                                  tooltip: 'Armonia',
                                  progress: state.harmony / 100,
                                  icon: Icons.balance_rounded,
                                  value: state.harmony.toStringAsFixed(0),
                                  reverse: true,
                                ),
                              ],
                            ),
                            Expanded(
                              child: Stack(
                                children: [
                                  _PageMarker(selectedPage: _selectedPage),
                                  _PageBackdrop(visible: _selectedPage != 1),
                                  Stack(
                                    key: const Key('cultivationPager'),
                                    fit: StackFit.expand,
                                    children: [
                                      _FadePage(
                                        pageIndex: 0,
                                        selectedPage: _selectedPage,
                                        child: TechniquesScreen(
                                          controller: controller,
                                        ),
                                      ),
                                      _FadePage(
                                        pageIndex: 1,
                                        selectedPage: _selectedPage,
                                        child: _MeditationPage(
                                          controller: controller,
                                          onOpenLearningTree: _openLearningTree,
                                        ),
                                      ),
                                      _FadePage(
                                        pageIndex: 2,
                                        selectedPage: _selectedPage,
                                        child: BreakthroughScreen(
                                          controller: controller,
                                        ),
                                      ),
                                      _FadePage(
                                        pageIndex: _questsPage,
                                        selectedPage: _selectedPage,
                                        child: QuestsScreen(
                                          controller: controller,
                                          selectedPathId: _selectedQuestPathId,
                                          onReaderOpenChanged:
                                              _setQuestReaderOpen,
                                          onReaderBottomBarChanged:
                                              _setQuestReaderBottomBar,
                                        ),
                                      ),
                                      _FadePage(
                                        pageIndex: _learningTreePage,
                                        selectedPage: _selectedPage,
                                        child: LearningTreeScreen(
                                          controller: controller,
                                          selectedPathId:
                                              _selectedLearningTreePathId,
                                          onDetailOpenChanged:
                                              _setLearningTreeDetailOpen,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Positioned.fill(
                                    child: Stack(
                                      children: [
                                        _PathButtonsFadeLayer(
                                          visible: showSidePathButtons,
                                          alignment: Alignment.centerRight,
                                          child: _SidePathButtons(
                                            selectedPathId: null,
                                            bottomAligned: false,
                                            onSelected: _selectPath,
                                          ),
                                        ),
                                        _PathButtonsFadeLayer(
                                          visible: showQuestPathButtons,
                                          alignment: Alignment.bottomCenter,
                                          child: _SidePathButtons(
                                            key: ValueKey(
                                              'questPathButtons_$_selectedQuestPathId',
                                            ),
                                            selectedPathId:
                                                _selectedQuestPathId,
                                            bottomAligned: true,
                                            onSelected: _selectPath,
                                          ),
                                        ),
                                        _PathButtonsFadeLayer(
                                          visible: showLearningTreePathButtons,
                                          alignment: Alignment.bottomCenter,
                                          child: _SidePathButtons(
                                            key: ValueKey(
                                              'learningTreePathButtons_$_selectedLearningTreePathId',
                                            ),
                                            selectedPathId:
                                                _selectedLearningTreePathId,
                                            bottomAligned: true,
                                            onSelected: _selectLearningTreePath,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    _questReaderBottomBar ??
                        _ActionBar(
                          compact: compact,
                          selectedPage: _selectedPage,
                          onSelectPage: _selectPage,
                          onMeditate: _meditate,
                        ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _PageBackdrop extends StatelessWidget {
  const _PageBackdrop({required this.visible});

  final bool visible;

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 220),
      opacity: visible ? 1 : 0,
      child: Container(
        margin: EdgeInsets.zero,
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: .54),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: Colors.white.withValues(alpha: .08)),
        ),
      ),
    );
  }
}

class _PageMarker extends StatelessWidget {
  const _PageMarker({required this.selectedPage});

  final int selectedPage;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      key: Key('selectedPage_$selectedPage'),
      label: 'Pagina ${selectedPage + 1}',
      child: const SizedBox.shrink(),
    );
  }
}

class _FadePage extends StatelessWidget {
  const _FadePage({
    required this.pageIndex,
    required this.selectedPage,
    required this.child,
  });

  final int pageIndex;
  final int selectedPage;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final visible = selectedPage == pageIndex;
    return IgnorePointer(
      ignoring: !visible,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
        opacity: visible ? 1 : 0,
        child: child,
      ),
    );
  }
}

class _MeditationPage extends StatelessWidget {
  const _MeditationPage({
    required this.controller,
    required this.onOpenLearningTree,
  });

  final GameController controller;
  final VoidCallback onOpenLearningTree;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.bottomCenter,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 2),
        child: _StatusPulse(
          message: controller.storageWarning ?? controller.message,
          warning: controller.storageWarning != null,
          onPressed: onOpenLearningTree,
        ),
      ),
    );
  }
}

class _HudRing extends StatelessWidget {
  const _HudRing({
    required this.tooltip,
    required this.progress,
    required this.icon,
    required this.value,
    this.progressKey,
    this.reverse = false,
  });

  final String tooltip;
  final double progress;
  final IconData icon;
  final String value;
  final Key? progressKey;
  final bool reverse;

  @override
  Widget build(BuildContext context) {
    final ring = SizedBox(
      width: 34,
      height: 34,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CircularProgressIndicator(
            key: progressKey,
            value: progress,
            strokeWidth: 1.7,
            backgroundColor: Colors.white.withValues(alpha: .1),
            color: Colors.white.withValues(alpha: .84),
          ),
          Icon(icon, size: 15, color: Colors.white.withValues(alpha: .9)),
        ],
      ),
    );
    final valueText = Text(
      value,
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
        color: Colors.white.withValues(alpha: .82),
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
    return Tooltip(
      message: tooltip,
      child: Semantics(
        label: tooltip,
        value: value,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            color: Colors.black.withValues(alpha: .45),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: reverse
                ? [valueText, const SizedBox(width: 8), ring]
                : [ring, const SizedBox(width: 8), valueText],
          ),
        ),
      ),
    );
  }
}

class _StatusPulse extends StatelessWidget {
  const _StatusPulse({
    required this.message,
    required this.warning,
    required this.onPressed,
  });

  final String message;
  final bool warning;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: message,
      child: Semantics(
        button: true,
        label: message,
        child: Material(
          shape: const CircleBorder(),
          color: Colors.transparent,
          child: InkWell(
            key: const Key('learningTreeButton'),
            onTap: onPressed,
            customBorder: const CircleBorder(),
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: .5),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white.withValues(alpha: .1)),
              ),
              child: warning
                  ? const Icon(
                      Icons.cloud_off_outlined,
                      size: 19,
                      color: Colors.white70,
                    )
                  : const Icon(
                      Icons.nature_outlined,
                      size: 19,
                      color: Colors.white70,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ActionBar extends StatelessWidget {
  const _ActionBar({
    required this.compact,
    required this.selectedPage,
    required this.onSelectPage,
    required this.onMeditate,
  });

  final bool compact;
  final int selectedPage;
  final ValueChanged<int> onSelectPage;
  final VoidCallback onMeditate;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: .66),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .72),
            blurRadius: 26,
            spreadRadius: 8,
            offset: const Offset(0, -14),
          ),
        ],
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.black.withValues(alpha: .18),
            Colors.black.withValues(alpha: .76),
            Colors.black.withValues(alpha: .9),
          ],
        ),
      ),
      child: SizedBox(
        width: double.infinity,
        height: compact ? 78 : 88,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _ActionIcon(
                actionKey: const Key('refineButton'),
                tooltip: 'Raffina',
                icon: Icons.auto_awesome_outlined,
                selected: selectedPage == 0,
                onPressed: () => onSelectPage(0),
              ),
              _ActionIcon(
                actionKey: const Key('meditateButton'),
                tooltip: 'Medita',
                icon: Icons.self_improvement_rounded,
                emphasized: true,
                onPressed: onMeditate,
              ),
              _ActionIcon(
                actionKey: const Key('thresholdButton'),
                tooltip: 'Breakthrough',
                icon: Icons.arrow_upward_rounded,
                selected: selectedPage == 2,
                onPressed: () => onSelectPage(2),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SidePathButtons extends StatelessWidget {
  const _SidePathButtons({
    super.key,
    required this.selectedPathId,
    required this.bottomAligned,
    required this.onSelected,
  });

  final String? selectedPathId;
  final bool bottomAligned;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final paths = [...cultivationPaths]
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return Padding(
      padding: EdgeInsets.only(
        right: bottomAligned ? 0 : 2,
        bottom: bottomAligned ? 8 : 0,
      ),
      child: Flex(
        direction: bottomAligned ? Axis.horizontal : Axis.vertical,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var index = 0; index < paths.length; index++)
            Padding(
              padding: bottomAligned
                  ? EdgeInsets.only(right: index == paths.length - 1 ? 0 : 10)
                  : const EdgeInsets.only(bottom: 10),
              child: CultivationPathChip(
                key: !bottomAligned && index == 0
                    ? const Key('questsButton')
                    : Key(
                        '${bottomAligned ? 'pathButton' : 'questEntryButton'}_${paths[index].id}',
                      ),
                label: paths[index].name,
                symbol: paths[index].symbol,
                selected: selectedPathId == paths[index].id,
                onSelected: () => onSelected(paths[index].id),
                path: paths[index],
              ),
            ),
        ],
      ),
    );
  }
}

class _PathButtonsFadeLayer extends StatelessWidget {
  const _PathButtonsFadeLayer({
    required this.visible,
    required this.alignment,
    required this.child,
  });

  final bool visible;
  final Alignment alignment;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: !visible,
      child: Align(
        alignment: alignment,
        child: AnimatedOpacity(
          duration: _pathButtonsFadeDuration,
          curve: Curves.easeOutCubic,
          opacity: visible ? 1 : 0,
          child: child,
        ),
      ),
    );
  }
}

class _ActionIcon extends StatelessWidget {
  const _ActionIcon({
    this.actionKey,
    required this.tooltip,
    required this.icon,
    required this.onPressed,
    this.emphasized = false,
    this.selected = false,
  });

  final Key? actionKey;
  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;
  final bool emphasized;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: Material(
          shape: const CircleBorder(),
          color: emphasized
              ? Colors.white
              : selected
              ? Colors.white.withValues(alpha: .13)
              : Colors.transparent,
          child: IconButton(
            key: actionKey,
            onPressed: onPressed,
            iconSize: emphasized ? 30 : 24,
            color: emphasized ? Colors.black : Colors.white70,
            padding: EdgeInsets.all(emphasized ? 14 : 11),
            icon: Icon(icon),
          ),
        ),
      ),
    );
  }
}
