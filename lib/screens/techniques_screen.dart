import 'package:flutter/material.dart';

import '../data/game_content.dart';
import '../models/technique.dart';
import '../services/game_controller.dart';
import '../widgets/game_widgets.dart';

class TechniquesScreen extends StatelessWidget {
  const TechniquesScreen({super.key, required this.controller});

  final GameController controller;

  @override
  Widget build(BuildContext context) {
    return ListView(
      key: const Key('techniquesPage'),
      padding: const EdgeInsets.fromLTRB(0, 22, 0, 10),
      children: [
        _PracticePanel(controller: controller),
        const SizedBox(height: 14),
        ...techniques.map(
          (technique) => Padding(
            padding: const EdgeInsets.only(bottom: 11),
            child: _TechniqueCard(technique: technique, controller: controller),
          ),
        ),
      ],
    );
  }
}

class _PracticePanel extends StatelessWidget {
  const _PracticePanel({required this.controller});

  final GameController controller;

  @override
  Widget build(BuildContext context) {
    return InkCard(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _CircleAction(
            key: const Key('wuWeiButton'),
            label: 'Wu-Wei',
            icon: Icons.balance_rounded,
            onPressed: controller.canPracticeWuWei
                ? controller.practiceWuWei
                : null,
            countdownProgress: controller.wuWeiCooldownProgress,
            countdownLabel: _formatCooldown(controller.wuWeiCooldownRemaining),
          ),
          Container(
            height: 34,
            width: 1,
            color: Colors.white.withValues(alpha: .12),
          ),
          _CircleAction(
            key: const Key('vigorousBreathButton'),
            label: 'Respiro vigoroso',
            icon: Icons.bolt_outlined,
            onPressed: controller.vigorousBreath,
            countdownProgress: controller.vigorousBreathProgress,
            countdownLabel: _formatCountdown(
              controller.vigorousBreathRemaining,
            ),
          ),
        ],
      ),
    );
  }

  String? _formatCountdown(Duration remaining) {
    if (remaining == Duration.zero) {
      return null;
    }
    final seconds = remaining.inSeconds.clamp(
      0,
      GameController.vigorousBreathDuration.inSeconds,
    );
    final minutesPart = seconds ~/ 60;
    final secondsPart = (seconds % 60).toString().padLeft(2, '0');
    return '$minutesPart:$secondsPart';
  }

  String? _formatCooldown(Duration remaining) {
    if (remaining == Duration.zero) {
      return null;
    }
    return '${remaining.inSeconds.clamp(0, GameController.wuWeiCooldown.inSeconds)}s';
  }
}

class _TechniqueCard extends StatelessWidget {
  const _TechniqueCard({required this.technique, required this.controller});

  final Technique technique;
  final GameController controller;

  @override
  Widget build(BuildContext context) {
    final level = controller.state.techniqueLevel(technique.id);
    final cost = controller.costOf(technique);
    final progress = (controller.state.qi / cost).clamp(0.0, 1.0);
    final description =
        '${technique.name}. ${technique.effectLabel}. Costo ${formatNumber(cost)} Qi.';

    return Tooltip(
      message: description,
      child: Semantics(
        label: description,
        child: InkCard(
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: .14),
                  ),
                ),
                child: Icon(
                  _techniqueIcon(technique.id),
                  color: Colors.white70,
                  size: 22,
                ),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      technique.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: Colors.white.withValues(alpha: .82),
                        letterSpacing: .4,
                      ),
                    ),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: progress,
                      minHeight: 2,
                      borderRadius: BorderRadius.circular(5),
                      backgroundColor: Colors.white.withValues(alpha: .09),
                      color: Colors.white.withValues(alpha: .64),
                    ),
                    const SizedBox(height: 8),
                    _TechniqueStats(
                      level: level,
                      detail: _statDetail(technique, level, controller),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 15),
              Text(
                formatNumber(cost),
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: Colors.white.withValues(alpha: .72),
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filledTonal(
                key: Key('buy_${technique.id}'),
                tooltip: technique.name,
                onPressed: controller.canAfford(technique)
                    ? () => controller.purchase(technique)
                    : null,
                icon: const Icon(Icons.add_rounded),
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _techniqueIcon(String id) {
    return switch (id) {
      'slow_breath' => Icons.air_rounded,
      'rooted_posture' => Icons.self_improvement_rounded,
      'calm_dantian' => Icons.blur_circular_rounded,
      'mountain_silence' => Icons.landscape_outlined,
      'subtle_meridians' => Icons.hub_outlined,
      _ => Icons.auto_awesome_outlined,
    };
  }

  String _statDetail(
    Technique technique,
    int level,
    GameController controller,
  ) {
    final total = technique.effectValue * level;
    return switch (technique.effect) {
      TechniqueEffect.flatQiProduction => '+${formatNumber(total)} Qi/sec',
      TechniqueEffect.qiCapacity => 'max ${formatNumber(controller.maxQi)} Qi',
      TechniqueEffect.productionMultiplier =>
        '+${(total * 100).toStringAsFixed(0)}% prod',
      TechniqueEffect.offlineCapacity =>
        '+${(total * 100).toStringAsFixed(0)}% offline',
      TechniqueEffect.breakthroughChance => '+${formatNumber(total)}% soglia',
    };
  }
}

class _TechniqueStats extends StatelessWidget {
  const _TechniqueStats({required this.level, required this.detail});

  final int level;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelSmall?.copyWith(
      color: Colors.white.withValues(alpha: .7),
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return Row(
      children: [
        Text('Lv $level', style: style),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            detail,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.end,
            style: style?.copyWith(color: Colors.white.withValues(alpha: .82)),
          ),
        ),
      ],
    );
  }
}

class _CircleAction extends StatelessWidget {
  const _CircleAction({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.countdownProgress,
    this.countdownLabel,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final double? countdownProgress;
  final String? countdownLabel;

  @override
  Widget build(BuildContext context) {
    final progress = countdownProgress?.clamp(0.0, 1.0) ?? 0.0;
    final active = countdownLabel != null && progress > 0;
    return Tooltip(
      message: active ? '$label: $countdownLabel' : label,
      child: Semantics(
        button: true,
        label: active ? '$label, $countdownLabel rimanenti' : label,
        child: SizedBox.square(
          dimension: 58,
          child: Stack(
            alignment: Alignment.center,
            children: [
              IconButton.outlined(
                onPressed: onPressed,
                icon: Icon(icon),
                color: active ? Colors.white : Colors.white70,
                iconSize: 25,
                padding: const EdgeInsets.all(13),
              ),
              if (active)
                IgnorePointer(
                  child: SizedBox.square(
                    key: const Key('actionCountdownRing'),
                    dimension: 58,
                    child: CircularProgressIndicator(
                      value: progress,
                      strokeWidth: 2.4,
                      backgroundColor: Colors.white.withValues(alpha: .1),
                      color: Colors.white.withValues(alpha: .86),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
