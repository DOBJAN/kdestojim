import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../../core/api/parcels_api.dart';
import '../../core/models/parcela.dart';

part 'map_controller.g.dart';

// ============================================================
// State
// ============================================================

sealed class ParcelaResult {
  const ParcelaResult();
}

class SingleParcelaState extends ParcelaResult {
  const SingleParcelaState(this.parcela);
  final Parcela parcela;
}

class BoundaryState extends ParcelaResult {
  const BoundaryState(this.parcely);
  final List<Parcela> parcely;
}

class NotFoundState extends ParcelaResult {
  const NotFoundState();
}

class MapState {
  const MapState({
    this.isLoading = false,
    this.response,
    this.error,
    this.userPosition,
  });

  final bool isLoading;
  final ParcelaResult? response;
  final String? error;
  final LatLng? userPosition;

  MapState copyWith({
    bool? isLoading,
    ParcelaResult? response,
    String? error,
    LatLng? userPosition,
    bool clearResponse = false,
    bool clearError = false,
  }) {
    return MapState(
      isLoading: isLoading ?? this.isLoading,
      response: clearResponse ? null : (response ?? this.response),
      error: clearError ? null : (error ?? this.error),
      userPosition: userPosition ?? this.userPosition,
    );
  }
}

// ============================================================
// Notifier
// ============================================================

@riverpod
class MapController extends _$MapController {
  MaplibreMapController? _mapController;

  @override
  MapState build() => const MapState();

  void setMapController(MaplibreMapController controller) {
    _mapController = controller;
  }

  /// Hlavní akce: zjisti GPS polohu → dotaz na backend → zobraz výsledek
  Future<void> locateUser() async {
    state = state.copyWith(isLoading: true, clearError: true, clearResponse: true);

    try {
      // 1. Zkontrolovat oprávnění
      final permission = await _checkLocationPermission();
      if (permission != null) {
        state = state.copyWith(isLoading: false, error: permission);
        return;
      }

      // 2. Získat GPS polohu
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );

      final latLng = LatLng(position.latitude, position.longitude);
      state = state.copyWith(userPosition: latLng);

      // Přiblížit mapu na uživatele
      await _mapController?.animateCamera(
        CameraUpdate.newCameraPosition(
          CameraPosition(target: latLng, zoom: 18.0),
        ),
      );

      // 3. Dotaz na backend
      final api = ref.read(parcelsApiProvider);
      final response = await api.getAtLocation(
        lat: position.latitude,
        lng: position.longitude,
        accuracyM: position.accuracy,
      );

      // 4. Aktualizovat stav
      final result = switch (response) {
        SingleParcelaResponse(:final parcela) => SingleParcelaState(parcela),
        BoundaryParcelaResponse(:final parcely) => BoundaryState(parcely),
        NotFoundParcelaResponse() => NotFoundState(),
      };

      state = state.copyWith(isLoading: false, response: result);
    } on LocationServiceDisabledException {
      state = state.copyWith(
        isLoading: false,
        error: 'GPS není zapnuto. Zapněte polohu v nastavení.',
      );
    } on PermissionDeniedException {
      state = state.copyWith(
        isLoading: false,
        error: 'Přístup k poloze byl zamítnut.',
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Chyba: ${e.toString()}',
      );
    }
  }

  /// Uživatel vybral konkrétní parcelu ze seznamu (boundary stav)
  void selectParcela(Parcela parcela) {
    state = state.copyWith(response: SingleParcelaState(parcela));
  }

  void clearResult() {
    state = state.copyWith(clearResponse: true, clearError: true);
  }

  Future<String?> _checkLocationPermission() async {
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return 'Přístup k poloze byl zamítnut.';
      }
    }
    if (permission == LocationPermission.deniedForever) {
      return 'Přístup k poloze je trvale zamítnut. Změňte nastavení.';
    }
    return null; // OK
  }
}
