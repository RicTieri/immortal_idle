import 'package:flutter/material.dart';

import '../models/realm.dart';
import '../services/game_controller.dart';
import '../widgets/game_widgets.dart';

class BreakthroughScreen extends StatelessWidget {
  const BreakthroughScreen({super.key, required this.controller});

  final GameController controller;

  @override
  Widget build(BuildContext context) {
    final target = controller.requirement;
    return ListView(
      key: const Key('breakthroughPage'),
      padding: const EdgeInsets.fromLTRB(0, 22, 0, 10),
      children: [
        if (target == null)
          const InkCard(
            child: Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 36),
                child: Icon(Icons.all_inclusive_rounded, size: 40),
              ),
            ),
          )
        else ...[
          _ChanceCard(controller: controller),
          const SizedBox(height: 12),
          _RequirementCard(controller: controller, target: target),
          const SizedBox(height: 22),
          Center(
            child: Tooltip(
              message: 'Tenta il breakthrough',
              child: Semantics(
                label: 'Tenta il breakthrough',
                button: true,
                child: FilledButton(
                  key: const Key('breakthroughButton'),
                  onPressed: controller.canAttemptBreakthrough
                      ? controller.attemptBreakthrough
                      : null,
                  style: FilledButton.styleFrom(
                    shape: const CircleBorder(),
                    padding: const EdgeInsets.all(21),
                  ),
                  child: const Icon(Icons.flare_rounded, size: 30),
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          _StageTransitionCard(controller: controller),
        ],
      ],
    );
  }
}

class _StageTransitionCard extends StatelessWidget {
  const _StageTransitionCard({required this.controller});

  final GameController controller;

  @override
  Widget build(BuildContext context) {
    return InkCard(
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
      child: Row(
        children: [
          Expanded(
            child: _StageLabel(
              label: 'Livello attuale',
              value: controller.stageName,
              alignment: CrossAxisAlignment.start,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Icon(
              Icons.arrow_forward_rounded,
              size: 18,
              color: Colors.white.withValues(alpha: .48),
            ),
          ),
          Expanded(
            child: _StageLabel(
              label: 'Ascensione',
              value: controller.nextStageName,
              alignment: CrossAxisAlignment.end,
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }
}

class _StageLabel extends StatelessWidget {
  const _StageLabel({
    required this.label,
    required this.value,
    required this.alignment,
    this.textAlign = TextAlign.left,
  });

  final String label;
  final String value;
  final CrossAxisAlignment alignment;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: alignment,
      children: [
        Text(
          label,
          textAlign: textAlign,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: Colors.white.withValues(alpha: .52),
          ),
        ),
        const SizedBox(height: 5),
        Text(
          value,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: textAlign,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: Colors.white.withValues(alpha: .86),
            fontWeight: FontWeight.w700,
            height: 1.16,
          ),
        ),
      ],
    );
  }
}

class _ChanceCard extends StatelessWidget {
  const _ChanceCard({required this.controller});

  final GameController controller;

  @override
  Widget build(BuildContext context) {
    final chance = controller.breakthroughChance / 100;
    return Tooltip(
      message: 'Probabilita di successo ${(chance * 100).round()}%',
      child: InkCard(
        child: Center(
          child: Semantics(
            label: 'Probabilita di successo',
            value: '${(chance * 100).round()}%',
            child: SizedBox(
              height: 94,
              width: 94,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  CircularProgressIndicator(
                    value: chance,
                    strokeWidth: 2,
                    backgroundColor: Colors.white.withValues(alpha: .1),
                    color: Colors.white.withValues(alpha: .88),
                  ),
                  Icon(
                    controller.state.breakthroughFailures > 0
                        ? Icons.autorenew_rounded
                        : Icons.arrow_upward_rounded,
                    color: Colors.white70,
                    size: 26,
                  ),
                  Positioned(
                    bottom: 0,
                    child: Text(
                      '${(chance * 100).round()}%',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: Colors.white.withValues(alpha: .78),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RequirementCard extends StatelessWidget {
  const _RequirementCard({required this.controller, required this.target});

  final GameController controller;
  final BreakthroughRequirement target;

  @override
  Widget build(BuildContext context) {
    final state = controller.state;
    return InkCard(
      child: Column(
        children: [
          _RequirementRow(
            icon: Icons.blur_on_rounded,
            label: 'Qi',
            current: state.qi,
            required: target.qi,
          ),
          const SizedBox(height: 22),
          _RequirementRow(
            icon: Icons.shield_outlined,
            label: 'Stabilita',
            current: state.stability,
            required: target.stability,
            percentValue: true,
          ),
          const SizedBox(height: 22),
          _RequirementRow(
            icon: Icons.balance_rounded,
            label: 'Armonia',
            current: state.harmony,
            required: target.harmony,
            percentValue: true,
          ),
        ],
      ),
    );
  }
}

class _RequirementRow extends StatelessWidget {
  const _RequirementRow({
    required this.icon,
    required this.label,
    required this.current,
    required this.required,
    this.percentValue = false,
  });

  final IconData icon;
  final String label;
  final double current;
  final double required;
  final bool percentValue;

  @override
  Widget build(BuildContext context) {
    final reached = current >= required;
    final progress = percentValue
        ? (current / 100).clamp(0.0, 1.0)
        : (current / required).clamp(0.0, 1.0);
    final currentText = formatNumber(
      current.clamp(0, percentValue ? 100 : double.infinity),
    );
    final maxText = percentValue ? '100' : formatNumber(required);
    final valueText = '$currentText / $maxText';
    final requirementText = percentValue
        ? ' richiesto ${formatNumber(required)}'
        : '';
    return Tooltip(
      message: '$label $valueText$requirementText',
      child: Semantics(
        label: label,
        value: '${(progress * 100).round()}%',
        child: Row(
          children: [
            Icon(icon, color: Colors.white70, size: 22),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: Colors.white.withValues(alpha: .82),
                      letterSpacing: .4,
                    ),
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: progress,
                    minHeight: 3,
                    borderRadius: BorderRadius.circular(5),
                    backgroundColor: Colors.white.withValues(alpha: .08),
                    color: Colors.white.withValues(alpha: reached ? .9 : .4),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    valueText,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: Colors.white.withValues(alpha: .68),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Icon(
              reached ? Icons.check_rounded : Icons.lock_outline_rounded,
              size: 19,
              color: Colors.white.withValues(alpha: reached ? .9 : .36),
            ),
          ],
        ),
      ),
    );
  }
}
