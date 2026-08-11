import 'package:flutter/material.dart';
import 'package:galli_maps_kit/galli_maps_kit.dart';

/// Demonstrates [GalliLocationPreview.open]: push a full-screen, native
/// preview of a single map point with Directions/Share hand-off into the
/// GalliMaps app.
class LocationPreviewPage extends StatefulWidget {
  const LocationPreviewPage({super.key});

  @override
  State<LocationPreviewPage> createState() => _LocationPreviewPageState();
}

class _LocationPreviewPageState extends State<LocationPreviewPage> {
  final _latController = TextEditingController(text: '27.7172');
  final _lngController = TextEditingController(text: '85.3240');
  final _nameController = TextEditingController(text: 'Thamel, Kathmandu');
  final _addressController = TextEditingController();
  final _markerUrlController = TextEditingController();

  bool _loading = false;
  String? _error;
  bool _showAppBar = false;
  bool _showAppBarTitle = true;
  bool _showGalliBranding = true;
  bool _multiMarker = false;
  bool _customButtonStyle = false;
  double _markerSize = 44;
  Color _titleColor = const Color(0xFF212121);

  static const _titleColorOptions = <Color>[
    Color(0xFF212121),
    Color(0xFFEE6621),
    Color(0xFF1A73E8),
    Color(0xFF2E7D32),
  ];

  /// A handful of Kathmandu-area points for the multi-marker demo. Some
  /// carry a name/address already (skipping reverse geocoding entirely);
  /// others are left blank to exercise lazy per-marker reverse geocoding
  /// when tapped.
  static const _demoMarkers = <GalliLocationMarker>[
    GalliLocationMarker(
      latitude: 27.7172,
      longitude: 85.3240,
      name: 'Thamel, Kathmandu',
      address: 'Kathmandu-26, Kathmandu, Bagmati',
    ),
    GalliLocationMarker(latitude: 27.7100, longitude: 85.3050),
    GalliLocationMarker(latitude: 27.6950, longitude: 85.3350),
    GalliLocationMarker(
      latitude: 27.6710,
      longitude: 85.4298,
      name: 'Bhaktapur Durbar Square',
    ),
  ];

  static final _customDirectionsButtonStyle = FilledButton.styleFrom(
    backgroundColor: const Color(0xFF1A73E8),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
  );

  static final _customShareButtonStyle = OutlinedButton.styleFrom(
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    side: const BorderSide(color: Color(0xFF1A73E8), width: 1.5),
  );

  @override
  void dispose() {
    _latController.dispose();
    _lngController.dispose();
    _nameController.dispose();
    _addressController.dispose();
    _markerUrlController.dispose();
    super.dispose();
  }

  Future<void> _openPreview() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final markerImageUrl = _markerUrlController.text.trim().isEmpty
          ? null
          : _markerUrlController.text.trim();
      final directionsButtonStyle = _customButtonStyle
          ? _customDirectionsButtonStyle
          : null;
      final shareButtonStyle = _customButtonStyle
          ? _customShareButtonStyle
          : null;

      if (_multiMarker) {
        await GalliLocationPreview.openMultiple(
          context,
          markers: _demoMarkers,
          markerImageUrl: markerImageUrl,
          showAppBar: _showAppBar,
          showAppBarTitle: _showAppBarTitle,
          showGalliBranding: _showGalliBranding,
          markerSize: _markerSize,
          titleColor: _titleColor,
          directionsButtonStyle: directionsButtonStyle,
          shareButtonStyle: shareButtonStyle,
        );
        return;
      }

      final lat = double.tryParse(_latController.text.trim());
      final lng = double.tryParse(_lngController.text.trim());
      if (lat == null || lng == null) {
        setState(() => _error = 'Enter valid numeric latitude/longitude.');
        return;
      }

      await GalliLocationPreview.open(
        context,
        latitude: lat,
        longitude: lng,
        name: _nameController.text.trim().isEmpty
            ? null
            : _nameController.text.trim(),
        address: _addressController.text.trim().isEmpty
            ? null
            : _addressController.text.trim(),
        markerImageUrl: markerImageUrl,
        showAppBar: _showAppBar,
        showAppBarTitle: _showAppBarTitle,
        showGalliBranding: _showGalliBranding,
        markerSize: _markerSize,
        titleColor: _titleColor,
        directionsButtonStyle: directionsButtonStyle,
        shareButtonStyle: shareButtonStyle,
      );
    } on GalliException catch (e) {
      setState(() => _error = e.message);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Location Preview')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Multi-marker demo'),
                subtitle: const Text(
                  'Opens 4 preset Kathmandu-area markers via openMultiple()',
                ),
                value: _multiMarker,
                onChanged: (value) => setState(() => _multiMarker = value),
              ),
              const SizedBox(height: 8),
              IgnorePointer(
                ignoring: _multiMarker,
                child: Opacity(
                  opacity: _multiMarker ? 0.4 : 1,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _latController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                    signed: true,
                                  ),
                              decoration: const InputDecoration(
                                labelText: 'Latitude',
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextField(
                              controller: _lngController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                    signed: true,
                                  ),
                              decoration: const InputDecoration(
                                labelText: 'Longitude',
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _nameController,
                        decoration: const InputDecoration(
                          labelText: 'Name (optional)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _addressController,
                        decoration: const InputDecoration(
                          labelText: 'Address (optional)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _markerUrlController,
                decoration: const InputDecoration(
                  labelText: 'Marker image URL (optional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Leave name/address blank to see them resolved automatically '
                'via reverse geocoding.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Show app bar'),
                value: _showAppBar,
                onChanged: (value) => setState(() => _showAppBar = value),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Show app bar title'),
                value: _showAppBarTitle,
                onChanged: _showAppBar
                    ? (value) => setState(() => _showAppBarTitle = value)
                    : null,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Show GalliMaps branding'),
                value: _showGalliBranding,
                onChanged: (value) =>
                    setState(() => _showGalliBranding = value),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Custom button style'),
                subtitle: const Text(
                  'Overrides Directions/Share button color and shape',
                ),
                value: _customButtonStyle,
                onChanged: (value) =>
                    setState(() => _customButtonStyle = value),
              ),
              Row(
                children: [
                  Text(
                    'Marker size: ${_markerSize.round()}',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  Expanded(
                    child: Slider(
                      min: 24,
                      max: 96,
                      divisions: 72,
                      value: _markerSize,
                      onChanged: (value) => setState(() => _markerSize = value),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'Marker title color',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 12,
                children: [
                  for (final color in _titleColorOptions)
                    InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => setState(() => _titleColor = color),
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: _titleColor == color
                                ? Theme.of(context).colorScheme.primary
                                : Colors.transparent,
                            width: 3,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _loading ? null : _openPreview,
                icon: const Icon(Icons.map_outlined),
                label: const Text('Open Preview'),
              ),
              const SizedBox(height: 24),
              if (_loading) const Center(child: CircularProgressIndicator()),
              if (_error != null)
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
