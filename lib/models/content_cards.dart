

String? _nullIfEmpty(dynamic value) {
  if (value == null) return null;
  final str = value.toString();
  return str.isEmpty ? null : str;
}

class Content {
  final String id;
  final String? title;
  final String? subtitle1;
  final String? subtitle2;
  final String? subtitle3;
  final String? subtitle4;
  final String text;
  final String? reference;
  final String? formattingId;

  Content({
    required this.id,
    this.title,
    this.subtitle1,
    this.subtitle2,
    this.subtitle3,
    this.subtitle4,
    required this.text,
    this.reference,
    this.formattingId,
  });

  factory Content.fromJson(Map<String, dynamic> json) {
    return Content(
      id: (json['id'] ?? '').toString(),
      title: _nullIfEmpty(json['title']),
      subtitle1: _nullIfEmpty(json['subtitle1']),
      subtitle2: _nullIfEmpty(json['subtitle2']),
      subtitle3: _nullIfEmpty(json['subtitle3']),
      subtitle4: _nullIfEmpty(json['subtitle4']),
      text: (json['text'] ?? '').toString(),
      reference: _nullIfEmpty(json['reference']),

      formattingId: _nullIfEmpty(json['formattingId']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'subtitle1': subtitle1,
      'subtitle2': subtitle2,
      'subtitle3': subtitle3,
      'subtitle4': subtitle4,
      'text': text,
      'reference': reference,
      'formattingId': formattingId,
    };
  }

  @override
  String toString() {
    return toJson().toString();
  }
}

class CardInfo {
  final String id;
  final String title1;
  final String title2;
  final String? img;
  final String? audio;
  final List<Content> cardContent;

  CardInfo({
    required this.id,
    required this.title1,
    required this.title2,
    this.img,
    this.audio,
    required this.cardContent,
  });

  factory CardInfo.fromJson(Map<String, dynamic> json) {
    return CardInfo(
      id: (json['id'] ?? '').toString(),
      title1: (json['title1'] ?? json['title'] ?? '').toString(),
      title2: (json['title2'] ?? '').toString(),
      img: _nullIfEmpty(json['img']),
      audio: _nullIfEmpty(json['audio']),
      cardContent:
          (json['cards'] as List<dynamic>?)
              ?.map(
                (e) => e is Content
                    ? e
                    : Content.fromJson(e as Map<String, dynamic>),
              )
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title1': title1,
      'title2': title2,
      'img': img,
      'audio': audio,
      'cards': cardContent.map((e) => e.toJson()).toList(),
    };
  }

  @override
  String toString() {
    return toJson().toString();
  }
}
