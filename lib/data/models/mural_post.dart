const kMuralReactionEmojis = ['🙏', '❤️', '✨'];

/// A prayer petition on the Mural de Oración, persisted under
/// `vdd:mural_posts` in SharedPreferences.
class MuralPost {
  final String id;
  final DateTime date;
  final bool anonymous;
  final String? authorName;
  final String category;
  final String? mood;
  final String content;
  final Map<String, int> reactions;
  final int prayCount;

  /// True for the bundled demo petitions that make the Mural feel like an
  /// active community from first launch, before any real backend connects
  /// users to each other. Never shown to the user — purely an internal
  /// marker so this content can be found/removed later once real
  /// cross-user petitions exist.
  final bool isSeedContent;

  const MuralPost({
    required this.id,
    required this.date,
    required this.anonymous,
    required this.category,
    required this.content,
    this.authorName,
    this.mood,
    this.reactions = const {'🙏': 0, '❤️': 0, '✨': 0},
    this.prayCount = 0,
    this.isSeedContent = false,
  });

  String get displayName => anonymous ? 'Anónimo' : (authorName?.trim().isNotEmpty == true ? authorName! : 'Anónimo');

  MuralPost copyWith({Map<String, int>? reactions, int? prayCount}) {
    return MuralPost(
      id: id,
      date: date,
      anonymous: anonymous,
      authorName: authorName,
      category: category,
      mood: mood,
      content: content,
      reactions: reactions ?? this.reactions,
      prayCount: prayCount ?? this.prayCount,
      isSeedContent: isSeedContent,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date.toIso8601String(),
        'anonymous': anonymous,
        'authorName': authorName,
        'category': category,
        'mood': mood,
        'content': content,
        'reactions': reactions,
        'prayCount': prayCount,
        'isSeedContent': isSeedContent,
      };

  factory MuralPost.fromJson(Map<String, dynamic> json) {
    return MuralPost(
      id: json['id'] as String,
      date: DateTime.parse(json['date'] as String),
      anonymous: json['anonymous'] as bool,
      authorName: json['authorName'] as String?,
      category: json['category'] as String,
      mood: json['mood'] as String?,
      content: json['content'] as String,
      reactions: Map<String, int>.from(json['reactions'] as Map),
      prayCount: json['prayCount'] as int? ?? 0,
      isSeedContent: json['isSeedContent'] as bool? ?? false,
    );
  }
}
