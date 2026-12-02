import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'location_access.dart';

/// Android-only location permission API.
///
/// Every call returns a "not supported" value on other platforms so callers
/// can fall back to their existing permission flow.
class FlutterLocationButton {
  FlutterLocationButton._();

  @visibleForTesting
  static const MethodChannel channel = MethodChannel(
    'io.github.keegandc/flutter_location_button',
  );

  /// Whether this plugin is implemented on the current platform.
  static bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Returns the location permission currently held by the app.
  ///
  /// Returns `null` when [isSupported] is false.
  static Future<LocationAccess?> checkLocationPermission() async {
    if (!isSupported) return null;
    final value = await channel.invokeMethod<String>('checkLocationPermission');
    return LocationAccess.parse(value);
  }

  /// Requests `ACCESS_COARSE_LOCATION` only, so Android shows the
  /// approximate-location permission dialog.
  ///
  /// Returns `null` when [isSupported] is false.
  static Future<ApproximateLocationPermissionStatus?>
  requestApproximateLocationPermission() async {
    if (!isSupported) return null;
    final value = await channel.invokeMethod<String>(
      'requestApproximateLocationPermission',
    );
    return ApproximateLocationPermissionStatus.parse(value);
  }
}
