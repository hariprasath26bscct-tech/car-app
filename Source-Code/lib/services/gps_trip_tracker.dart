import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

class GpsTripTracker {
  StreamSubscription<Position>? _subscription;
  Position? _previousPosition;
  double _distanceMeters = 0;

  bool get isTracking => _subscription != null;
  double get distanceKm => _distanceMeters / 1000;

  Future<String?> start({
    required ValueChanged<double> onDistanceChanged,
    required ValueChanged<String> onStatusChanged,
    required ValueChanged<Object> onError,
  }) async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return 'Turn on phone location services to start GPS tracking.';
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      return 'Location permission is needed to measure trip distance.';
    }
    if (permission == LocationPermission.deniedForever) {
      return 'Allow location access in phone settings to use the live trip meter.';
    }

    await stop();
    _previousPosition = null;
    _distanceMeters = 0;
    onDistanceChanged(0);
    onStatusChanged('Waiting for an accurate GPS signal…');

    _subscription =
        Geolocator.getPositionStream(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            distanceFilter: 5,
          ),
        ).listen(
          (position) {
            if (position.accuracy > 50) {
              onStatusChanged('Improving GPS accuracy…');
              return;
            }
            final previous = _previousPosition;
            _previousPosition = position;
            if (previous == null) {
              onStatusChanged('GPS tracking');
              return;
            }
            _distanceMeters += Geolocator.distanceBetween(
              previous.latitude,
              previous.longitude,
              position.latitude,
              position.longitude,
            );
            onDistanceChanged(distanceKm);
            onStatusChanged('GPS tracking');
          },
          onError: (Object error) {
            _subscription = null;
            onError(error);
          },
        );
    return null;
  }

  Future<void> stop() async {
    final subscription = _subscription;
    _subscription = null;
    _previousPosition = null;
    await subscription?.cancel();
  }
}
