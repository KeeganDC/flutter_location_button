import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'location_access.dart';

/// Label shown next to the system Location Button icon.
///
/// Values match `androidx.core.locationbutton.LocationButton.TEXT_TYPE_*`.
enum SystemLocationButtonText {
  /// Icon-only (compact) button.
  none(0),
  preciseLocation(1),
  usePreciseLocation(2),
  sharePreciseLocation(3),
  nearMyPreciseLocation(4),
  nearYourPreciseLocation(5);

  const SystemLocationButtonText(this.value);

  final int value;
}

/// Result delivered after the user taps a [SystemLocationButton].
@immutable
class SystemLocationButtonResult {
  const SystemLocationButtonResult({
    required this.granted,
    required this.access,
  });

  /// Whether location access is available after the tap.
  final bool granted;

  /// The location permission held after the tap.
  final LocationAccess access;
}

/// The Android system Location Button
/// (`androidx.core.locationbutton.LocationButton`).
///
/// On Android 17+ the system renders the button and a tap grants
/// session-scoped precise location without a permission dialog. On earlier
/// Android versions the library renders a matching local button and the plugin
/// requests the standard location permissions.
///
/// Only Android is supported; check `FlutterLocationButton.isSupported`
/// before building it.
class SystemLocationButton extends StatefulWidget {
  const SystemLocationButton({
    super.key,
    required this.onResult,
    this.onError,
    this.text = SystemLocationButtonText.none,
    this.size = const Size.square(48),
    this.backgroundColor,
    this.iconTint,
    this.textColor,
    this.strokeColor,
    this.strokeWidth,
    this.cornerRadius,
    this.pressedCornerRadius,
    this.semanticLabel,
  });

  /// Called after each tap once the permission outcome is known.
  final ValueChanged<SystemLocationButtonResult> onResult;

  /// Called when the native button reports an error.
  final ValueChanged<String>? onError;

  /// Text shown with the icon. [SystemLocationButtonText.none] is icon-only.
  final SystemLocationButtonText text;

  /// Size of the platform view.
  final Size size;

  final Color? backgroundColor;
  final Color? iconTint;
  final Color? textColor;
  final Color? strokeColor;

  /// Stroke width in logical pixels.
  final double? strokeWidth;

  /// Corner radius in logical pixels.
  final double? cornerRadius;

  /// Pressed-state corner radius in logical pixels.
  final double? pressedCornerRadius;

  /// Accessibility label passed to the native view.
  final String? semanticLabel;

  static const String viewType =
      'io.github.keegandc/flutter_location_button/system_button';

  @override
  State<SystemLocationButton> createState() => _SystemLocationButtonState();
}

class _SystemLocationButtonState extends State<SystemLocationButton> {
  MethodChannel? _channel;

  @visibleForTesting
  Map<String, Object?> get creationParams => <String, Object?>{
    'textType': widget.text.value,
    if (widget.backgroundColor != null)
      'backgroundColor': widget.backgroundColor!.toARGB32(),
    if (widget.iconTint != null) 'iconTint': widget.iconTint!.toARGB32(),
    if (widget.textColor != null) 'textColor': widget.textColor!.toARGB32(),
    if (widget.strokeColor != null)
      'strokeColor': widget.strokeColor!.toARGB32(),
    if (widget.strokeWidth != null) 'strokeWidth': widget.strokeWidth,
    if (widget.cornerRadius != null) 'cornerRadius': widget.cornerRadius,
    if (widget.pressedCornerRadius != null)
      'pressedCornerRadius': widget.pressedCornerRadius,
    if (widget.semanticLabel != null)
      'contentDescription': widget.semanticLabel,
  };

  void _onPlatformViewCreated(int id) {
    _channel = MethodChannel('${SystemLocationButton.viewType}_$id')
      ..setMethodCallHandler(_handle);
  }

  Future<void> _handle(MethodCall call) async {
    switch (call.method) {
      case 'onPermissionResult':
        final args = Map<Object?, Object?>.from(call.arguments as Map);
        widget.onResult(
          SystemLocationButtonResult(
            granted: args['granted'] == true,
            access: LocationAccess.parse(args['access']),
          ),
        );
      case 'onError':
        widget.onError?.call(call.arguments?.toString() ?? 'unknown');
    }
  }

  @override
  void dispose() {
    _channel?.setMethodCallHandler(null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: widget.semanticLabel,
      button: true,
      child: SizedBox.fromSize(
        size: widget.size,
        child: PlatformViewLink(
          viewType: SystemLocationButton.viewType,
          surfaceFactory: (context, controller) => AndroidViewSurface(
            controller: controller as AndroidViewController,
            gestureRecognizers: const <Factory<OneSequenceGestureRecognizer>>{},
            hitTestBehavior: PlatformViewHitTestBehavior.opaque,
          ),
          onCreatePlatformView: (params) {
            final controller = PlatformViewsService.initExpensiveAndroidView(
              id: params.id,
              viewType: SystemLocationButton.viewType,
              layoutDirection:
                  Directionality.maybeOf(context) ?? TextDirection.ltr,
              creationParams: creationParams,
              creationParamsCodec: const StandardMessageCodec(),
              onFocus: () => params.onFocusChanged(true),
            );
            controller
              ..addOnPlatformViewCreatedListener(params.onPlatformViewCreated)
              ..addOnPlatformViewCreatedListener(_onPlatformViewCreated)
              ..create();
            return controller;
          },
        ),
      ),
    );
  }
}
