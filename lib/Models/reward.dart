class Reward {
  final int? id;
  final String name;
  final String icon;
  final int cost;
  final bool isOneTime;
  final String createdAt;

  const Reward({
    this.id,
    required this.name,
    required this.icon,
    required this.cost,
    this.isOneTime = false,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'icon': icon,
        'cost': cost,
        'is_one_time': isOneTime ? 1 : 0,
        'created_at': createdAt,
      };

  Reward copyWith({String? name, String? icon, int? cost, bool? isOneTime}) =>
      Reward(
        id: id,
        name: name ?? this.name,
        icon: icon ?? this.icon,
        cost: cost ?? this.cost,
        isOneTime: isOneTime ?? this.isOneTime,
        createdAt: createdAt,
      );

  factory Reward.fromMap(Map<String, dynamic> m) => Reward(
        id: m['id'] as int,
        name: m['name'] as String,
        icon: m['icon'] as String,
        cost: m['cost'] as int,
        isOneTime: (m['is_one_time'] as int? ?? 0) == 1,
        createdAt: m['created_at'] as String,
      );
}

class RewardLog {
  final int? id;
  final int rewardId;
  final String rewardName;
  final String icon;
  final int pointsSpent;
  final String redeemedAt;

  const RewardLog({
    this.id,
    required this.rewardId,
    required this.rewardName,
    required this.icon,
    required this.pointsSpent,
    required this.redeemedAt,
  });

  factory RewardLog.fromMap(Map<String, dynamic> m) => RewardLog(
        id: m['id'] as int,
        rewardId: m['reward_id'] as int,
        rewardName: m['reward_name'] as String,
        icon: m['icon'] as String,
        pointsSpent: m['points_spent'] as int,
        redeemedAt: m['redeemed_at'] as String,
      );
}
