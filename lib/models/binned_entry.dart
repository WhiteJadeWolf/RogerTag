import 'media_item.dart';
import 'roger_tag.dart';

class BinnedEntry {
  final String id;
  final String kind; // 'tag' or 'item'
  final DateTime deletedAt;
  final RogerTag? tag;
  final String? parentTagCode;
  final String? parentTagTitle;
  final MediaItem? item;

  BinnedEntry({
    required this.id,
    required this.kind,
    required this.deletedAt,
    this.tag,
    this.parentTagCode,
    this.parentTagTitle,
    this.item,
  });

  int get daysRemaining {
    final elapsed = DateTime.now().difference(deletedAt).inDays;
    return (30 - elapsed).clamp(0, 30);
  }

  bool get isExpired => DateTime.now().difference(deletedAt).inDays >= 30;

  Map<String, dynamic> toJson() => {
    'id': id,
    'kind': kind,
    'deletedAt': deletedAt.toIso8601String(),
    if (tag != null) ...{'tagCode': tag!.code, 'tag': tag!.toJson()},
    if (parentTagCode != null) 'parentTagCode': parentTagCode,
    if (parentTagTitle != null) 'parentTagTitle': parentTagTitle,
    if (item != null) 'item': item!.toJson(),
  };

  factory BinnedEntry.fromJson(Map<String, dynamic> json) => BinnedEntry(
    id: json['id'] as String,
    kind: json['kind'] as String,
    deletedAt: DateTime.parse(json['deletedAt'] as String),
    tag: json['tag'] != null
        ? RogerTag.fromJson(
            json['tagCode'] as String,
            json['tag'] as Map<String, dynamic>,
          )
        : null,
    parentTagCode: json['parentTagCode'] as String?,
    parentTagTitle: json['parentTagTitle'] as String?,
    item: json['item'] != null
        ? MediaItem.fromJson(json['item'] as Map<String, dynamic>)
        : null,
  );
}
