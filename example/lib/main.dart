import 'package:flutter/widgets.dart';
import 'package:flutter_location_button/flutter_location_button.dart';

void main() => runApp(const ExampleApp());

class ExampleApp extends StatefulWidget {
  const ExampleApp({super.key});

  @override
  State<ExampleApp> createState() => _ExampleAppState();
}

class _ExampleAppState extends State<ExampleApp> {
  String _status = 'Unknown';

  Future<void> _check() async {
    final access = await FlutterLocationButton.checkLocationPermission();
    setState(
      () => _status = 'Current access: ${access?.name ?? 'unsupported'}',
    );
  }

  Future<void> _requestApproximate() async {
    final result =
        await FlutterLocationButton.requestApproximateLocationPermission();
    setState(
      () => _status = 'Approximate request: ${result?.name ?? 'unsupported'}',
    );
  }

  Widget _action(String label, VoidCallback onTap) => GestureDetector(
    onTap: onTap,
    child: Container(
      margin: const EdgeInsets.all(8),
      padding: const EdgeInsets.all(12),
      color: const Color(0xFF1565C0),
      child: Text(label, style: const TextStyle(color: Color(0xFFFFFFFF))),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return WidgetsApp(
      color: const Color(0xFF1565C0),
      builder: (context, _) => ColoredBox(
        color: const Color(0xFFFFFFFF),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_status, style: const TextStyle(color: Color(0xFF000000))),
              _action('Check permission', _check),
              _action('Request approximate location', _requestApproximate),
              if (FlutterLocationButton.isSupported)
                SystemLocationButton(
                  semanticLabel: 'Use precise location',
                  onResult: (result) => setState(
                    () => _status =
                        'System button: granted=${result.granted}, '
                        'access=${result.access.name}',
                  ),
                  onError: (error) => setState(() => _status = 'Error: $error'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
