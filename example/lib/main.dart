import 'package:flutter/material.dart';
import 'package:galli_maps_kit/galli_maps_kit.dart';
import 'package:url_launcher/url_launcher.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await GalliMapsKit.initialize(accessToken: 'YOUR_ACCESS_TOKEN');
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
      home: const DeepLinkScreen(),
    );
  }
}

class DeepLinkScreen extends StatefulWidget {
  const DeepLinkScreen({super.key});

  @override
  State<DeepLinkScreen> createState() => _DeepLinkScreenState();
}

class _DeepLinkScreenState extends State<DeepLinkScreen> {
  static const double _lat = 27.7172;
  static const double _lng = 85.3240;

  final _nameController = TextEditingController(text: 'Thamel, Kathmandu');

  bool _loading = false;
  String? _url;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _generateLink() async {
    setState(() {
      _loading = true;
      _url = null;
      _error = null;
    });

    try {
      final url = await GalliAppLink.generate(
        latitude: _lat,
        longitude: _lng,
        name: _nameController.text,
      );
      setState(() {
        _url = url;
        _loading = false;
      });
    } on GalliException catch (e) {
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Deep Links')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Location name',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Coordinates: $_lat, $_lng',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _loading ? null : _generateLink,
              child: const Text('Generate Link'),
            ),
            const SizedBox(height: 24),
            if (_loading) const Center(child: CircularProgressIndicator()),
            if (_error != null)
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            if (_url != null) ...[
              Text(
                'Generated URL',
                style: Theme.of(context).textTheme.labelMedium,
              ),
              const SizedBox(height: 8),
              SelectableText(_url!),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: () async {
                  if (_url == null) return;
                  final uri = Uri.parse(_url!);
                  try {
                    await launchUrl(
                      uri,
                      mode: LaunchMode
                          .externalApplication, // opens in browser/app
                    );
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Could not open URL: $e')),
                      );
                    }
                  }
                },
                child: const Text('Open in GalliMaps'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
