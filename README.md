# flutter_location_button

Android-only Flutter plugin for Google Play location-permission compliance:

- **Approximate location** — request `ACCESS_COARSE_LOCATION` on its own, so
  features that only need a rough position never ask for precise location.
  (`permission_handler`'s `Permission.locationWhenInUse` always requests fine
  + coarse together.)
- **System Location Button** — embeds
  [`androidx.core.locationbutton.LocationButton`](https://developer.android.com/guide/topics/permissions/private-alternatives/location-button)
  as a Flutter widget. On Android 17+ the system renders the button and a tap
  grants session-scoped precise location without a permission dialog; on
  older versions the library renders a matching local button and requests the
  standard permissions.

Other platforms are no-ops: `FlutterLocationButton.isSupported` is `false` and
the API returns `null`, so callers keep their existing flow.

## Install

```yaml
dependencies:
  flutter_location_button:
    git:
      url: https://github.com/KeeganDC/flutter_location_button.git
      ref: v0.1.0
```

The consuming Android app must use **`compileSdk = 37`** (required by the
`locationbutton` AAR). The plugin manifest merges in `ACCESS_COARSE_LOCATION`
and `android.permission.USE_LOCATION_BUTTON`; declare
`ACCESS_FINE_LOCATION` in your app only if a feature needs precise location
outside the button.

## Usage

```dart
import 'package:flutter_location_button/flutter_location_button.dart';

// Approximate location only.
final status =
    await FlutterLocationButton.requestApproximateLocationPermission();
if (status?.isGranted ?? false) { /* fetch a low-accuracy location */ }

// What is granted right now?
final access = await FlutterLocationButton.checkLocationPermission();
// LocationAccess.precise | approximate | denied

// Compact (icon-only) system Location Button for precise "locate me".
if (FlutterLocationButton.isSupported)
  SystemLocationButton(
    size: const Size.square(40),
    backgroundColor: const Color(0x00000000),
    iconTint: const Color(0xFF1A1A1A),
    semanticLabel: 'Use my location',
    onResult: (result) {
      if (result.access == LocationAccess.precise) { /* locate */ }
    },
  );
```

The system may enforce minimum contrast and size on the rendered button, so
the icon can look slightly different from a custom Flutter icon.

## Example

```sh
cd example && flutter run
```

## License

MIT
