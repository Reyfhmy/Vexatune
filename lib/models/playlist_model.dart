class Playlist {
  final String id;
  final String name;
  final List<String> trackPaths;
  final DateTime createdAt;

  const Playlist({
    required this.id,
    required this.name,
    required this.trackPaths,
    required this.createdAt,
  });

  Playlist copyWith({
    String? name,
    List<String>? trackPaths,
  }) {
    return Playlist(
      id: id,
      name: name ?? this.name,
      trackPaths: trackPaths ?? List<String>.from(this.trackPaths),
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'trackPaths': trackPaths,
        'createdAt': createdAt.toIso8601String(),
      };

  factory Playlist.fromJson(Map<String, dynamic> json) => Playlist(
        id: json['id'] as String,
        name: json['name'] as String,
        trackPaths: (json['trackPaths'] as List<dynamic>? ?? const [])
            .map((e) => e.toString())
            .toList(),
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
            DateTime.now(),
      );
}

/// Musicolet-style independent queue slot.
class QueueSession {
  final String id;
  final String name;
  final List<String> trackPaths;
  final int currentIndex;
  final int lastPositionMs;

  const QueueSession({
    required this.id,
    required this.name,
    required this.trackPaths,
    this.currentIndex = 0,
    this.lastPositionMs = 0,
  });

  QueueSession copyWith({
    String? name,
    List<String>? trackPaths,
    int? currentIndex,
    int? lastPositionMs,
  }) {
    return QueueSession(
      id: id,
      name: name ?? this.name,
      trackPaths: trackPaths ?? List<String>.from(this.trackPaths),
      currentIndex: currentIndex ?? this.currentIndex,
      lastPositionMs: lastPositionMs ?? this.lastPositionMs,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'trackPaths': trackPaths,
        'currentIndex': currentIndex,
        'lastPositionMs': lastPositionMs,
      };

  factory QueueSession.fromJson(Map<String, dynamic> json) => QueueSession(
        id: json['id'] as String,
        name: json['name'] as String,
        trackPaths: (json['trackPaths'] as List<dynamic>? ?? const [])
            .map((e) => e.toString())
            .toList(),
        currentIndex: (json['currentIndex'] as num?)?.toInt() ?? 0,
        lastPositionMs: (json['lastPositionMs'] as num?)?.toInt() ?? 0,
      );
}
