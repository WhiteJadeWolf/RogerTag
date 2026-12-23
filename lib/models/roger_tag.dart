import 'media_item.dart';

class RogerTag {
  final String code;
  String title;
  final List<MediaItem> items;

  RogerTag({required this.code, required this.title, required this.items});

  Map<String, dynamic> toJson() => {
    'title': title,
    'items': items.map((item) => item.toJson()).toList(),
  };

  factory RogerTag.fromJson(String code, Map<String, dynamic> json) {
    // Auto-migrate legacy single-URL format {'title': ..., 'url': ...}
    if (json.containsKey('url') && !json.containsKey('items')) {
      return RogerTag(
        code: code,
        title: json['title'] as String? ?? 'Untitled Tag',
        items: [
          MediaItem(
            type: 'link',
            label: 'Saved Link',
            value: json['url'] as String? ?? '',
          ),
        ],
      );
    }

    final rawItems = (json['items'] as List<dynamic>? ?? []);
    return RogerTag(
      code: code,
      title: json['title'] as String? ?? 'Untitled Tag',
      items: rawItems
          .map((e) => MediaItem.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
    );
  }
}
