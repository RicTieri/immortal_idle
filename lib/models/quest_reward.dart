class QuestReward {
  const QuestReward({this.shen = 0, this.xp = 0, this.jing = 0});

  factory QuestReward.forPath(String pathId, int amount) {
    return switch (pathId) {
      'world' => QuestReward(shen: amount),
      'self' => QuestReward(jing: amount),
      _ => QuestReward(xp: amount),
    };
  }

  factory QuestReward.forType(String rewardType, int amount) {
    return switch (rewardType) {
      'shen' => QuestReward(shen: amount),
      'essenza' || 'jing' => QuestReward(jing: amount),
      _ => QuestReward(xp: amount),
    };
  }

  factory QuestReward.fromJson(Map<String, dynamic> json) {
    return QuestReward(
      shen: (json['shen'] as num?)?.toInt() ?? 0,
      xp: (json['xp'] as num?)?.toInt() ?? 0,
      jing: (json['jing'] as num?)?.toInt() ?? 0,
    );
  }

  final int shen;
  final int xp;
  final int jing;

  static String resourceLabelForPath(String pathId) {
    return switch (pathId) {
      'world' => 'Shen',
      'self' => 'Essenza',
      _ => 'XP',
    };
  }

  static String resourceLabelForType(String rewardType) {
    return switch (rewardType) {
      'shen' => 'Shen',
      'essenza' || 'jing' => 'Essenza',
      _ => 'XP',
    };
  }

  int amountForPath(String pathId) {
    return switch (pathId) {
      'world' => shen,
      'self' => jing,
      _ => xp,
    };
  }

  int get highestAmount {
    var amount = shen;
    if (xp > amount) {
      amount = xp;
    }
    if (jing > amount) {
      amount = jing;
    }
    return amount;
  }

  QuestReward normalizedForPath(String pathId) {
    final primaryAmount = amountForPath(pathId);
    return QuestReward.forPath(
      pathId,
      primaryAmount > 0 ? primaryAmount : highestAmount,
    );
  }

  String get displayLabel {
    final parts = <String>[];
    if (shen > 0) {
      parts.add('+$shen Shen');
    }
    if (xp > 0) {
      parts.add('+$xp XP');
    }
    if (jing > 0) {
      parts.add('+$jing Essenza');
    }
    return parts.isEmpty ? '+0' : parts.join(' • ');
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'shen': shen,
    'xp': xp,
    'jing': jing,
  };

  QuestReward scaled(double multiplier) {
    return QuestReward(
      shen: multiplier > 0 ? (shen * multiplier).round() : 0,
      xp: (xp * multiplier).round(),
      jing: multiplier > 0 ? (jing * multiplier).round() : 0,
    );
  }
}
