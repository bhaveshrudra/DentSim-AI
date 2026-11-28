class Session {
  final int score;
  final String title, date;
  final int precisionScore, pressureScore, depthScore, instrumentScore, speedScore;
  final int seconds, mistakes;
  final List<String> strengths, improvements;
  final String nextPractice;

  const Session({
    required this.score,
    required this.title,
    required this.date,
    required this.precisionScore,
    required this.pressureScore,
    required this.depthScore,
    required this.instrumentScore,
    required this.speedScore,
    required this.seconds,
    required this.mistakes,
    required this.strengths,
    required this.improvements,
    required this.nextPractice,
  });

  Map<String, dynamic> toJson() => {
        'score': score,
        'title': title,
        'date': date,
        'precisionScore': precisionScore,
        'pressureScore': pressureScore,
        'depthScore': depthScore,
        'instrumentScore': instrumentScore,
        'speedScore': speedScore,
        'seconds': seconds,
        'mistakes': mistakes,
        'strengths': strengths,
        'improvements': improvements,
        'nextPractice': nextPractice,
      };

  factory Session.fromJson(Map<String, dynamic> json) => Session(
        score: (json['score'] as num?)?.toInt() ?? 0,
        title: json['title'] as String? ?? 'Practice session',
        date: json['date'] as String? ?? '',
        precisionScore: (json['precisionScore'] as num?)?.toInt() ?? 0,
        pressureScore: (json['pressureScore'] as num?)?.toInt() ?? 0,
        depthScore: (json['depthScore'] as num?)?.toInt() ?? 0,
        instrumentScore: (json['instrumentScore'] as num?)?.toInt() ?? 0,
        speedScore: (json['speedScore'] as num?)?.toInt() ?? 0,
        seconds: (json['seconds'] as num?)?.toInt() ?? 0,
        mistakes: (json['mistakes'] as num?)?.toInt() ?? 0,
        strengths: List<String>.from(json['strengths'] as List? ?? const []),
        improvements: List<String>.from(json['improvements'] as List? ?? const []),
        nextPractice: json['nextPractice'] as String? ?? 'Repeat the scenario and compare your results.',
      );
}
