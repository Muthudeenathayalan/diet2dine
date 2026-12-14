class StreakStatsModel {
  final String userId;
  final int currentStreak;
  final int longestStreak;
  final String? lastCheckInDate; // YYYY-MM-DD
  final List<String> recentActiveDates; // Last 30 active days

  const StreakStatsModel({
    required this.userId,
    this.currentStreak = 0,
    this.longestStreak = 0,
    this.lastCheckInDate,
    this.recentActiveDates = const [],
  });

  factory StreakStatsModel.fromMap(Map<String, dynamic> map, String docId) {
    return StreakStatsModel(
      userId: docId,
      currentStreak: (map['currentStreak'] as num?)?.toInt() ?? 0,
      longestStreak: (map['longestStreak'] as num?)?.toInt() ?? 0,
      lastCheckInDate: map['lastCheckInDate'] as String?,
      recentActiveDates:
          (map['recentActiveDates'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'currentStreak': currentStreak,
      'longestStreak': longestStreak,
      if (lastCheckInDate != null) 'lastCheckInDate': lastCheckInDate,
      'recentActiveDates': recentActiveDates,
    };
  }
}
