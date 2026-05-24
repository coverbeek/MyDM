import 'adventure_log_entry.dart';
import 'character.dart';
import 'chat_message.dart';

class GameSave {
  final String id;
  String name;
  final DateTime createdAt;
  DateTime lastPlayedAt;
  Character character;
  String campaignNotes;
  bool announceDCs;
  List<AdventureLogEntry> adventureLog;
  List<ChatMessage> chatHistory;

  GameSave({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.lastPlayedAt,
    Character? character,
    this.campaignNotes = '',
    this.announceDCs = true,
    List<AdventureLogEntry>? adventureLog,
    List<ChatMessage>? chatHistory,
  })  : character = character ?? Character(),
        adventureLog = adventureLog ?? [],
        chatHistory = chatHistory ?? [];

  factory GameSave.create({String name = 'New Adventure', Character? character}) {
    final now = DateTime.now();
    return GameSave(
      id: now.millisecondsSinceEpoch.toString(),
      name: name,
      createdAt: now,
      lastPlayedAt: now,
      character: character,
    );
  }

  // ── Preview helpers ─────────────────────────────────────────────────────────

  String get characterPreview {
    final c = character;
    if (c.name.isEmpty && c.characterClass.isEmpty) return 'No character yet';
    final buf = StringBuffer();
    if (c.name.isNotEmpty) buf.write(c.name);
    final raceClass =
        [c.race, c.characterClass].where((s) => s.isNotEmpty).join(' ');
    if (raceClass.isNotEmpty) {
      if (buf.isNotEmpty) buf.write(' · ');
      buf.write(raceClass);
    }
    if (c.level > 0) buf.write(' Lv.${c.level}');
    return buf.toString();
  }

  String get lastPlayedDisplay {
    final diff = DateTime.now().difference(lastPlayedAt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (diff.inDays < 1) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${lastPlayedAt.day}/${lastPlayedAt.month}/${lastPlayedAt.year}';
  }

  // ── JSON ────────────────────────────────────────────────────────────────────

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'createdAt': createdAt.toIso8601String(),
        'lastPlayedAt': lastPlayedAt.toIso8601String(),
        'character': character.toJson(),
        'campaignNotes': campaignNotes,
        'announceDCs': announceDCs,
        'adventureLog': adventureLog.map((e) => e.toJson()).toList(),
        'chatHistory': chatHistory.map((e) => e.toJson()).toList(),
      };

  factory GameSave.fromJson(Map<String, dynamic> j) => GameSave(
        id: j['id'] as String,
        name: j['name'] as String,
        createdAt: DateTime.parse(j['createdAt'] as String),
        lastPlayedAt: DateTime.parse(j['lastPlayedAt'] as String),
        character:
            Character.fromJson(j['character'] as Map<String, dynamic>),
        campaignNotes: j['campaignNotes'] as String? ?? '',
        announceDCs: j['announceDCs'] as bool? ?? true,
        adventureLog: (j['adventureLog'] as List?)
                ?.map((e) =>
                    AdventureLogEntry.fromJson(e as Map<String, dynamic>))
                .toList() ??
            [],
        chatHistory: (j['chatHistory'] as List?)
                ?.map((e) =>
                    ChatMessage.fromJson(e as Map<String, dynamic>))
                .toList() ??
            [],
      );
}
