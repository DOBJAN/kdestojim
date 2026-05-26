import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../models/parcela.dart';

part 'parcels_api.g.dart';

// ============================================================
// Konfigurace
// ============================================================

const _localBaseUrl = 'http://10.0.2.2:8787'; // Android emulator → localhost
const _prodBaseUrl = 'https://kdestojim-backend.YOUR_SUBDOMAIN.workers.dev';

// Přepnout v build flavorech – pro teď konstanta
const _baseUrl = bool.fromEnvironment('PROD') ? _prodBaseUrl : _localBaseUrl;

// ============================================================
// Dio provider
// ============================================================

@riverpod
Dio dio(Ref ref) {
  final dio = Dio(
    BaseOptions(
      baseUrl: _baseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
      headers: {'Accept': 'application/json'},
    ),
  );

  // Logování v debug módu
  assert(() {
    dio.interceptors.add(
      LogInterceptor(requestBody: false, responseBody: true),
    );
    return true;
  }());

  return dio;
}

// ============================================================
// API klient
// ============================================================

@riverpod
ParcelsApi parcelsApi(Ref ref) {
  return ParcelsApi(ref.watch(dioProvider));
}

class ParcelsApi {
  ParcelsApi(this._dio);

  final Dio _dio;

  /// Najde parcely na zadané GPS poloze.
  /// Vrátí 1 parcelu nebo seznam (pokud uživatel stojí u hranice).
  Future<ParcelaResponse> getAtLocation({
    required double lat,
    required double lng,
    required double accuracyM,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/api/parcels/at-location',
      queryParameters: {
        'lat': lat,
        'lng': lng,
        'accuracy': accuracyM.round(),
      },
    );

    final data = response.data!;
    final status = data['status'] as String;

    switch (status) {
      case 'found':
        return ParcelaResponse.single(
          Parcela.fromJson(data['parcela'] as Map<String, dynamic>),
        );
      case 'boundary':
        final parcely = (data['parcely'] as List)
            .map((p) => Parcela.fromJson(p as Map<String, dynamic>))
            .toList();
        return ParcelaResponse.boundary(parcely);
      case 'not_found':
        return ParcelaResponse.notFound();
      default:
        throw ApiException('Neznámý status: $status');
    }
  }

  /// Načte detail parcely podle parcela_id.
  Future<Parcela> getById(String parcelaId) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/api/parcels/$parcelaId',
    );
    return Parcela.fromJson(
      response.data!['parcela'] as Map<String, dynamic>,
    );
  }
}

// ============================================================
// Response typy
// ============================================================

sealed class ParcelaResponse {
  const ParcelaResponse();

  factory ParcelaResponse.single(Parcela parcela) = SingleParcelaResponse;
  factory ParcelaResponse.boundary(List<Parcela> parcely) = BoundaryParcelaResponse;
  factory ParcelaResponse.notFound() = NotFoundParcelaResponse;
}

class SingleParcelaResponse extends ParcelaResponse {
  const SingleParcelaResponse(this.parcela);
  final Parcela parcela;
}

class BoundaryParcelaResponse extends ParcelaResponse {
  const BoundaryParcelaResponse(this.parcely);
  final List<Parcela> parcely;
}

class NotFoundParcelaResponse extends ParcelaResponse {
  const NotFoundParcelaResponse();
}

class ApiException implements Exception {
  ApiException(this.message);
  final String message;
  @override
  String toString() => 'ApiException: $message';
}
