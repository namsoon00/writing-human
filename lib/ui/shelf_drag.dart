import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// One hold, insertion guide and edge-scroll behavior for both bookshelves.
mixin ShelfDragInteraction<W extends StatefulWidget> on State<W> {
  final shelfDragStage = GlobalKey();
  final _bookKeys = <String, GlobalKey>{};
  final _rowKeys = <int, GlobalKey>{};
  List<List<String>> shelfDragRows = const [];
  _ShelfDrag? _drag;
  ShelfDrop? _preview;
  late final Ticker _edgeScroll = Ticker(_scrollWhileHolding);
  Duration _lastScrollFrame = Duration.zero;

  ScrollController get shelfDragScroll;
  bool get shelfPlacementEnabled;
  bool get shelfDragVertical => false;
  void onShelfDrop(String id, ShelfDrop drop);

  String? get heldShelfBook => _drag?.id;
  GlobalKey shelfDragBookKey(String id) =>
      _bookKeys.putIfAbsent(id, GlobalKey.new);
  GlobalKey shelfDragRowKey(int row) =>
      _rowKeys.putIfAbsent(row, GlobalKey.new);

  double shelfBookShift(String id) {
    final preview = _preview;
    return preview?.neighbor == id ? (preview!.after ? -4 : 4) : 0;
  }

  Widget holdShelfBook(String id, Widget face, Widget child) => Listener(
    onPointerCancel: (_) => _cancelDrag(id),
    child: GestureDetector(
      excludeFromSemantics: true,
      behavior: HitTestBehavior.opaque,
      onLongPressStart: (details) =>
          _startDrag(id, face, details.globalPosition),
      onLongPressMoveUpdate: (details) =>
          _updateDrag(id, details.globalPosition),
      onLongPressEnd: (details) => _finishDrag(id, details.globalPosition),
      child: child,
    ),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (ModalRoute.isCurrentOf(context) == false ||
        !TickerMode.valuesOf(context).enabled) {
      clearShelfDrag();
    }
  }

  @override
  void dispose() {
    clearShelfDrag();
    _edgeScroll.dispose();
    super.dispose();
  }

  Rect? _bounds(GlobalKey? key) {
    final stage = shelfDragStage.currentContext?.findRenderObject();
    final box = key?.currentContext?.findRenderObject();
    if (stage is! RenderBox ||
        box is! RenderBox ||
        !box.hasSize ||
        !stage.hasSize) {
      return null;
    }
    return box.localToGlobal(Offset.zero, ancestor: stage) & box.size;
  }

  Offset? _onShelf(Offset position) {
    final stage = shelfDragStage.currentContext?.findRenderObject();
    if (stage is! RenderBox || !stage.hasSize) return null;
    final local = stage.globalToLocal(position);
    return (Offset.zero & stage.size).contains(local) ? local : null;
  }

  ShelfDrop? shelfDropAt(Offset global, String movingId) {
    final point = _onShelf(global);
    if (point == null) return null;
    for (final (index, row) in shelfDragRows.indexed) {
      final area = _bounds(_rowKeys[index]);
      if (area == null || !area.contains(point)) continue;
      Rect? closest;
      String? neighbor;
      var distance = double.infinity;
      for (final id in row) {
        final rect = _bounds(_bookKeys[id]);
        if (rect == null) continue;
        final nearest = Offset(
          point.dx.clamp(rect.left, rect.right),
          point.dy.clamp(rect.top, rect.bottom),
        );
        final candidate = (point - nearest).distanceSquared;
        if (candidate < distance) {
          distance = candidate;
          closest = rect;
          neighbor = id;
        }
      }
      if (closest == null || neighbor == null || neighbor == movingId) {
        return null;
      }
      final after = shelfDragVertical
          ? point.dy >= closest.center.dy
          : point.dx >= closest.center.dx;
      return (
        neighbor: neighbor,
        after: after,
        marker: shelfDragVertical
            ? Rect.fromLTWH(
                closest.left + 2,
                after ? closest.bottom - 1 : closest.top,
                closest.width - 4,
                3,
              )
            : Rect.fromLTWH(
                after ? closest.right + 1 : closest.left - 4,
                closest.top + 2,
                3,
                closest.height - 4,
              ),
      );
    }
    return null;
  }

  void _startDrag(String id, Widget face, Offset global) {
    if (!shelfPlacementEnabled || _drag != null) return;
    final bounds = _bounds(_bookKeys[id]);
    final point = _onShelf(global);
    if (bounds == null || point == null || global.dx < 24) return;
    setState(() => _drag = _ShelfDrag(id, face, bounds, point, global));
  }

  void _updateDrag(String id, Offset global) {
    final drag = _drag;
    if (drag == null || drag.id != id) return;
    drag.pointer = global;
    if ((global - drag.start).distance >= 10) drag.moved = true;
    setState(() => _preview = drag.moved ? shelfDropAt(global, id) : null);
    if (drag.moved && _edgeSpeed(global) != 0) {
      if (!_edgeScroll.isActive) _edgeScroll.start();
    } else {
      _stopEdgeScroll();
    }
  }

  double _edgeSpeed(Offset global) {
    final stage = shelfDragStage.currentContext?.findRenderObject();
    if (stage is! RenderBox || !stage.hasSize) return 0;
    final point = stage.globalToLocal(global);
    if (point.dx < 0 ||
        point.dx >= stage.size.width ||
        !(Offset.zero & MediaQuery.sizeOf(context)).contains(global)) {
      return 0;
    }
    final height = stage.size.height;
    final edge = math.min(height / 3, (height * .16).clamp(56.0, 104.0));
    final penetration = point.dy < edge
        ? -(edge - point.dy)
        : math.max(0.0, point.dy - (height - edge));
    final fraction = (penetration / edge).clamp(-1.0, 1.0);
    return fraction * (350 + 530 * fraction.abs());
  }

  void _scrollWhileHolding(Duration elapsed) {
    final drag = _drag;
    if (drag == null || !shelfDragScroll.hasClients) {
      _stopEdgeScroll();
      return;
    }
    final seconds = math.min(
      (elapsed - _lastScrollFrame).inMicroseconds /
          Duration.microsecondsPerSecond,
      1 / 30,
    );
    _lastScrollFrame = elapsed;
    final speed = _edgeSpeed(drag.pointer);
    final position = shelfDragScroll.position;
    if (speed == 0 ||
        (speed < 0 && position.pixels <= position.minScrollExtent) ||
        (speed > 0 && position.pixels >= position.maxScrollExtent)) {
      _stopEdgeScroll();
      return;
    }
    final target = (position.pixels + speed * seconds).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if (target == position.pixels) return;
    shelfDragScroll.jumpTo(target);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _drag == drag) {
        final preview = shelfDropAt(drag.pointer, drag.id);
        if (preview != _preview) setState(() => _preview = preview);
      }
    });
  }

  void _stopEdgeScroll() {
    _edgeScroll.stop();
    _lastScrollFrame = Duration.zero;
  }

  void clearShelfDrag() {
    _stopEdgeScroll();
    _drag = null;
    _preview = null;
  }

  void _cancelDrag(String id) {
    if (_drag?.id == id) setState(clearShelfDrag);
  }

  void _finishDrag(String id, Offset global) {
    final drag = _drag;
    if (drag == null || drag.id != id) return;
    final drop = drag.moved ? shelfDropAt(global, id) : null;
    setState(clearShelfDrag);
    if (drop != null && shelfPlacementEnabled) onShelfDrop(id, drop);
  }

  Widget _heldBook(_ShelfDrag drag) {
    final stage = shelfDragStage.currentContext?.findRenderObject();
    final point = stage is RenderBox
        ? stage.globalToLocal(drag.pointer)
        : drag.origin;
    // Keep the lower part of the insertion marker visible below the hand.
    final lift = drag.moved ? drag.bounds.bottom - drag.origin.dy + 12 : 9.0;
    final rect = drag.bounds.shift(point - drag.origin - Offset(0, lift));
    return Positioned.fromRect(
      rect: rect.shift(Offset(0, math.max(0, 4 - rect.top))),
      child: IgnorePointer(
        child: ExcludeSemantics(
          child: Material(
            color: Colors.transparent,
            elevation: 9,
            borderRadius: BorderRadius.circular(4),
            child: drag.face,
          ),
        ),
      ),
    );
  }

  List<Widget> get shelfDragLayers => [
    if (_drag case final drag?) _heldBook(drag),
    if (_preview case final preview?)
      Positioned.fromRect(
        rect: preview.marker,
        child: IgnorePointer(
          child: DecoratedBox(
            key: const ValueKey('shelf-insertion-marker'),
            decoration: BoxDecoration(
              color: const Color(0xffffdfa5),
              borderRadius: BorderRadius.circular(2),
              boxShadow: const [
                BoxShadow(color: Color(0xb3ffe7bb), blurRadius: 5),
              ],
            ),
          ),
        ),
      ),
  ];
}

typedef ShelfDrop = ({String neighbor, bool after, Rect marker});

// Keep the gesture alive when its original row scrolls off screen.
class ShelfDragOrigin extends StatefulWidget {
  const ShelfDragOrigin({
    super.key,
    required this.holding,
    required this.child,
  });

  final bool holding;
  final Widget child;

  @override
  State<ShelfDragOrigin> createState() => _ShelfDragOriginState();
}

class _ShelfDragOriginState extends State<ShelfDragOrigin>
    with AutomaticKeepAliveClientMixin<ShelfDragOrigin> {
  @override
  bool get wantKeepAlive => widget.holding;

  @override
  void didUpdateWidget(ShelfDragOrigin oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.holding != oldWidget.holding) updateKeepAlive();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}

class _ShelfDrag {
  _ShelfDrag(this.id, this.face, this.bounds, this.origin, this.start)
    : pointer = start;

  final String id;
  final Widget face;
  final Rect bounds;
  final Offset origin, start;
  Offset pointer;
  bool moved = false;
}
