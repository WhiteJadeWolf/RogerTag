import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/media_file_service.dart';
import '../widgets/animations.dart';

class ImageViewerScreen extends StatefulWidget {
  final String imagePath;
  final String title;

  const ImageViewerScreen({
    super.key,
    required this.imagePath,
    required this.title,
  });

  @override
  State<ImageViewerScreen> createState() => _ImageViewerScreenState();
}

class _ImageViewerScreenState extends State<ImageViewerScreen>
    with SingleTickerProviderStateMixin {
  final TransformationController _transformController =
      TransformationController();
  late final AnimationController _animationController;
  Animation<Matrix4>? _zoomAnimation;
  TapDownDetails? _doubleTapDetails;
  bool _isLandscape = false;
  bool _showControls = true;

  @override
  void initState() {
    super.initState();
    _animationController =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 250),
        )..addListener(() {
          if (_zoomAnimation != null) {
            _transformController.value = _zoomAnimation!.value;
          }
        });
  }

  @override
  void dispose() {
    _animationController.dispose();
    _transformController.dispose();
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    super.dispose();
  }

  void _handleDoubleTap() {
    final current = _transformController.value;
    final Matrix4 target;

    if (current != Matrix4.identity()) {
      target = Matrix4.identity();
    } else {
      final position = _doubleTapDetails?.localPosition ?? Offset.zero;
      const double scale = 2.5;
      target = Matrix4.identity()
        ..translateByDouble(
          -position.dx * (scale - 1),
          -position.dy * (scale - 1),
          0.0,
          1.0,
        )
        ..scaleByDouble(scale, scale, 1.0, 1.0);
    }

    if (MediaQuery.disableAnimationsOf(context)) {
      _animationController.stop();
      _transformController.value = target;
      return;
    }

    _zoomAnimation = Matrix4Tween(begin: current, end: target).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOutCubic),
    );

    _animationController.forward(from: 0);
  }

  Future<void> _toggleOrientation() async {
    setState(() => _isLandscape = !_isLandscape);
    if (_isLandscape) {
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    } else {
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
      ]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final noAnim = MediaQuery.disableAnimationsOf(context);

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          GestureDetector(
            onTap: () => setState(() => _showControls = !_showControls),
            onDoubleTapDown: (details) => _doubleTapDetails = details,
            onDoubleTap: _handleDoubleTap,
            child: SizedBox.expand(
              child: InteractiveViewer(
                transformationController: _transformController,
                onInteractionStart: (_) => _animationController.stop(),
                minScale: 1.0,
                maxScale: 5.0,
                child: Center(
                  child: Image.file(
                    File(widget.imagePath),
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),
          ),
          if (_showControls)
            Positioned(
              top: MediaQuery.paddingOf(context).top + 8,
              right: 8,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RotateSpinButton(
                    icon: Icons.screen_rotation_alt_rounded,
                    color: Colors.white,
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.black45,
                    ),
                    tooltip: _isLandscape ? 'Portrait' : 'Landscape',
                    turns: _isLandscape ? -0.25 : 0.25,
                    noAnim: noAnim,
                    onPressed: _toggleOrientation,
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    color: Colors.white,
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.black45,
                    ),
                    tooltip: 'Open with',
                    icon: const Icon(Icons.open_in_new_rounded),
                    onPressed: () =>
                        openWithExternalApp(context, widget.imagePath),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    color: Colors.white,
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.black45,
                    ),
                    tooltip: 'Close',
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
