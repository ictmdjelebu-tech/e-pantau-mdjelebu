// Geo Location Service - Location services with mock detection

import 'dart:convert';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

class LocationData {
  final double latitude;
  final double longitude;
  final String address;
  final bool isMocked;
  final DateTime timestamp;
  final double? accuracy;
  final double? altitude;

  LocationData({
    required this.latitude,
    required this.longitude,
    required this.address,
    required this.isMocked,
    required this.timestamp,
    this.accuracy,
    this.altitude,
  });

  @override
  String toString() {
    return 'LocationData(lat: $latitude, lng: $longitude, address: $address, mocked: $isMocked)';
  }
}

class GeoLocationService {
  // Check if location services are enabled
  Future<bool> isLocationServiceEnabled() async {
    return await Geolocator.isLocationServiceEnabled();
  }

  // Check location permission
  Future<LocationPermission> checkPermission() async {
    return await Geolocator.checkPermission();
  }

  // Request location permission
  Future<LocationPermission> requestPermission() async {
    return await Geolocator.requestPermission();
  }

  // Check and request permissions
  Future<bool> ensurePermissions() async {
    bool serviceEnabled = await isLocationServiceEnabled();
    if (!serviceEnabled) {
      return false;
    }

    LocationPermission permission = await checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await requestPermission();
      if (permission == LocationPermission.denied) {
        return false;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      return false;
    }

    return true;
  }

  // Get current position with mock detection
  Future<LocationData?> getCurrentPosition() async {
    try {
      // Check permissions first
      final hasPermission = await ensurePermissions();
      if (!hasPermission) {
        throw Exception('Location permission denied');
      }

      // Force high-accuracy with timeout to avoid stale cached locations on web
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      ).timeout(const Duration(seconds: 15));

      // Check if location is mocked
      final isMocked = position.isMocked;

      // Get address from coordinates
      String address = await _getAddressFromCoordinates(
        position.latitude,
        position.longitude,
      );

      return LocationData(
        latitude: position.latitude,
        longitude: position.longitude,
        address: address,
        isMocked: isMocked,
        timestamp: DateTime.now(),
        accuracy: position.accuracy,
        altitude: position.altitude,
      );
    } catch (e) {
      throw Exception('Failed to get location: $e');
    }
  }

  // Get address from coordinates using Nominatim (works on web + mobile)
  Future<String> _getAddressFromCoordinates(double lat, double lng) async {
    try {
      final uri = Uri.parse(
        'https://nominatim.openstreetmap.org/reverse?lat=$lat&lon=$lng&format=json',
      );
      final response = await http.get(uri, headers: {
        'Accept': 'application/json',
        'User-Agent': 'e-PANTAU-MDJ/3.0',
      });
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final address = data['address'] as Map<String, dynamic>?;
        if (address != null) {
          final parts = <String>[
            if ((address['road'] as String?)?.isNotEmpty == true) address['road'] as String,
            if ((address['suburb'] as String?)?.isNotEmpty == true) address['suburb'] as String,
            if ((address['city'] as String?)?.isNotEmpty == true)
              address['city'] as String
            else if ((address['town'] as String?)?.isNotEmpty == true)
              address['town'] as String
            else if ((address['village'] as String?)?.isNotEmpty == true)
              address['village'] as String,
            if ((address['state'] as String?)?.isNotEmpty == true) address['state'] as String,
          ];
          if (parts.isNotEmpty) return parts.join(', ');
        }
        final displayName = data['display_name'] as String?;
        if (displayName != null && displayName.isNotEmpty) return displayName;
      }
      return '$lat, $lng';
    } catch (e) {
      return '$lat, $lng';
    }
  }

  // Stream of position updates
  Stream<LocationData> getPositionStream({
    LocationAccuracy accuracy = LocationAccuracy.high,
    int distanceFilter = 10, // meters
  }) {
    return Geolocator.getPositionStream(
      locationSettings: LocationSettings(
        accuracy: accuracy,
        distanceFilter: distanceFilter,
      ),
    ).asyncMap((position) async {
      final address = await _getAddressFromCoordinates(
        position.latitude,
        position.longitude,
      );

      return LocationData(
        latitude: position.latitude,
        longitude: position.longitude,
        address: address,
        isMocked: position.isMocked,
        timestamp: DateTime.now(),
        accuracy: position.accuracy,
        altitude: position.altitude,
      );
    });
  }

  // Get last known position
  Future<LocationData?> getLastKnownPosition() async {
    try {
      final position = await Geolocator.getLastKnownPosition();
      if (position == null) return null;

      final address = await _getAddressFromCoordinates(
        position.latitude,
        position.longitude,
      );

      return LocationData(
        latitude: position.latitude,
        longitude: position.longitude,
        address: address,
        isMocked: position.isMocked,
        timestamp: DateTime.now(),
        accuracy: position.accuracy,
        altitude: position.altitude,
      );
    } catch (e) {
      return null;
    }
  }

  // Calculate distance between two points
  double calculateDistance(
    double startLatitude,
    double startLongitude,
    double endLatitude,
    double endLongitude,
  ) {
    return Geolocator.distanceBetween(
      startLatitude,
      startLongitude,
      endLatitude,
      endLongitude,
    );
  }

  // Check if within radius
  bool isWithinRadius(
    double centerLat,
    double centerLng,
    double pointLat,
    double pointLng,
    double radiusMeters,
  ) {
    final distance = calculateDistance(centerLat, centerLng, pointLat, pointLng);
    return distance <= radiusMeters;
  }

  // Open location settings
  Future<bool> openLocationSettings() async {
    return await Geolocator.openLocationSettings();
  }

  // Open app settings
  Future<bool> openAppSettings() async {
    return await Geolocator.openAppSettings();
  }
}
