class Realm {
  const Realm({required this.name, required this.description});

  final String name;
  final String description;
}

class BreakthroughRequirement {
  const BreakthroughRequirement({
    required this.qi,
    required this.stability,
    required this.harmony,
  });

  final double qi;
  final double stability;
  final double harmony;
}
