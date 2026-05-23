class AdventureLogEntry {
  final DateTime timestamp;
  final String text;
  final bool isPlayerNote;

  const AdventureLogEntry({
    required this.timestamp,
    required this.text,
    this.isPlayerNote = false,
  });

  Map<String, dynamic> toJson() => {
        'timestamp': timestamp.toIso8601String(),
        'text': text,
        'isPlayerNote': isPlayerNote,
      };

  factory AdventureLogEntry.fromJson(Map<String, dynamic> j) =>
      AdventureLogEntry(
        timestamp: DateTime.parse(j['timestamp'] as String),
        text: j['text'] as String,
        isPlayerNote: j['isPlayerNote'] as bool? ?? false,
      );
}
