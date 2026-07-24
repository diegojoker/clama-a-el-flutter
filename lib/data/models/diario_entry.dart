/// A saved "Hablar" conversation entry, ported from `DiarioEntry` in the
/// reference app's `src/lib/storage.ts`.
class DiarioEntry {
  final String id;
  final DateTime date;
  final String mood;
  final String moodEmoji;
  final String content;
  final String? responseText;

  /// Groups entries sent within the same [HablarPage] session — see
  /// `groupDiarioEntries`. `null` for entries saved before this field
  /// existed; those still group by time-proximity as before.
  final String? conversationId;

  const DiarioEntry({
    required this.id,
    required this.date,
    required this.mood,
    required this.moodEmoji,
    required this.content,
    this.responseText,
    this.conversationId,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date.toIso8601String(),
        'humor': mood,
        'humorEmoji': moodEmoji,
        'content': content,
        'responseText': responseText,
        'conversationId': conversationId,
      };

  factory DiarioEntry.fromJson(Map<String, dynamic> json) {
    return DiarioEntry(
      id: json['id'] as String,
      date: DateTime.parse(json['date'] as String),
      mood: json['humor'] as String,
      moodEmoji: json['humorEmoji'] as String,
      content: json['content'] as String,
      responseText: json['responseText'] as String?,
      conversationId: json['conversationId'] as String?,
    );
  }
}
