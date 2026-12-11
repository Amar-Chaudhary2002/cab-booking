import 'dart:async';
import 'dart:math' as math;

import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../shared/entities/geo_point.dart';
import 'map_models.dart';

/// Google Maps implementation of the map abstraction.
///
/// Only used when `MAPS_ENABLED=true` *and* a platform API key is
/// configured. Owns and disposes its [GoogleMapController].
class GoogleMapView extends StatefulWidget {
  const GoogleMapView({
    required this.camera,
    super.key,
    this.markers = const [],
    this.polylines = const [],
    this.interactive = true,
  });

  final MapCamera camera;
  final List<MapMarker> markers;
  final List<MapPolyline> polylines;
  final bool interactive;

  @override
  State<GoogleMapView> createState() => _GoogleMapViewState();
}

class _GoogleMapViewState extends State<GoogleMapView> {
  GoogleMapController? _controller;

  @override
  void didUpdateWidget(GoogleMapView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.camera != widget.camera) unawaited(_moveCamera());
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _moveCamera() async {
    final controller = _controller;
    if (controller == null) return;
    try {
      await controller.animateCamera(_cameraUpdate(widget.camera));
    } on Object {
      // Bounds updates throw if the map has no size yet; the next camera
      // change will retry.
    }
  }

  static LatLng _latLng(GeoPoint p) => LatLng(p.latitude, p.longitude);

  static CameraPosition _initialPosition(MapCamera camera) {
    return switch (camera) {
      CenteredCamera(:final center, :final zoom) => CameraPosition(
        target: _latLng(center),
        zoom: zoom,
      ),
      FitPointsCamera(:final points) => CameraPosition(
        target: points.isEmpty ? const LatLng(0, 0) : _latLng(points.first),
        zoom: 13,
      ),
    };
  }

  static CameraUpdate _cameraUpdate(MapCamera camera) {
    switch (camera) {
      case CenteredCamera(:final center, :final zoom):
        return CameraUpdate.newLatLngZoom(_latLng(center), zoom);
      case FitPointsCamera(:final points, :final padding, :final maxZoom):
        if (points.length < 2) {
          return CameraUpdate.newLatLngZoom(
            points.isEmpty ? const LatLng(0, 0) : _latLng(points.first),
            maxZoom,
          );
        }
        var south = points.first.latitude, north = south;
        var west = points.first.longitude, east = west;
        for (final p in points) {
          south = math.min(south, p.latitude);
          north = math.max(north, p.latitude);
          west = math.min(west, p.longitude);
          east = math.max(east, p.longitude);
        }
        return CameraUpdate.newLatLngBounds(
          LatLngBounds(
            southwest: LatLng(south, west),
            northeast: LatLng(north, east),
          ),
          padding,
        );
    }
  }

  Marker _toMarker(MapMarker marker) {
    final hue = switch (marker.kind) {
      MapMarkerKind.pickup => BitmapDescriptor.hueGreen,
      MapMarkerKind.destination => BitmapDescriptor.hueRed,
      MapMarkerKind.currentLocation => BitmapDescriptor.hueAzure,
      MapMarkerKind.driver => BitmapDescriptor.hueViolet,
      MapMarkerKind.nearbyDriver => BitmapDescriptor.hueYellow,
    };
    final isVehicle =
        marker.kind == MapMarkerKind.driver ||
        marker.kind == MapMarkerKind.nearbyDriver;
    return Marker(
      markerId: MarkerId(marker.id),
      position: _latLng(marker.position),
      icon: BitmapDescriptor.defaultMarkerWithHue(hue),
      rotation: isVehicle ? marker.rotation : 0,
      flat: isVehicle,
      infoWindow: marker.label == null
          ? InfoWindow.noText
          : InfoWindow(title: marker.label),
    );
  }

  @override
  Widget build(BuildContext context) {
    final routeColor = Theme.of(context).colorScheme.primary;
    return GoogleMap(
      initialCameraPosition: _initialPosition(widget.camera),
      onMapCreated: (controller) {
        _controller = controller;
        unawaited(_moveCamera());
      },
      markers: widget.markers.map(_toMarker).toSet(),
      polylines: {
        for (final line in widget.polylines)
          Polyline(
            polylineId: PolylineId(line.id),
            points: line.points.map(_latLng).toList(),
            color: routeColor,
            width: 5,
            startCap: Cap.roundCap,
            endCap: Cap.roundCap,
            jointType: JointType.round,
          ),
      },
      myLocationButtonEnabled: false,
      zoomControlsEnabled: false,
      mapToolbarEnabled: false,
      compassEnabled: false,
      scrollGesturesEnabled: widget.interactive,
      zoomGesturesEnabled: widget.interactive,
      rotateGesturesEnabled: widget.interactive,
      tiltGesturesEnabled: false,
    );
  }
}
