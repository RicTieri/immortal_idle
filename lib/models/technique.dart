import 'dart:math';

enum TechniqueEffect {
  flatQiProduction,
  qiCapacity,
  productionMultiplier,
  offlineCapacity,
  breakthroughChance,
}

class Technique {
  const Technique({
    required this.id,
    required this.name,
    required this.description,
    required this.baseCost,
    required this.costMultiplier,
    required this.effect,
    required this.effectValue,
    required this.effectLabel,
  });

  final String id;
  final String name;
  final String description;
  final double baseCost;
  final double costMultiplier;
  final TechniqueEffect effect;
  final double effectValue;
  final String effectLabel;

  double costAtLevel(int level) => baseCost * pow(costMultiplier, level);
}
