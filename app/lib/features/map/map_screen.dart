import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'map_controller.dart';
import '../parcel/parcel_card.dart';
import '../parcel/parcel_select_sheet.dart';

class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  MaplibreMapController? _mapController;

  @override
  Widget build(BuildContext context) {
    final mapState = ref.watch(mapControllerProvider);

    return Scaffold(
      body: Stack(
        children: [
          // ── Mapa ──────────────────────────────────────────
          MaplibreMap(
            styleString: _mapStyle,
            initialCameraPosition: const CameraPosition(
              target: LatLng(49.8175, 15.4730), // střed ČR
              zoom: 7.0,
            ),
            onMapCreated: (controller) {
              _mapController = controller;
              ref.read(mapControllerProvider.notifier).setMapController(controller);
            },
            myLocationEnabled: true,
            myLocationTrackingMode: MyLocationTrackingMode.none,
          ),

          // ── GPS tlačítko (vpravo dole) ───────────────────
          Positioned(
            right: 16,
            bottom: 120,
            child: _GpsButton(
              isLoading: mapState.isLoading,
              onPressed: () => ref.read(mapControllerProvider.notifier).locateUser(),
            ),
          ),

          // ── Chybová hláška ────────────────────────────────
          if (mapState.error != null)
            Positioned(
              bottom: 180,
              left: 16,
              right: 16,
              child: _ErrorBanner(message: mapState.error!),
            ),
        ],
      ),

      // ── Bottom sheet: výběr parcely nebo detail ──────────
      bottomSheet: switch (mapState.response) {
        null => null,
        SingleParcelaState(:final parcela) => ParcelCard(
            parcela: parcela,
            onClose: () => ref.read(mapControllerProvider.notifier).clearResult(),
          ),
        BoundaryState(:final parcely) => ParcelSelectSheet(
            parcely: parcely,
            onSelect: (p) => ref.read(mapControllerProvider.notifier).selectParcela(p),
            onClose: () => ref.read(mapControllerProvider.notifier).clearResult(),
          ),
        NotFoundState() => _NotFoundSheet(
            onClose: () => ref.read(mapControllerProvider.notifier).clearResult(),
          ),
      },
    );
  }
}

// ============================================================
// Sub-widgety
// ============================================================

class _GpsButton extends StatelessWidget {
  const _GpsButton({required this.isLoading, required this.onPressed});

  final bool isLoading;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton.extended(
      onPressed: isLoading ? null : onPressed,
      icon: isLoading
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.my_location),
      label: Text(isLoading ? 'Zjišťuji…' : 'Kde stojím?'),
      backgroundColor: Theme.of(context).colorScheme.primary,
      foregroundColor: Theme.of(context).colorScheme.onPrimary,
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Material(
      borderRadius: BorderRadius.circular(12),
      color: Theme.of(context).colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Icon(Icons.warning_amber, color: Theme.of(context).colorScheme.error),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: TextStyle(color: Theme.of(context).colorScheme.onErrorContainer),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotFoundSheet extends StatelessWidget {
  const _NotFoundSheet({required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.search_off, size: 48, color: Colors.grey),
          const SizedBox(height: 12),
          const Text('Na této poloze nebyla nalezena žádná parcela.'),
          const SizedBox(height: 16),
          FilledButton(onPressed: onClose, child: const Text('Zavřít')),
        ],
      ),
    );
  }
}

// WMTS podkladová mapa ČÚZK – ortofoto (živě, bez registrace)
// Alternativa: OpenStreetMap styl pro vývoj
const _mapStyle = '''
{
  "version": 8,
  "name": "OSM Basic",
  "sources": {
    "osm": {
      "type": "raster",
      "tiles": ["https://tile.openstreetmap.org/{z}/{x}/{y}.png"],
      "tileSize": 256,
      "attribution": "© OpenStreetMap contributors"
    }
  },
  "layers": [
    {
      "id": "osm",
      "type": "raster",
      "source": "osm"
    }
  ]
}
''';
