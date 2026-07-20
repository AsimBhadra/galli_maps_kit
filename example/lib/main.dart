import 'package:flutter/material.dart';
import 'package:galli_maps_kit/galli_maps_kit.dart';
import 'package:galli_maps_kit_example/pages/home_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await GalliMapsKit.initialize(accessToken: 'YOUR_GALLI_MAPS_ACCESS_TOKEN');
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'GalliMaps Kit Example',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1A73E8)),
        useMaterial3: true,
      ),
      home: const HomePage(),
    );
  }
}
