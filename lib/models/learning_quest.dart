import 'quest_reward.dart';

class LearningQuest {
  const LearningQuest({
    required this.id,
    required this.nodeId,
    required this.pathId,
    required this.subjectId,
    required this.areaId,
    required this.moduleId,
    required this.title,
    required this.topic,
    required this.description,
    required this.estimatedMinutes,
    required this.difficulty,
    required this.rewardType,
    required this.rewardAmount,
    required this.reward,
    this.status = 'available',
  });

  factory LearningQuest.fromJson(Map<String, dynamic> json) {
    final rewardType = json['rewardType'] as String? ?? 'xp';
    final rewardAmount = (json['rewardAmount'] as num?)?.toInt() ?? 0;
    final rawReward = json['reward'] as Map<String, dynamic>?;
    return LearningQuest(
      id: json['id'] as String? ?? '',
      nodeId: json['nodeId'] as String? ?? json['node_id'] as String? ?? '',
      pathId: json['pathId'] as String? ?? 'knowledge',
      subjectId: json['subjectId'] as String? ?? '',
      areaId: json['areaId'] as String? ?? '',
      moduleId: json['moduleId'] as String? ?? '',
      title: json['title'] as String? ?? 'Pratica di comprensione',
      topic: json['topic'] as String? ?? 'Comprensione',
      description: json['description'] as String? ?? '',
      estimatedMinutes: (json['estimatedMinutes'] as num?)?.toInt() ?? 8,
      difficulty: json['difficulty'] as String? ?? 'easy',
      rewardType: rewardType,
      rewardAmount: rewardAmount,
      reward: rawReward == null
          ? QuestReward.forType(rewardType, rewardAmount)
          : QuestReward.fromJson(rawReward),
      status: json['status'] as String? ?? 'available',
    );
  }

  final String id;
  final String nodeId;
  final String pathId;
  final String subjectId;
  final String areaId;
  final String moduleId;
  final String title;
  final String topic;
  final String description;
  final int estimatedMinutes;
  final String difficulty;
  final String rewardType;
  final int rewardAmount;
  final QuestReward reward;
  final String status;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'nodeId': nodeId,
    'pathId': pathId,
    'subjectId': subjectId,
    'areaId': areaId,
    'moduleId': moduleId,
    'title': title,
    'topic': topic,
    'description': description,
    'estimatedMinutes': estimatedMinutes,
    'difficulty': difficulty,
    'rewardType': rewardType,
    'rewardAmount': rewardAmount,
    'reward': reward.toJson(),
    'status': status,
  };

  LearningQuest copyWith({QuestReward? reward, String? status}) {
    return LearningQuest(
      id: id,
      nodeId: nodeId,
      pathId: pathId,
      subjectId: subjectId,
      areaId: areaId,
      moduleId: moduleId,
      title: title,
      topic: topic,
      description: description,
      estimatedMinutes: estimatedMinutes,
      difficulty: difficulty,
      rewardType: rewardType,
      rewardAmount: rewardAmount,
      reward: reward ?? this.reward,
      status: status ?? this.status,
    );
  }
}
