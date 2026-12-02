/// Location permission currently held by the app.
enum LocationAccess {
  /// `ACCESS_FINE_LOCATION` is granted.
  precise,

  /// Only `ACCESS_COARSE_LOCATION` is granted.
  approximate,

  /// No location permission is granted.
  denied;

  /// Whether any location permission is granted.
  bool get isGranted => this != denied;

  static LocationAccess parse(Object? value) => switch (value) {
    'precise' => precise,
    'approximate' => approximate,
    _ => denied,
  };
}

/// Outcome of an approximate-location permission request.
enum ApproximateLocationPermissionStatus {
  /// Approximate (or precise) location is granted.
  granted,

  /// The user denied the request; it can be asked again.
  denied,

  /// The user denied the request and Android will not show it again.
  permanentlyDenied;

  bool get isGranted => this == granted;

  static ApproximateLocationPermissionStatus parse(Object? value) =>
      switch (value) {
        'granted' => granted,
        'permanentlyDenied' => permanentlyDenied,
        _ => denied,
      };
}
