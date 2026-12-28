import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';

/// Pull-to-refresh for a WebView.
///
/// It only watches the finger and never takes the gesture, so scrolling and
/// tapping in the page are not affected.
class PullToRefresh extends StatefulWidget {
  const PullToRefresh({
    super.key,
    required this.canPull,
    required this.onRefresh,
    required this.child,
  });

  /// Asks whether the page at this point is already at its top.
  final Future<bool> Function(Offset at) canPull;
  final VoidCallback onRefresh;
  final Widget child;

  @override
  State<PullToRefresh> createState() => _PullToRefreshState();
}

class _PullToRefreshState extends State<PullToRefresh> {
  /// Ignores small movements, then needs a clear pull.
  static const _slack = 24.0;
  static const _needed = 110.0;

  int? _pointer;
  Offset _from = Offset.zero;
  bool _allowed = false;
  double _pull = 0;

  void _reset() {
    _pointer = null;
    _allowed = false;
    if (_pull != 0) setState(() => _pull = 0);
  }

  Future<void> _onDown(PointerDownEvent event) async {
    // A second finger means zooming.
    if (_pointer != null) return _reset();
    final pointer = _pointer = event.pointer;
    _from = event.localPosition;
    _allowed = false;
    final allowed = await widget.canPull(event.localPosition);
    if (mounted && _pointer == pointer) _allowed = allowed;
  }

  void _onMove(PointerMoveEvent event) {
    if (event.pointer != _pointer) return;
    final moved = event.localPosition - _from;
    // Sideways or upward first: a scroll, not a pull.
    if (_pull == 0 && (moved.dx.abs() > _slack || moved.dy < -4)) {
      return _reset();
    }
    if (!_allowed) return;
    final pull = math.max(0.0, moved.dy - _slack);
    if (pull != _pull) setState(() => _pull = pull);
  }

  void _onUp(PointerUpEvent event) {
    if (event.pointer != _pointer) return;
    final refresh = _pull >= _needed;
    _reset();
    if (refresh) widget.onRefresh();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final ready = _pull >= _needed;
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: _onDown,
      onPointerMove: _onMove,
      onPointerUp: _onUp,
      onPointerCancel: (_) => _reset(),
      child: Stack(
        fit: StackFit.expand,
        children: [
          widget.child,
          if (_pull > 0)
            Positioned(
              top: math.min(_pull / 2, 72) - 28,
              left: 0,
              right: 0,
              child: IgnorePointer(
                child: Center(
                  child: Container(
                    width: 40,
                    height: 40,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: c.surface,
                      shape: BoxShape.circle,
                      border: Border.all(color: c.outlineVariant),
                      boxShadow: [BoxShadow(color: c.shadow, blurRadius: 12)],
                    ),
                    child: AnimatedOpacity(
                      opacity: ready ? 1 : 0.6,
                      duration: Motion.stateChange,
                      child: CircularProgressIndicator(
                        value: math.min(_pull / _needed, 1),
                        strokeWidth: 2.5,
                        color: c.primary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
