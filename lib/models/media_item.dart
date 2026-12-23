import 'package:flutter/material.dart';

class MediaItem {
  final String type; // 'link', 'video', 'document', 'note'
  final String label;
  final String value;

  const MediaItem({
    required this.type,
    required this.label,
    required this.value,
  });

  Map<String, dynamic> toJson() => {
    'type': type,
    'label': label,
    'value': value,
  };

  factory MediaItem.fromJson(Map<String, dynamic> json) => MediaItem(
    type: json['type'] as String? ?? 'link',
    label: json['label'] as String? ?? '',
    value: json['value'] as String? ?? '',
  );
}

IconData iconForMediaType(String type) {
  switch (type) {
    case 'video':
      return Icons.play_circle_outline;
    case 'document':
      return Icons.description_outlined;
    case 'note':
      return Icons.sticky_note_2_outlined;
    case 'image':
      return Icons.image_outlined;
    default:
      return Icons.link;
  }
}

String labelForMediaType(String type) {
  switch (type) {
    case 'video':
      return 'Video';
    case 'document':
      return 'Document';
    case 'note':
      return 'Note';
    case 'image':
      return 'Image';
    default:
      return 'Link';
  }
}

bool isLocalMediaItem(MediaItem item) {
  if (item.type == 'image') return true;
  if (item.type == 'video' || item.type == 'document') {
    return !item.value.startsWith('http://') &&
        !item.value.startsWith('https://');
  }
  return false;
}
