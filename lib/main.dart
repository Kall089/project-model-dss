import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/config/map_config.dart';
import 'core/theme/app_theme.dart';
import 'screens/main_shell.dart';
import 'state/dss_controller.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  if (MapConfig.envGoogleMapsApiKey.trim().isNotEmpty) {
    MapConfig.setGoogleMapsApiKey(MapConfig.envGoogleMapsApiKey);
  }
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key, this.loadController});

  final Future<DssController> Function()? loadController;

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late Future<DssController> _loading =
      (widget.loadController ?? DssController.load)();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<DssController>(
      future: _loading,
      builder: (context, snapshot) {
        final app = MaterialApp(
          title: 'Sampah Jatinangor — DSS AHP-TOPSIS',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          home: snapshot.hasData
              ? const MainShell()
              : Scaffold(
                  body: Center(
                    child: snapshot.hasError
                        ? Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text('Data TPS belum bisa dibuka.'),
                              TextButton(
                                onPressed: () {
                                  setState(() {
                                    _loading = (widget.loadController ??
                                        DssController.load)();
                                  });
                                },
                                child: const Text('Coba lagi'),
                              ),
                            ],
                          )
                        : const CircularProgressIndicator(),
                  ),
                ),
        );
        if (!snapshot.hasData) return app;
        return ChangeNotifierProvider(
          create: (_) => snapshot.requireData,
          child: app,
        );
      },
    );
  }
}
