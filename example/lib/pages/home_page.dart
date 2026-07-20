import 'package:flutter/material.dart';
import 'package:galli_maps_kit_example/pages/app_link_page.dart';
import 'package:galli_maps_kit_example/pages/location_preview_page.dart';

/// Landing page listing each galli_maps_kit feature demo.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('GalliMaps Kit Example')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _FeatureTile(
            icon: Icons.link,
            title: 'App Link',
            subtitle: 'Generate a shareable deep-link into the GalliMaps app.',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const AppLinkPage()),
            ),
          ),
          const SizedBox(height: 12),
          _FeatureTile(
            icon: Icons.map_outlined,
            title: 'Location Preview',
            subtitle:
                'Push a full-screen native preview of a map point with '
                'Directions/Share.',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const LocationPreviewPage(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FeatureTile extends StatelessWidget {
  const _FeatureTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Icon(icon),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
