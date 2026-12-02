import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_location_button/flutter_location_button.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final calls = <String>[];

  void mockChannel(Object? Function(MethodCall call) handler) {
    messenger.setMockMethodCallHandler(FlutterLocationButton.channel, (
      call,
    ) async {
      calls.add(call.method);
      return handler(call);
    });
  }

  setUp(calls.clear);
  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    messenger.setMockMethodCallHandler(FlutterLocationButton.channel, null);
  });

  group('on Android', () {
    setUp(() => debugDefaultTargetPlatformOverride = TargetPlatform.android);

    for (final (raw, expected) in [
      ('precise', LocationAccess.precise),
      ('approximate', LocationAccess.approximate),
      ('denied', LocationAccess.denied),
    ]) {
      test('checkLocationPermission maps $raw', () async {
        mockChannel((_) => raw);
        expect(await FlutterLocationButton.checkLocationPermission(), expected);
        expect(calls, ['checkLocationPermission']);
      });
    }

    for (final (raw, expected) in [
      ('granted', ApproximateLocationPermissionStatus.granted),
      ('denied', ApproximateLocationPermissionStatus.denied),
      (
        'permanentlyDenied',
        ApproximateLocationPermissionStatus.permanentlyDenied,
      ),
    ]) {
      test('requestApproximateLocationPermission maps $raw', () async {
        mockChannel((_) => raw);
        expect(
          await FlutterLocationButton.requestApproximateLocationPermission(),
          expected,
        );
        expect(calls, ['requestApproximateLocationPermission']);
      });
    }
  });

  test('returns null without calling native code off Android', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    mockChannel((_) => 'granted');

    expect(FlutterLocationButton.isSupported, isFalse);
    expect(await FlutterLocationButton.checkLocationPermission(), isNull);
    expect(
      await FlutterLocationButton.requestApproximateLocationPermission(),
      isNull,
    );
    expect(calls, isEmpty);
  });

  testWidgets('SystemLocationButton forwards native results and errors', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    final results = <SystemLocationButtonResult>[];
    final errors = <String>[];
    Map<Object?, Object?>? creationParams;
    messenger.setMockMethodCallHandler(SystemChannels.platform_views, (
      call,
    ) async {
      if (call.method == 'create') {
        final args = call.arguments as Map;
        creationParams =
            const StandardMessageCodec().decodeMessage(
                  ByteData.sublistView(args['params'] as Uint8List),
                )
                as Map<Object?, Object?>;
        return null;
      }
      return null;
    });

    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: SystemLocationButton(
            onResult: results.add,
            onError: errors.add,
            iconTint: const Color(0xFF112233),
            cornerRadius: 12,
          ),
        ),
      ),
    );
    await tester.pump();

    expect(creationParams, {
      'textType': 0,
      'iconTint': 0xFF112233,
      'cornerRadius': 12.0,
    });

    const codec = StandardMethodCodec();
    const viewChannel = '${SystemLocationButton.viewType}_0';
    await messenger.handlePlatformMessage(
      viewChannel,
      codec.encodeMethodCall(
        const MethodCall('onPermissionResult', {
          'granted': true,
          'access': 'precise',
        }),
      ),
      (_) {},
    );
    await messenger.handlePlatformMessage(
      viewChannel,
      codec.encodeMethodCall(const MethodCall('onError', 'boom')),
      (_) {},
    );

    expect(results.single.granted, isTrue);
    expect(results.single.access, LocationAccess.precise);
    expect(errors, ['boom']);

    await tester.pumpWidget(const SizedBox());
    messenger.setMockMethodCallHandler(SystemChannels.platform_views, null);
    debugDefaultTargetPlatformOverride = null;
  });
}
