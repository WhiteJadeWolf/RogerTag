import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';

import '../services/media_file_service.dart';

class LocalVideoPlayerDialog extends StatefulWidget {
  final String label;
  final String videoPath;

  const LocalVideoPlayerDialog({
    super.key,
    required this.label,
    required this.videoPath,
  });

  @override
  State<LocalVideoPlayerDialog> createState() => _LocalVideoPlayerDialogState();
}

class _LocalVideoPlayerDialogState extends State<LocalVideoPlayerDialog> {
  late VideoPlayerController _controller;
  bool _initialized = false;
  double _volume = 1.0;
  double _playbackSpeed = 1.0;
  bool _showVolumeSlider = false;
  bool _isFullscreen = false;
  bool _isLooping = false;

  final LayerLink _volumeButtonLink = LayerLink();

  static const _speeds = [0.25, 0.5, 0.75, 1.0, 1.25, 1.5, 2.0];

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.file(File(widget.videoPath))
      ..initialize().then((_) {
        if (mounted) {
          setState(() => _initialized = true);
          _controller.play();
        }
      });
  }

  @override
  void dispose() {
    if (_isFullscreen) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
      SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
      ]);
    }
    _controller.dispose();
    super.dispose();
  }

  String _formatDuration(Duration d) {
    final minutes = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return d.inHours > 0
        ? '${d.inHours}:$minutes:$seconds'
        : '$minutes:$seconds';
  }

  void _toggleLoop() {
    final next = !_isLooping;
    _controller.setLooping(next);
    setState(() => _isLooping = next);
  }

  void _seekRelative(int seconds) {
    final target = _controller.value.position + Duration(seconds: seconds);
    final duration = _controller.value.duration;
    if (target < Duration.zero) {
      _controller.seekTo(Duration.zero);
    } else if (target > duration) {
      _controller.seekTo(duration);
    } else {
      _controller.seekTo(target);
    }
  }

  void _setSpeed(double speed) {
    _controller.setPlaybackSpeed(speed);
    setState(() => _playbackSpeed = speed);
  }

  void _setVolume(double volume) {
    _controller.setVolume(volume);
    setState(() => _volume = volume);
  }

  IconData _volumeIcon() {
    if (_volume <= 0.01) return Icons.volume_off_rounded;
    if (_volume < 0.5) return Icons.volume_down_rounded;
    return Icons.volume_up_rounded;
  }

  Widget _buildVolumePopup(BuildContext context, {required bool isFullscreen}) {
    final colorScheme = Theme.of(context).colorScheme;
    return Material(
      elevation: 6,
      borderRadius: BorderRadius.circular(20),
      color: isFullscreen ? Colors.black87 : colorScheme.surfaceContainerHigh,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${(_volume * 100).round()}%',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: isFullscreen ? Colors.white : colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 4),
            SizedBox(
              height: 120,
              width: 36,
              child: RotatedBox(
                quarterTurns: 3,
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    activeTrackColor: colorScheme.primary,
                    inactiveTrackColor: isFullscreen
                        ? Colors.white30
                        : colorScheme.onSurface.withValues(alpha: 0.2),
                    thumbColor: colorScheme.primary,
                    overlayColor: colorScheme.primary.withValues(alpha: 0.2),
                    trackHeight: 4,
                    thumbShape: const RoundSliderThumbShape(
                      enabledThumbRadius: 6,
                    ),
                    overlayShape: const RoundSliderOverlayShape(
                      overlayRadius: 12,
                    ),
                  ),
                  child: Slider(
                    min: 0.0,
                    max: 1.0,
                    value: _volume,
                    onChanged: _setVolume,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _setFullscreen(bool enable) async {
    setState(() => _isFullscreen = enable);
    if (enable) {
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    } else {
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
      ]);
    }
  }

  Widget _buildControls(
    BuildContext context,
    VideoPlayerValue value, {
    required bool isFullscreen,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final durationMs = value.duration.inMilliseconds.toDouble();
    final positionMs = value.position.inMilliseconds.toDouble().clamp(
      0.0,
      durationMs > 0 ? durationMs : 1.0,
    );
    final foregroundColor = isFullscreen ? Colors.white : null;

    return Padding(
      padding: EdgeInsets.fromLTRB(12, 4, 12, isFullscreen ? 12 : 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: colorScheme.primary,
              inactiveTrackColor: isFullscreen
                  ? Colors.white30
                  : colorScheme.onSurface.withValues(alpha: 0.2),
              thumbColor: colorScheme.primary,
              overlayColor: colorScheme.primary.withValues(alpha: 0.2),
              trackHeight: 4,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
            ),
            child: Slider(
              min: 0.0,
              max: durationMs > 0 ? durationMs : 1.0,
              value: positionMs,
              onChanged: durationMs > 0
                  ? (ms) =>
                        _controller.seekTo(Duration(milliseconds: ms.round()))
                  : null,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _formatDuration(value.position),
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: foregroundColor),
                ),
                Text(
                  _formatDuration(value.duration),
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: foregroundColor),
                ),
              ],
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              IconButton(
                tooltip: _isLooping ? 'Disable loop' : 'Loop video',
                color: _isLooping ? colorScheme.primary : foregroundColor,
                icon: Icon(
                  _isLooping ? Icons.repeat_on_rounded : Icons.repeat_rounded,
                ),
                onPressed: _toggleLoop,
              ),
              PopupMenuButton<double>(
                tooltip: 'Playback speed',
                initialValue: _playbackSpeed,
                onSelected: _setSpeed,
                itemBuilder: (context) => _speeds
                    .map(
                      (speed) => PopupMenuItem<double>(
                        value: speed,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('${speed}x'),
                            if (speed == _playbackSpeed)
                              Icon(
                                Icons.check_rounded,
                                size: 20,
                                color: colorScheme.primary,
                              ),
                          ],
                        ),
                      ),
                    )
                    .toList(),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 8,
                  ),
                  child: Text(
                    '${_playbackSpeed}x',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: _isFullscreen
                          ? Colors.white
                          : colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
              IconButton(
                color: foregroundColor,
                icon: const Icon(Icons.replay_10_rounded),
                onPressed: () => _seekRelative(-10),
              ),
              IconButton(
                color: foregroundColor,
                iconSize: 38,
                icon: Icon(
                  value.isPlaying
                      ? Icons.pause_circle_filled_rounded
                      : Icons.play_circle_filled_rounded,
                ),
                onPressed: () {
                  value.isPlaying ? _controller.pause() : _controller.play();
                },
              ),
              IconButton(
                color: foregroundColor,
                icon: const Icon(Icons.forward_10_rounded),
                onPressed: () => _seekRelative(10),
              ),
              CompositedTransformTarget(
                link: _volumeButtonLink,
                child: IconButton(
                  color: _showVolumeSlider
                      ? colorScheme.primary
                      : foregroundColor,
                  icon: Icon(_volumeIcon()),
                  onPressed: () {
                    setState(() => _showVolumeSlider = !_showVolumeSlider);
                  },
                ),
              ),
              IconButton(
                tooltip: _isFullscreen ? 'Exit fullscreen' : 'Fullscreen',
                color: foregroundColor,
                icon: Icon(
                  _isFullscreen
                      ? Icons.fullscreen_exit_rounded
                      : Icons.fullscreen_rounded,
                ),
                onPressed: () => _setFullscreen(!_isFullscreen),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isFullscreen) {
      return Dialog(
        insetPadding: EdgeInsets.zero,
        backgroundColor: Colors.black,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
        child: SizedBox.expand(
          child: !_initialized
              ? const Center(child: CircularProgressIndicator())
              : Stack(
                  fit: StackFit.expand,
                  children: [
                    Center(
                      child: AspectRatio(
                        aspectRatio: _controller.value.aspectRatio,
                        child: VideoPlayer(_controller),
                      ),
                    ),
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            color: Colors.white,
                            style: IconButton.styleFrom(
                              backgroundColor: Colors.black45,
                            ),
                            tooltip: 'Open with',
                            icon: const Icon(Icons.open_in_new_rounded),
                            onPressed: () =>
                                openWithExternalApp(context, widget.videoPath),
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
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                            colors: [Colors.black87, Colors.transparent],
                          ),
                        ),
                        child: ValueListenableBuilder<VideoPlayerValue>(
                          valueListenable: _controller,
                          builder: (context, value, _) {
                            return _buildControls(
                              context,
                              value,
                              isFullscreen: true,
                            );
                          },
                        ),
                      ),
                    ),
                    if (_showVolumeSlider)
                      Positioned(
                        left: 0,
                        top: 0,
                        child: CompositedTransformFollower(
                          link: _volumeButtonLink,
                          showWhenUnlinked: false,
                          targetAnchor: Alignment.topCenter,
                          followerAnchor: Alignment.bottomCenter,
                          offset: const Offset(0, -8),
                          child: _buildVolumePopup(context, isFullscreen: true),
                        ),
                      ),
                  ],
                ),
        ),
      );
    }

    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      child: Stack(
        children: [
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppBar(
                primary: false,
                title: Text(widget.label),
                automaticallyImplyLeading: false,
                actions: [
                  IconButton(
                    icon: const Icon(Icons.open_in_new_rounded),
                    tooltip: 'Open with',
                    onPressed: () =>
                        openWithExternalApp(context, widget.videoPath),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              if (!_initialized)
                const Padding(
                  padding: EdgeInsets.all(40),
                  child: CircularProgressIndicator(),
                )
              else ...[
                Flexible(
                  child: AspectRatio(
                    aspectRatio: _controller.value.aspectRatio,
                    child: VideoPlayer(_controller),
                  ),
                ),
                ValueListenableBuilder<VideoPlayerValue>(
                  valueListenable: _controller,
                  builder: (context, value, _) {
                    return _buildControls(context, value, isFullscreen: false);
                  },
                ),
              ],
            ],
          ),
          if (_initialized && _showVolumeSlider)
            Positioned(
              right: 64,
              bottom: 64,
              child: _buildVolumePopup(context, isFullscreen: false),
            ),
        ],
      ),
    );
  }
}
