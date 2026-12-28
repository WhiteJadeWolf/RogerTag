import 'package:flutter/material.dart';

import '../core/app_settings.dart';

class JiggleStarButton extends StatefulWidget {
  final bool isFavorite;
  final Color color;
  final String tooltip;
  final bool noAnim;
  final VoidCallback onPressed;

  const JiggleStarButton({
    super.key,
    required this.isFavorite,
    required this.color,
    required this.tooltip,
    required this.noAnim,
    required this.onPressed,
  });

  @override
  State<JiggleStarButton> createState() => _JiggleStarButtonState();
}

class _JiggleStarButtonState extends State<JiggleStarButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _rotation;
  late final Animation<double> _scale;
  late bool _displayFavorite;
  bool _animating = false;

  @override
  void initState() {
    super.initState();
    _displayFavorite = widget.isFavorite;
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _rotation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: -0.22), weight: 1),
      TweenSequenceItem(tween: Tween(begin: -0.22, end: 0.22), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 0.22, end: -0.12), weight: 2),
      TweenSequenceItem(tween: Tween(begin: -0.12, end: 0.0), weight: 1),
    ]).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));

    _scale = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.32), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 1.32, end: 0.92), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 0.92, end: 1.0), weight: 2),
    ]).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
  }

  @override
  void didUpdateWidget(covariant JiggleStarButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_animating && widget.isFavorite != _displayFavorite) {
      _displayFavorite = widget.isFavorite;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _handleTap() async {
    if (_animating) return;

    if (widget.noAnim) {
      widget.onPressed();
      return;
    }

    _animating = true;
    setState(() => _displayFavorite = !_displayFavorite);

    await _controller.forward(from: 0.0);

    _animating = false;
    if (mounted) {
      widget.onPressed();
    }
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: widget.tooltip,
      onPressed: _handleTap,
      icon: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Transform.rotate(
            angle: widget.noAnim ? 0.0 : _rotation.value,
            child: Transform.scale(
              scale: widget.noAnim ? 1.0 : _scale.value,
              child: child,
            ),
          );
        },
        child: Icon(
          _displayFavorite ? Icons.star_rounded : Icons.star_border_rounded,
          color: _displayFavorite ? widget.color : null,
        ),
      ),
    );
  }
}

class PulseEditButton extends StatefulWidget {
  final String tooltip;
  final bool noAnim;
  final VoidCallback onPressed;
  final double? iconSize;
  final VisualDensity? visualDensity;
  final EdgeInsetsGeometry? padding;
  final BoxConstraints? constraints;

  const PulseEditButton({
    super.key,
    required this.tooltip,
    required this.noAnim,
    required this.onPressed,
    this.iconSize,
    this.visualDensity,
    this.padding,
    this.constraints,
  });

  @override
  State<PulseEditButton> createState() => _PulseEditButtonState();
}

class _PulseEditButtonState extends State<PulseEditButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _rotation;
  late final Animation<double> _scale;
  bool _animating = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _rotation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: -0.22), weight: 1),
      TweenSequenceItem(tween: Tween(begin: -0.22, end: 0.16), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 0.16, end: 0.0), weight: 1),
    ]).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));

    _scale = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.25), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 1.25, end: 1.0), weight: 2),
    ]).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _handleTap() async {
    if (_animating) return;

    if (widget.noAnim) {
      widget.onPressed();
      return;
    }

    _animating = true;
    await _controller.forward(from: 0.0);
    _animating = false;
    if (mounted) widget.onPressed();
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: widget.tooltip,
      visualDensity: widget.visualDensity,
      padding: widget.padding,
      constraints: widget.constraints,
      onPressed: _handleTap,
      icon: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Transform.rotate(
            angle: widget.noAnim ? 0.0 : _rotation.value,
            child: Transform.scale(
              scale: widget.noAnim ? 1.0 : _scale.value,
              child: child,
            ),
          );
        },
        child: Icon(Icons.edit_rounded, size: widget.iconSize),
      ),
    );
  }
}

class ReorderSlideItem extends StatefulWidget {
  final GlobalKey measureKey;
  final String code;
  final Map<String, double> lastTopOffsets;
  final bool noAnim;
  final Widget child;

  const ReorderSlideItem({
    super.key,
    required this.measureKey,
    required this.code,
    required this.lastTopOffsets,
    required this.noAnim,
    required this.child,
  });

  @override
  State<ReorderSlideItem> createState() => _ReorderSlideItemState();
}

class _ReorderSlideItemState extends State<ReorderSlideItem>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  double _deltaY = 0.0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
    );
    _scheduleFlip();
  }

  @override
  void didUpdateWidget(covariant ReorderSlideItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    _scheduleFlip();
  }

  void _scheduleFlip() {
    if (widget.noAnim) return;
    final oldY = widget.lastTopOffsets[widget.code];
    if (oldY == null) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ctx = widget.measureKey.currentContext;
      if (ctx == null) return;
      final box = ctx.findRenderObject() as RenderBox?;
      if (box == null || !box.hasSize) return;

      final newY = box.localToGlobal(Offset.zero).dy;
      final diff = oldY - newY;
      widget.lastTopOffsets.remove(widget.code);

      if (diff.abs() > 1.0) {
        setState(() => _deltaY = diff);
        _controller.forward(from: 0.0);
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.noAnim || _deltaY == 0.0) {
      return widget.child;
    }

    final curved = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );

    return AnimatedBuilder(
      animation: curved,
      builder: (context, child) {
        final offsetY = _deltaY * (1.0 - curved.value);
        return Transform.translate(offset: Offset(0, offsetY), child: child);
      },
      child: widget.child,
    );
  }
}

class RestoreSpinButton extends StatefulWidget {
  final String tooltip;
  final bool noAnim;
  final VoidCallback onPressed;
  final double? iconSize;
  final Color? color;
  final VisualDensity? visualDensity;
  final EdgeInsetsGeometry? padding;
  final BoxConstraints? constraints;

  const RestoreSpinButton({
    super.key,
    required this.tooltip,
    required this.noAnim,
    required this.onPressed,
    this.iconSize,
    this.color,
    this.visualDensity,
    this.padding,
    this.constraints,
  });

  @override
  State<RestoreSpinButton> createState() => _RestoreSpinButtonState();
}

class _RestoreSpinButtonState extends State<RestoreSpinButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _turns;
  late final Animation<double> _scale;
  bool _animating = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );
    _turns = Tween<double>(
      begin: 0.0,
      end: -1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
    _scale = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.25), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 1.25, end: 1.0), weight: 2),
    ]).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _handleTap() async {
    if (_animating) return;

    if (widget.noAnim) {
      widget.onPressed();
      return;
    }

    _animating = true;
    await _controller.forward(from: 0.0);
    _animating = false;
    if (mounted) widget.onPressed();
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: widget.tooltip,
      visualDensity: widget.visualDensity,
      padding: widget.padding,
      constraints: widget.constraints,
      onPressed: _handleTap,
      icon: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return RotationTransition(
            turns: widget.noAnim ? const AlwaysStoppedAnimation(0.0) : _turns,
            child: Transform.scale(
              scale: widget.noAnim ? 1.0 : _scale.value,
              child: child,
            ),
          );
        },
        child: Icon(
          Icons.restore_rounded,
          size: widget.iconSize,
          color: widget.color,
        ),
      ),
    );
  }
}

enum PillIconAnim { none, spin, nudge }

class PillActionButton extends StatefulWidget {
  final IconData icon;
  final String label;
  final Color color;
  final PillIconAnim animType;
  final bool noAnim;
  final VoidCallback onTap;

  const PillActionButton({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
    required this.animType,
    required this.noAnim,
    required this.onTap,
  });

  @override
  State<PillActionButton> createState() => _PillActionButtonState();
}

class _PillActionButtonState extends State<PillActionButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _turns;
  late final Animation<double> _scale;
  final _nudgeKey = GlobalKey<NudgeIconState>();
  bool _animating = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
    );

    _turns = Tween<double>(
      begin: 0.0,
      end: 0.5,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));

    _scale = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.24), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 1.24, end: 1.0), weight: 2),
    ]).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _handleTap() async {
    if (_animating) return;

    if (widget.noAnim || widget.animType == PillIconAnim.none) {
      widget.onTap();
      return;
    }

    _animating = true;
    if (widget.animType == PillIconAnim.nudge) {
      await _nudgeKey.currentState?.play();
    } else {
      await _controller.forward(from: 0.0);
    }
    _animating = false;
    if (mounted) {
      widget.onTap();
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget animatedIcon;
    if (widget.animType == PillIconAnim.nudge) {
      animatedIcon = NudgeIcon(
        key: _nudgeKey,
        icon: widget.icon,
        size: 20,
        color: widget.color,
        noAnim: widget.noAnim,
      );
    } else if (!widget.noAnim && widget.animType == PillIconAnim.spin) {
      animatedIcon = AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return RotationTransition(
            turns: _turns,
            child: Transform.scale(scale: _scale.value, child: child),
          );
        },
        child: Icon(widget.icon, size: 20, color: widget.color),
      );
    } else {
      animatedIcon = Icon(widget.icon, size: 20, color: widget.color);
    }

    return InkWell(
      onTap: _handleTap,
      borderRadius: BorderRadius.circular(24),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            animatedIcon,
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                widget.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: widget.color,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class NudgeIcon extends StatefulWidget {
  final IconData icon;
  final double? size;
  final Color? color;
  final bool noAnim;

  const NudgeIcon({
    super.key,
    required this.icon,
    this.size,
    this.color,
    required this.noAnim,
  });

  @override
  State<NudgeIcon> createState() => NudgeIconState();
}

class NudgeIconState extends State<NudgeIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _rotation;
  late final Animation<double> _scale;
  bool _animating = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
    );
    _rotation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: -0.22), weight: 1),
      TweenSequenceItem(tween: Tween(begin: -0.22, end: 0.16), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 0.16, end: 0.0), weight: 1),
    ]).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));

    _scale = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.24), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 1.24, end: 1.0), weight: 2),
    ]).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> play() async {
    if (widget.noAnim || _animating) return;
    _animating = true;
    await _controller.forward(from: 0.0);
    _animating = false;
  }

  @override
  Widget build(BuildContext context) {
    final icon = Icon(widget.icon, size: widget.size, color: widget.color);
    if (widget.noAnim) return icon;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Transform.rotate(
          angle: _rotation.value,
          child: Transform.scale(scale: _scale.value, child: child),
        );
      },
      child: icon,
    );
  }
}

class RotateSpinButton extends StatefulWidget {
  final IconData icon;
  final String tooltip;
  final bool noAnim;
  final VoidCallback onPressed;
  final double? iconSize;
  final Color? color;
  final ButtonStyle? style;
  final double turns;

  const RotateSpinButton({
    super.key,
    this.icon = Icons.rotate_right_rounded,
    required this.tooltip,
    required this.noAnim,
    required this.onPressed,
    this.iconSize,
    this.color,
    this.style,
    this.turns = 0.25, // 90° clockwise turn; use -0.25 for counter-clockwise
  });

  @override
  State<RotateSpinButton> createState() => _RotateSpinButtonState();
}

class _RotateSpinButtonState extends State<RotateSpinButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late Animation<double> _turnAnim;
  late final Animation<double> _scale;
  bool _animating = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );
    _turnAnim = Tween<double>(
      begin: 0.0,
      end: widget.turns,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
    _scale = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.24), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 1.24, end: 1.0), weight: 2),
    ]).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
  }

  @override
  void didUpdateWidget(covariant RotateSpinButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.turns != widget.turns) {
      _turnAnim = Tween<double>(begin: 0.0, end: widget.turns).animate(
        CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _handleTap() async {
    if (_animating) return;

    if (widget.noAnim) {
      widget.onPressed();
      return;
    }

    _animating = true;
    await _controller.forward(from: 0.0);
    _animating = false;
    if (mounted) {
      widget.onPressed();
    }
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: widget.tooltip,
      color: widget.color,
      style: widget.style,
      onPressed: _handleTap,
      icon: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return RotationTransition(
            turns: widget.noAnim
                ? const AlwaysStoppedAnimation(0.0)
                : _turnAnim,
            child: Transform.scale(
              scale: widget.noAnim ? 1.0 : _scale.value,
              child: child,
            ),
          );
        },
        child: Icon(widget.icon, size: widget.iconSize, color: widget.color),
      ),
    );
  }
}

/// go away choomba

String _d(List<int> b, [int k = 0x5A]) =>
    String.fromCharCodes(b.map((e) => e ^ k));

class HeaderTitleHost extends StatefulWidget {
  final Widget child;
  final String text;
  final TextStyle style;
  final Duration activeDuration;

  const HeaderTitleHost({
    super.key,
    required this.child,
    required this.text,
    required this.style,
    this.activeDuration = const Duration(seconds: 5),
  });

  @override
  State<HeaderTitleHost> createState() => HeaderTitleHostState();
}

class HeaderTitleHostState extends State<HeaderTitleHost>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  bool _active = false;
  int _tapBucket = 0;
  DateTime? _lastTap;

  // XOR 0x5A encoded strings:
  // _altFamily -> "HeaderAlt"
  // _cap       -> "> override 2077 // link active"
  static final String _altFamily = _d([18, 63, 59, 62, 63, 40, 27, 54, 46]);
  static final String _cap = _d([
    100,
    122,
    8,
    31,
    22,
    19,
    25,
    122,
    23,
    27,
    22,
    28,
    15,
    20,
    25,
    14,
    19,
    21,
    20,
    122,
    30,
    31,
    14,
    31,
    25,
    14,
    31,
    30,
    122,
    117,
    117,
    122,
    8,
    31,
    24,
    21,
    21,
    14,
    19,
    20,
    29,
    122,
    9,
    3,
    9,
    14,
    31,
    23,
    122,
    117,
    117,
  ]);

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: widget.activeDuration)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          setState(() => _active = false);
        }
      });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _onTap() {
    final now = DateTime.now();
    if (_lastTap == null ||
        now.difference(_lastTap!) > const Duration(milliseconds: 2500)) {
      _tapBucket = 1;
    } else {
      _tapBucket++;
    }
    _lastTap = now;

    if (_tapBucket >= 7) {
      _tapBucket = 0;
      _lastTap = null;
      AppSettings.enableExtendedUi();
      if (MediaQuery.disableAnimationsOf(context)) return;
      setState(() => _active = true);
      _c.duration = widget.activeDuration;
      _c.forward(from: 0.0);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_active) {
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _onTap,
        child: widget.child,
      );
    }

    const a = Color(0xFF00F0FF);
    const b = Color(0xFFFF00A8);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _onTap,
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, _) {
          final t = _c.value;

          // Heavy glitch bursts on entry (0.0-0.12), mid-way, and exit (0.88-1.0)
          final entryGlitch = t < 0.12;
          final exitGlitch = t > 0.88;
          final midGlitch =
              (t > 0.28 && t < 0.33) ||
              (t > 0.54 && t < 0.59) ||
              (t > 0.74 && t < 0.78);
          final burst = entryGlitch || exitGlitch || midGlitch;

          // Switch to relic.otf after initial glitch-in, back to normal on glitch-out
          final useAltFont = t >= 0.07 && t < 0.91;

          final baseStyle = useAltFont
              ? widget.style.copyWith(
                  fontFamily: _altFamily,
                  letterSpacing: 1.2,
                )
              : widget.style;

          // Horizontal jitter and slight chromatic split
          final seed = (t * 1000).floor();
          final dx = burst ? (seed.isEven ? -3.5 : 3.5) : 0.0;
          final dy = (entryGlitch || exitGlitch)
              ? ((seed % 3 == 0) ? -1.5 : (seed % 3 == 1 ? 1.5 : 0.0))
              : 0.0;
          final split = burst ? 4.0 : 1.5;

          // Smooth fade in/out for chromatic layers & caption
          final fade = t < 0.08
              ? (t / 0.08)
              : (t > 0.88 ? ((1.0 - t) / 0.12).clamp(0.0, 1.0) : 1.0);

          // Subtle flicker opacity on the main text during heavy transitions
          final mainOpacity = (entryGlitch || exitGlitch) && (seed % 5 == 0)
              ? 0.55
              : 1.0;

          return Stack(
            clipBehavior: Clip.none,
            children: [
              Transform.translate(
                offset: Offset(dx, dy),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Transform.translate(
                      offset: Offset(-split, 0),
                      child: Text(
                        widget.text,
                        style: baseStyle.copyWith(
                          color: a.withValues(alpha: 0.85 * fade),
                        ),
                      ),
                    ),
                    Transform.translate(
                      offset: Offset(split, 0),
                      child: Text(
                        widget.text,
                        style: baseStyle.copyWith(
                          color: b.withValues(alpha: 0.85 * fade),
                        ),
                      ),
                    ),
                    Opacity(
                      opacity: mainOpacity,
                      child: Text(widget.text, style: baseStyle),
                    ),
                  ],
                ),
              ),
              Positioned(
                left: 0,
                bottom: -11,
                child: Opacity(
                  opacity: fade,
                  child: Text(
                    _cap,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                      color: a,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// you should meet Hanako at Embers
