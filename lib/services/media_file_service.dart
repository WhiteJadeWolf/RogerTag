import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:open_filex/open_filex.dart';
import 'package:fc_native_video_thumbnail/fc_native_video_thumbnail.dart';
import 'package:path/path.dart' as p;

Future<void> openExternalUrl(BuildContext context, String rawUrl) async {
  final formatted =
      rawUrl.startsWith('http://') || rawUrl.startsWith('https://')
      ? rawUrl
      : 'https://$rawUrl';
  final uri = Uri.tryParse(formatted);
  if (uri == null) return;

  final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
  if (!opened && context.mounted) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('Could not open $formatted')));
  }
}

Future<void> openWithExternalApp(BuildContext context, String path) async {
  final result = await OpenFilex.open(path);
  if (result.type != ResultType.done && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Could not open file: ${result.message}')),
    );
  }
}

Future<String?> getVideoThumbnailPath(String videoPath) async {
  final videoFile = File(videoPath);
  if (!videoFile.existsSync()) return null;

  final dir = await getApplicationSupportDirectory();
  final thumbDir = Directory(p.join(dir.path, 'video_thumbs'));
  if (!thumbDir.existsSync()) {
    thumbDir.createSync(recursive: true);
  }

  // Deterministic filename so we only generate each thumbnail once
  final fileName = '${videoPath.hashCode.abs()}.jpg';
  final thumbPath = p.join(thumbDir.path, fileName);
  if (File(thumbPath).existsSync()) return thumbPath;

  final plugin = FcNativeVideoThumbnail();
  final ok = await plugin.saveThumbnailToFile(
    srcFile: videoPath,
    destFile: thumbPath,
    width: 150,
    height: 150,
    format: 'jpeg',
    quality: 75,
  );

  return ok ? thumbPath : null;
}

Future<List<String>> pickAndSaveLocalImages(
  ImageSource source, {
  bool allowMultiple = true,
}) async {
  final picker = ImagePicker();
  final List<XFile> pickedList;

  if (source == ImageSource.camera || !allowMultiple) {
    final single = await picker.pickImage(source: source, imageQuality: 85);
    if (single == null) return [];
    pickedList = [single];
  } else {
    pickedList = await picker.pickMultiImage(imageQuality: 85);
    if (pickedList.isEmpty) return [];
  }

  final docsDir = await getApplicationDocumentsDirectory();
  final imagesDir = Directory('${docsDir.path}/rogertag_images');
  if (!await imagesDir.exists()) {
    await imagesDir.create(recursive: true);
  }

  final savedPaths = <String>[];
  for (var i = 0; i < pickedList.length; i++) {
    final picked = pickedList[i];
    final fileName =
        'img_${DateTime.now().microsecondsSinceEpoch}_${i}_${picked.name}';
    final savedFile = await File(
      picked.path,
    ).copy('${imagesDir.path}/$fileName');
    savedPaths.add(savedFile.path);
  }
  return savedPaths;
}

Future<List<String>> pickAndSaveLocalVideos(
  ImageSource source, {
  bool allowMultiple = true,
}) async {
  final docsDir = await getApplicationDocumentsDirectory();
  final videosDir = Directory('${docsDir.path}/rogertag_videos');
  if (!await videosDir.exists()) {
    await videosDir.create(recursive: true);
  }

  final savedPaths = <String>[];
  if (source == ImageSource.camera || !allowMultiple) {
    final picker = ImagePicker();
    final picked = await picker.pickVideo(source: source);
    if (picked == null) return [];

    final fileName =
        'vid_${DateTime.now().microsecondsSinceEpoch}_0_${picked.name}';
    final savedFile = await File(
      picked.path,
    ).copy('${videosDir.path}/$fileName');
    savedPaths.add(savedFile.path);
  } else {
    final files = await FilePicker.pickFiles(type: FileType.video);
    if (files.isEmpty) return [];

    for (var i = 0; i < files.length; i++) {
      final file = files[i];
      if (file.path == null) continue;

      final fileName =
          'vid_${DateTime.now().microsecondsSinceEpoch}_${i}_${file.name}';
      final savedFile = await File(
        file.path!,
      ).copy('${videosDir.path}/$fileName');
      savedPaths.add(savedFile.path);
    }
  }
  return savedPaths;
}

Future<List<({String path, String name})>> pickAndSaveLocalDocuments({
  bool allowMultiple = true,
}) async {
  final List<PlatformFile> files;
  if (!allowMultiple) {
    final single = await FilePicker.pickFile(type: FileType.any);
    if (single == null) return [];
    files = [single];
  } else {
    files = await FilePicker.pickFiles(type: FileType.any);
    if (files.isEmpty) return [];
  }

  final appDir = await getApplicationDocumentsDirectory();
  final docsDir = Directory(
    '${appDir.path}${Platform.pathSeparator}rogertag_docs',
  );
  if (!await docsDir.exists()) {
    await docsDir.create(recursive: true);
  }

  final savedDocs = <({String path, String name})>[];
  for (var i = 0; i < files.length; i++) {
    final picked = files[i];
    final sourcePath = picked.path;
    if (sourcePath == null) continue;

    final fileName =
        '${DateTime.now().microsecondsSinceEpoch}_${i}_${picked.name}';
    final destPath = '${docsDir.path}${Platform.pathSeparator}$fileName';
    await File(sourcePath).copy(destPath);
    savedDocs.add((path: destPath, name: picked.name));
  }
  return savedDocs;
}

Future<void> deleteLocalFileIfExists(String path) async {
  try {
    final file = File(path);
    if (await file.exists()) {
      await file.delete();
    }
  } catch (_) {}
}
