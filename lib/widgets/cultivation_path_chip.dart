import 'package:flutter/material.dart';

import '../models/cultivation_path.dart';

class CultivationPathChip extends StatelessWidget {
  const CultivationPathChip({
    super.key,
    required this.label,
    required this.symbol,
    required this.selected,
    required this.onSelected,
    this.path,
  });

  final String label;
  final String symbol;
  final bool selected;
  final VoidCallback onSelected;
  final CultivationPath? path;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onSelected,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: 42,
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: selected
                  ? Colors.white
                  : Colors.black.withValues(alpha: .28),
              border: Border.all(
                color: Colors.white.withValues(alpha: selected ? .0 : .12),
              ),
            ),
            child: Text(
              symbol,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: selected ? Colors.black : Colors.white70,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
