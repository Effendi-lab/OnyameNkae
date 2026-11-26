class Prayer {
  final int? id;
  final String title;
  final String category;
  final String content;
  final String? introduction;
  final String? instruction;
  final String? prayerName;
  final String? author;
  final String? audiopath;
  final String? language;
  final String? number;
  final bool dropcap;

  Prayer({
    this.id,
    required this.title,
    required this.category,
    required this.content,
    this.introduction,
    this.instruction,
    this.prayerName,
    this.author,
    this.audiopath,
    this.language,
    this.number,
    this.dropcap = true,
  });

  /// Create a Prayer from a SQLite row map.
  factory Prayer.fromMap(Map<String, dynamic> map) {
    return Prayer(
      id: map['id'] as int?,
      title: map['title'] as String,
      category: map['category'] as String,
      content: map['content'] as String,
      introduction: map['introduction'] as String?,
      instruction: map['instruction'] as String?,
      prayerName: map['prayer_name'] as String?,
      author: map['author'] as String?,
      audiopath: map['audiopath'] as String?,
      language: map['language'] as String?,
      number: map['number'] as String?,
      dropcap: map['dropcap'] == null || map['dropcap'] == 1,
    );
  }

  /// Convert a Prayer to a SQLite row map.
  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'title': title,
      'category': category,
      'content': content,
      'introduction': introduction,
      'instruction': instruction,
      'prayer_name': prayerName,
      'author': author,
      'audiopath': audiopath,
      'language': language,
      'number': number,
      'dropcap': dropcap ? 1 : 0,
    };
  }

  /// Create a Prayer from JSON.
  factory Prayer.fromJson(Map<String, dynamic> json) => Prayer.fromMap(json);

  /// Convert a Prayer to JSON.
  Map<String, dynamic> toJson() => toMap();

  Prayer copyWith({
    int? id,
    String? title,
    String? category,
    String? content,
    String? introduction,
    String? instruction,
    String? prayerName,
    String? author,
    String? audiopath,
    String? language,
    String? number,
    bool? dropcap,
  }) {
    return Prayer(
      id: id ?? this.id,
      title: title ?? this.title,
      category: category ?? this.category,
      content: content ?? this.content,
      introduction: introduction ?? this.introduction,
      instruction: instruction ?? this.instruction,
      prayerName: prayerName ?? this.prayerName,
      author: author ?? this.author,
      audiopath: audiopath ?? this.audiopath,
      language: language ?? this.language,
      number: number ?? this.number,
      dropcap: dropcap ?? this.dropcap,
    );
  }

  /// The number of whitespace-separated words in the content.
  int get wordCount => content.split(RegExp(r'\s+')).length;

  @override
  String toString() =>
      'Prayer(id: $id, title: $title, category: $category, language: $language)';
}
