import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_colors.dart';
import '../../shared/entities/geo_point.dart';
import '../extensions/context_extensions.dart';
import 'map_models.dart';
import 'map_projection.dart';

/// Self-contained map renderer used when Google Maps is not configured
/// (no API key, unsupported platform, widget tests).
///
/// It draws a stylised, procedurally generated street grid (not real
/// cartography) under real-coordinate markers and routes, supports pan and
/// pinch-zoom, and animates camera and marker movement. A visible
/// "Simulated map" badge makes clear it is not live map data.
class FallbackMapView extends StatefulWidget {
  const FallbackMapView({
    required this.camera,
    super.key,
    this.markers = const [],
    this.polylines = const [],
    this.interactive = true,
    this.showBadge = true,
  });

  final MapCamera camera;
  final List<MapMarker> markers;
  final List<MapPolyline> polylines;
  final bool interactive;
  final bool showBadge;

  @override
  State<FallbackMapView> createState() => _FallbackMapViewState();
}

class _FallbackMapViewState extends State<FallbackMapView> {
  // User gesture adjustments applied on top of the requested camera.
  Offset _pan = Offset.zero;
  double _zoomDelta = 0;
  Offset _gestureStartPan = Offset.zero;
  double _gestureStartZoom = 0;
  Offset _gestureStartFocal = Offset.zero;

  @override
  void didUpdateWidget(FallbackMapView oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A new camera request from the feature wins over manual panning.
    if (oldWidget.camera != widget.camera) {
      _pan = Offset.zero;
      _zoomDelta = 0;
    }
  }

  ResolvedCamera _applyGestures(ResolvedCamera camera) {
    final zoom = (camera.zoom + _zoomDelta)
        .clamp(MapProjection.minZoom, MapProjection.maxZoom)
        .toDouble();
    final center = camera.centerWorld - _pan / MapProjection.scaleFor(zoom);
    return ResolvedCamera(center, zoom);
  }

  void _onScaleStart(ScaleStartDetails details) {
    _gestureStartPan = _pan;
    _gestureStartZoom = _zoomDelta;
    _gestureStartFocal = details.localFocalPoint;
  }

  void _onScaleUpdate(ScaleUpdateDetails details) {
    setState(() {
      _zoomDelta = (_gestureStartZoom + math.log(details.scale) / math.ln2)
          .clamp(-8, 8);
      _pan = _gestureStartPan + (details.localFocalPoint - _gestureStartFocal);
    });
  }

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final routeColor = context.colors.primary;

    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(
          constraints.hasBoundedWidth ? constraints.maxWidth : 360,
          constraints.hasBoundedHeight ? constraints.maxHeight : 320,
        );
        final target = MapProjection.resolve(widget.camera, size);

        final map = TweenAnimationBuilder<ResolvedCamera>(
          tween: _CameraTween(end: target),
          duration: const Duration(milliseconds: 650),
          curve: Curves.easeInOutCubic,
          builder: (context, animatedCamera, _) {
            final camera = _applyGestures(animatedCamera);
            return Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _MapPainter(
                      camera: camera,
                      colors: semantic,
                      polylines: widget.polylines,
                      routeColor: routeColor,
                    ),
                  ),
                ),
                for (final marker in widget.markers)
                  _AnimatedMarker(
                    key: ValueKey(marker.id),
                    marker: marker,
                    camera: camera,
                    viewport: size,
                  ),
              ],
            );
          },
        );

        return SizedBox.fromSize(
          size: size,
          child: Stack(
            children: [
              Positioned.fill(
                child: Semantics(
                  label: 'Map showing ${widget.markers.length} locations',
                  child: widget.interactive
                      ? GestureDetector(
                          onScaleStart: _onScaleStart,
                          onScaleUpdate: _onScaleUpdate,
                          child: map,
                        )
                      : map,
                ),
              ),
              if (widget.showBadge)
                const Positioned(
                  left: 12,
                  bottom: 12,
                  child: _SimulatedBadge(),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _CameraTween extends Tween<ResolvedCamera> {
  _CameraTween({required ResolvedCamera end}) : super(begin: end, end: end);

  @override
  ResolvedCamera lerp(double t) => begin!.lerpTo(end!, t);
}

class _GeoPointTween extends Tween<GeoPoint> {
  _GeoPointTween({required GeoPoint end}) : super(begin: end, end: end);

  @override
  GeoPoint lerp(double t) => begin!.lerpTo(end!, t);
}

class _AnimatedMarker extends StatelessWidget {
  const _AnimatedMarker({
    required this.marker,
    required this.camera,
    required this.viewport,
    super.key,
  });

  final MapMarker marker;
  final ResolvedCamera camera;
  final Size viewport;

  bool get _isVehicle =>
      marker.kind == MapMarkerKind.driver ||
      marker.kind == MapMarkerKind.nearbyDriver;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<GeoPoint>(
      tween: _GeoPointTween(end: marker.position),
      // Vehicles glide between position updates; static pins settle quickly.
      duration: Duration(milliseconds: _isVehicle ? 1800 : 300),
      builder: (context, position, child) {
        final point = camera.project(position, viewport);
        return Positioned(
          left: point.dx,
          top: point.dy,
          child: FractionalTranslation(
            translation: const Offset(-0.5, -0.5),
            child: child,
          ),
        );
      },
      child: MapMarkerIcon(marker: marker),
    );
  }
}

/// Visual for a [MapMarker]; centred on its coordinate.
class MapMarkerIcon extends StatelessWidget {
  const MapMarkerIcon({required this.marker, super.key});

  final MapMarker marker;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    final semantic = context.semanticColors;
    final shadow = [
      BoxShadow(
        color: semantic.shadow,
        blurRadius: 8,
        offset: const Offset(0, 3),
      ),
    ];

    Widget dot({
      required double size,
      required Color fill,
      required BoxShape shape,
      double inner = 0,
    }) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: fill,
          shape: shape,
          borderRadius: shape == BoxShape.rectangle
              ? BorderRadius.circular(4)
              : null,
          border: Border.all(color: Colors.white, width: 3),
          boxShadow: shadow,
        ),
        child: inner == 0
            ? null
            : Center(
                child: Container(
                  width: inner,
                  height: inner,
                  decoration: BoxDecoration(color: Colors.white, shape: shape),
                ),
              ),
      );
    }

    final Widget icon = switch (marker.kind) {
      MapMarkerKind.currentLocation => Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: semantic.info.withValues(alpha: 0.18),
          shape: BoxShape.circle,
        ),
        alignment: Alignment.center,
        child: dot(size: 20, fill: semantic.info, shape: BoxShape.circle),
      ),
      MapMarkerKind.pickup => dot(
        size: 22,
        fill: semantic.success,
        shape: BoxShape.circle,
        inner: 6,
      ),
      MapMarkerKind.destination => dot(
        size: 22,
        fill: scheme.onSurface,
        shape: BoxShape.rectangle,
        inner: 6,
      ),
      MapMarkerKind.driver => _VehicleMarker(
        size: 42,
        rotation: marker.rotation,
        background: scheme.surface,
        color: scheme.primary,
        shadow: shadow,
      ),
      MapMarkerKind.nearbyDriver => _VehicleMarker(
        size: 30,
        rotation: marker.rotation,
        background: scheme.surface,
        color: scheme.onSurface,
        shadow: shadow,
      ),
    };

    final label = marker.label;
    if (label == null) return icon;

    // Label floats above the icon without shifting the icon's anchor.
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        icon,
        Positioned(
          bottom: 30,
          child: Container(
            constraints: const BoxConstraints(maxWidth: 180),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: scheme.inverseSurface,
              borderRadius: BorderRadius.circular(8),
              boxShadow: shadow,
            ),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.textTheme.labelMedium?.copyWith(
                color: scheme.onInverseSurface,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _VehicleMarker extends StatelessWidget {
  const _VehicleMarker({
    required this.size,
    required this.rotation,
    required this.background,
    required this.color,
    required this.shadow,
  });

  final double size;
  final double rotation;
  final Color background;
  final Color color;
  final List<BoxShadow> shadow;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background,
        shape: BoxShape.circle,
        boxShadow: shadow,
      ),
      child: Transform.rotate(
        angle: rotation * math.pi / 180,
        child: Icon(Icons.navigation_rounded, color: color, size: size * 0.55),
      ),
    );
  }
}

class _SimulatedBadge extends StatelessWidget {
  const _SimulatedBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: context.colors.surface.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        'Simulated map',
        style: context.textTheme.labelSmall?.copyWith(
          color: context.colors.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// Paints the stylised street grid and route polylines.
class _MapPainter extends CustomPainter {
  _MapPainter({
    required this.camera,
    required this.colors,
    required this.polylines,
    required this.routeColor,
  });

  final ResolvedCamera camera;
  final AppSemanticColors colors;
  final List<MapPolyline> polylines;
  final Color routeColor;

  /// City block size (screen px) at zoom 15.
  static const double _blockAtZ15 = 110;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = colors.mapRoad);
    _paintBlocks(canvas, size);
    _paintRoutes(canvas, size);
  }

  void _paintBlocks(Canvas canvas, Size size) {
    final scale = camera.scale;
    // Level of detail: merge blocks 4x4 when they become too small on screen.
    var cellWorld = _blockAtZ15 / MapProjection.scaleFor(15);
    var level = 0;
    while (cellWorld * scale < 48 && level < 8) {
      cellWorld *= 4;
      level++;
    }
    final cellScreen = cellWorld * scale;
    final roadHalf = (cellScreen * 0.06).clamp(1.5, 7.0);

    final halfW = size.width / 2 / scale;
    final halfH = size.height / 2 / scale;
    final c = camera.centerWorld;
    final i0 = ((c.dx - halfW) / cellWorld).floor();
    final i1 = ((c.dx + halfW) / cellWorld).ceil();
    final j0 = ((c.dy - halfH) / cellWorld).floor();
    final j1 = ((c.dy + halfH) / cellWorld).ceil();

    final block = Paint()..color = colors.mapBlock;
    final land = Paint()..color = colors.mapLand;
    final park = Paint()..color = colors.mapPark;
    final water = Paint()..color = colors.mapWater;
    final major = Paint()..color = colors.mapRoadMajor;

    for (var i = i0; i <= i1; i++) {
      for (var j = j0; j <= j1; j++) {
        final topLeft = camera.projectWorld(
          Offset(i * cellWorld, j * cellWorld),
          size,
        );
        final rect = Rect.fromLTWH(
          topLeft.dx + roadHalf,
          topLeft.dy + roadHalf,
          cellScreen - roadHalf * 2,
          cellScreen - roadHalf * 2,
        );
        final hash = _hash(i, j, level);
        final paint = switch (hash % 31) {
          0 || 1 => water,
          2 || 3 || 4 => park,
          _ when hash % 3 == 0 => land,
          _ => block,
        };
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, Radius.circular(roadHalf)),
          paint,
        );
      }
    }

    // Arterial roads every 4 cells.
    final majorWidth = roadHalf * 2.4;
    for (var i = i0; i <= i1; i++) {
      if (i % 4 != 0) continue;
      final x = camera.projectWorld(Offset(i * cellWorld, 0), size).dx;
      canvas.drawRect(
        Rect.fromLTWH(x - majorWidth / 2, 0, majorWidth, size.height),
        major,
      );
    }
    for (var j = j0; j <= j1; j++) {
      if (j % 4 != 0) continue;
      final y = camera.projectWorld(Offset(0, j * cellWorld), size).dy;
      canvas.drawRect(
        Rect.fromLTWH(0, y - majorWidth / 2, size.width, majorWidth),
        major,
      );
    }
  }

  void _paintRoutes(Canvas canvas, Size size) {
    for (final line in polylines) {
      if (line.points.length < 2) continue;
      final path = Path();
      final first = camera.project(line.points.first, size);
      path.moveTo(first.dx, first.dy);
      for (final point in line.points.skip(1)) {
        final p = camera.project(point, size);
        path.lineTo(p.dx, p.dy);
      }
      final casing = Paint()
        ..color = Colors.white.withValues(alpha: 0.9)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      final stroke = Paint()
        ..color = routeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      canvas
        ..drawPath(path, casing)
        ..drawPath(path, stroke);
    }
  }

  /// Deterministic per-cell hash so the city looks the same every frame.
  static int _hash(int i, int j, int level) {
    var h = i * 73856093 ^ j * 19349663 ^ level * 83492791;
    h = (h ^ (h >> 13)) * 1274126177;
    return (h ^ (h >> 16)) & 0x7fffffff;
  }

  @override
  bool shouldRepaint(_MapPainter oldDelegate) =>
      oldDelegate.camera != camera ||
      oldDelegate.colors != colors ||
      oldDelegate.polylines != polylines ||
      oldDelegate.routeColor != routeColor;
}
