class Habit {
  final int? id;
  final String name;
  final String category;
  final String icon;
  final int colorValue;
  final int points;
  // Bitmask: bit 0 = Mo, bit 1 = Di, …, bit 6 = So. 127 = every day.
  final int weekdays;
  final bool isOneTime;
  final String? targetDate; // yyyy-MM-dd, only set when isOneTime = true
  final String createdAt;

  const Habit({
    this.id,
    required this.name,
    required this.category,
    required this.icon,
    required this.colorValue,
    required this.points,
    this.weekdays = 127,
    this.isOneTime = false,
    this.targetDate,
    required this.createdAt,
  });

  bool isScheduledOn(DateTime date) {
    if (isOneTime) {
      return targetDate == date.toIso8601String().substring(0, 10);
    }
    return weekdays & (1 << (date.weekday - 1)) != 0;
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'category': category,
        'icon': icon,
        'color_value': colorValue,
        'points': points,
        'weekdays': weekdays,
        'is_one_time': isOneTime ? 1 : 0,
        'target_date': targetDate,
        'created_at': createdAt,
      };

  Habit copyWith({
    String? name,
    String? category,
    String? icon,
    int? colorValue,
    int? points,
    int? weekdays,
    bool? isOneTime,
    String? targetDate,
  }) =>
      Habit(
        id: id,
        name: name ?? this.name,
        category: category ?? this.category,
        icon: icon ?? this.icon,
        colorValue: colorValue ?? this.colorValue,
        points: points ?? this.points,
        weekdays: weekdays ?? this.weekdays,
        isOneTime: isOneTime ?? this.isOneTime,
        targetDate: targetDate ?? this.targetDate,
        createdAt: createdAt,
      );

  factory Habit.fromMap(Map<String, dynamic> m) => Habit(
        id: m['id'] as int,
        name: m['name'] as String,
        category: m['category'] as String,
        icon: m['icon'] as String,
        colorValue: m['color_value'] as int,
        points: m['points'] as int,
        weekdays: (m['weekdays'] as int?) ?? 127,
        isOneTime: (m['is_one_time'] as int? ?? 0) == 1,
        targetDate: m['target_date'] as String?,
        createdAt: m['created_at'] as String,
      );
}
