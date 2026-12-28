import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/app_logo.dart';

/// The app's loading animation: light circles the logo while it breathes.
/// Stands still for people who turned animations off.
class PortalLoader extends StatefulWidget {
  const PortalLoader({
    super.key,
    required this.color,
    this.logo = true,
    this.size = 132,
  });

  final Color color;

  /// The splash already shows a logo of its own.
  final bool logo;
  final double size;

  @override
  State<PortalLoader> createState() => _PortalLoaderState();
}

class _PortalLoaderState extends State<PortalLoader>
    with SingleTickerProviderStateMixin {
  late final _turn = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _turn.value = 0.1;
    } else if (!_turn.isAnimating) {
      _turn.repeat();
    }
  }

  @override
  void dispose() {
    _turn.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: SizedBox.square(
      dimension: widget.size,
      child: CustomPaint(
        painter: _OrbitPainter(_turn, widget.color),
        child: widget.logo
            ? Center(
                child: ScaleTransition(
                  scale: _Breath(_turn),
                  child: AppLogo(size: widget.size * 0.4),
                ),
              )
            : null,
      ),
    ),
  );
}

/// Grows and shrinks twice in each turn.
class _Breath extends Animation<double> with AnimationWithParentMixin<double> {
  _Breath(this.parent);

  @override
  final Animation<double> parent;

  @override
  double get value => 1 + 0.06 * math.sin(parent.value * 4 * math.pi);
}

class _OrbitPainter extends CustomPainter {
  _OrbitPainter(this.turn, this.color) : super(repaint: turn);

  final Animation<double> turn;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;
    final angle = turn.value * 2 * math.pi;
    _comet(canvas, center, radius - 6, angle, 4.5, 1.5 * math.pi, 1);
    // The inner light goes the other way, once for each two turns outside.
    canvas
      ..save()
      ..translate(center.dx, center.dy)
      ..scale(-1, 1)
      ..translate(-center.dx, -center.dy);
    _comet(canvas, center, radius - 19, angle * 2, 2.5, math.pi, 0.55);
    canvas.restore();
  }

  /// An arc that fades out behind a bright head.
  void _comet(
    Canvas canvas,
    Offset center,
    double radius,
    double angle,
    double width,
    double sweep,
    double strength,
  ) {
    canvas
      ..drawCircle(
        center,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..color = color.withValues(alpha: 0.1),
      )
      ..save()
      ..translate(center.dx, center.dy)
      ..rotate(angle);
    final circle = Rect.fromCircle(center: Offset.zero, radius: radius);
    canvas.drawArc(
      circle,
      // Starts just inside the gradient, whose edge would show as a speck.
      0.05,
      sweep - 0.05,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..shader = SweepGradient(
          endAngle: sweep,
          colors: [
            color.withValues(alpha: 0),
            color.withValues(alpha: strength),
          ],
        ).createShader(circle),
    );
    final head = Offset.fromDirection(sweep, radius);
    canvas
      ..drawCircle(
        head,
        width * 2.2,
        Paint()..color = color.withValues(alpha: 0.2 * strength),
      )
      ..drawCircle(
        head,
        width * 1.1,
        Paint()..color = color.withValues(alpha: strength),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_OrbitPainter old) => old.color != color;
}

/// Covers a page until it is ready, so nobody watches it being built.
class LoadingCover extends StatefulWidget {
  const LoadingCover({
    super.key,
    required this.active,
    required this.background,
    this.label = 'Loading',
    this.limited = true,
  });

  final bool active;

  /// The colour of the page beneath, so it appears without a flash.
  final Color background;
  final String label;

  /// Whether the cover leaves by itself after [atMost].
  final bool limited;

  /// A page that never quite finishes can be used after this long.
  static const atMost = Duration(seconds: 10);

  @override
  State<LoadingCover> createState() => _LoadingCoverState();
}

class _LoadingCoverState extends State<LoadingCover>
    with SingleTickerProviderStateMixin {
  late final _shown = AnimationController(
    vsync: this,
    value: widget.active ? 1 : 0,
    duration: Motion.stateChange,
    reverseDuration: const Duration(milliseconds: 500),
  );

  /// Waits a moment before leaving, while the page settles.
  late final _opacity = CurvedAnimation(
    parent: _shown,
    curve: Curves.easeOut,
    reverseCurve: const Interval(0, 0.5, curve: Curves.easeOut),
  );
  Timer? _limit;

  @override
  void initState() {
    super.initState();
    if (widget.active) _startLimit();
  }

  @override
  void didUpdateWidget(LoadingCover old) {
    super.didUpdateWidget(old);
    if (widget.active == old.active) return;
    _limit?.cancel();
    if (widget.active) {
      _shown.forward();
      _startLimit();
    } else {
      _shown.reverse();
    }
  }

  void _startLimit() {
    if (!widget.limited) return;
    _limit = Timer(LoadingCover.atMost, () => _shown.reverse());
  }

  @override
  void dispose() {
    _limit?.cancel();
    _opacity.dispose();
    _shown.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark =
        ThemeData.estimateBrightnessForColor(widget.background) ==
        Brightness.dark;
    final color = dark ? const Color(0xFF93C5FD) : const Color(0xFF2563EB);
    return AnimatedBuilder(
      animation: _shown,
      builder: (context, cover) =>
          _shown.isDismissed ? const SizedBox.shrink() : cover!,
      child: FadeTransition(
        opacity: _opacity,
        child: AbsorbPointer(
          child: ColoredBox(
            color: widget.background,
            child: Center(
              child: Semantics(
                liveRegion: true,
                label: widget.label,
                child: PortalLoader(color: color),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
