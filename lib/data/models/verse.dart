class Verse {
  final String reference;
  final String text;
  final String book;
  final int chapter;
  final int verse;
  final List<String> temas;

  const Verse({
    required this.reference,
    required this.text,
    required this.book,
    required this.chapter,
    required this.verse,
    this.temas = const [],
  });

  Map<String, dynamic> toJson() => {
        'reference': reference,
        'text': text,
        'book': book,
        'chapter': chapter,
        'verse': verse,
        'temas': temas,
      };

  factory Verse.fromJson(Map<String, dynamic> json) {
    return Verse(
      reference: json['reference'] as String,
      text: json['text'] as String,
      book: json['book'] as String,
      chapter: json['chapter'] as int,
      verse: json['verse'] as int,
      temas: (json['temas'] as List<dynamic>? ?? [])
          .map((e) => e as String)
          .toList(),
    );
  }
}
