/// What Unity reports when the student presses End Practical -> Quit
/// (`UNITY_SUBMIT_RESULT` payload) — the website's `PracticalResult`.
class PracticalResult {
  const PracticalResult({
    required this.stars,
    required this.totalTasks,
    required this.score,
    required this.maxScore,
    required this.completed,
  });

  final int stars;
  final int totalTasks;
  final int score;
  final int maxScore;
  final bool completed;

  /// Throws a [FormatException] when the payload isn't a valid result.
  factory PracticalResult.fromJson(Map<String, dynamic> json) {
    int whole(String key) {
      final value = json[key];
      if (value is int) return value;
      if (value is num && value == value.roundToDouble()) {
        return value.toInt();
      }
      throw FormatException('Invalid "$key" in the practical result.');
    }

    return PracticalResult(
      stars: whole('stars'),
      totalTasks: whole('totalTasks'),
      score: whole('score'),
      maxScore: whole('maxScore'),
      completed: json['completed'] == true,
    );
  }
}

/// The student's saved BEST result for one practical, stored at
/// `students/{uid}/practicalResults/{practicalId}` — shared with the
/// website, so a score earned on either platform shows on both.
class SavedResult {
  const SavedResult({
    required this.practicalId,
    required this.bestScore,
    required this.bestStars,
    required this.totalTasks,
    required this.maxScore,
    required this.completed,
    this.lastSubmittedScore,
  });

  final String practicalId;
  final int bestScore;
  final int bestStars;
  final int totalTasks;
  final int maxScore;
  final bool completed;
  final int? lastSubmittedScore;

  /// Website: `Math.round(bestScore / maxScore * 100)`.
  int get scorePercent =>
      maxScore > 0 ? (bestScore / maxScore * 100).round() : 0;

  /// Website: `Math.round(bestStars / totalTasks * 100)`.
  int get taskPercent =>
      totalTasks > 0 ? (bestStars / totalTasks * 100).round() : 0;

  factory SavedResult.fromMap(String practicalId, Map<String, dynamic> data) {
    int whole(String key) {
      final value = data[key];
      return value is num ? value.round() : 0;
    }

    final last = data['lastSubmittedScore'];

    return SavedResult(
      practicalId: data['practicalId']?.toString() ?? practicalId,
      bestScore: whole('bestScore'),
      bestStars: whole('bestStars'),
      totalTasks: whole('totalTasks'),
      maxScore: whole('maxScore'),
      completed: data['completed'] == true,
      lastSubmittedScore: last is num ? last.round() : null,
    );
  }
}
