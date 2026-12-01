import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

/// Resultado de consultar la API: dirección encontrada o un error entendible.
class GeocodeResult {
  const GeocodeResult.ok(this.address) : error = null;
  const GeocodeResult.error(this.error) : address = null;

  final String? address;
  final String? error;
  bool get isOk => address != null;
}

/// Cliente de la **API REST de Nominatim** (OpenStreetMap).
///
/// Endpoint usado:
///   GET https://nominatim.openstreetmap.org/reverse?format=jsonv2&lat={lat}&lon={lng}&accept-language=es
/// Devuelve un JSON con `display_name` y `address` (calle, barrio, ciudad…).
/// No necesita clave; la política de uso pide un User-Agent propio y como máximo 1 consulta por segundo.
class GeocodingService {
  GeocodingService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  final Map<String, String> _cache = {};
  DateTime _last = DateTime.fromMillisecondsSinceEpoch(0);

  static const _host = 'nominatim.openstreetmap.org';
  static const _headers = {'User-Agent': 'FindIt/1.0 (proyecto academico I.E.S.T.P. Jorge Basadre)'};

  static Uri reverseUri(double lat, double lng) => Uri.https(_host, '/reverse', {
        'format': 'jsonv2',
        'lat': lat.toStringAsFixed(6),
        'lon': lng.toStringAsFixed(6),
        'zoom': '18',
        'accept-language': 'es',
      });

  /// Convierte coordenadas en una dirección corta, por ejemplo "Av. Bolognesi 123, Tacna".
  Future<GeocodeResult> reverse(double lat, double lng) async {
    final key = '${lat.toStringAsFixed(5)},${lng.toStringAsFixed(5)}';
    final cached = _cache[key];
    if (cached != null) return GeocodeResult.ok(cached);

    // Respeta el límite de 1 consulta por segundo.
    final wait = const Duration(seconds: 1) - DateTime.now().difference(_last);
    if (wait > Duration.zero) await Future<void>.delayed(wait);
    _last = DateTime.now();

    try {
      final res = await _client.get(reverseUri(lat, lng), headers: _headers).timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return GeocodeResult.error('El servicio de direcciones respondió ${res.statusCode}.');
      final address = parseAddress(jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>);
      if (address == null) return const GeocodeResult.error('No se encontró una dirección para ese punto.');
      _cache[key] = address;
      return GeocodeResult.ok(address);
    } on SocketException {
      return const GeocodeResult.error('Sin conexión: no se pudo obtener la dirección.');
    } on TimeoutException {
      return const GeocodeResult.error('El servicio tardó demasiado. Inténtalo otra vez.');
    } on FormatException {
      return const GeocodeResult.error('Respuesta inválida del servicio de direcciones.');
    } on http.ClientException {
      return const GeocodeResult.error('Sin conexión: no se pudo obtener la dirección.');
    }
  }

  /// Arma una dirección corta a partir de la respuesta de Nominatim.
  static String? parseAddress(Map<String, dynamic> json) {
    if (json['error'] != null) return null;
    final a = (json['address'] as Map?)?.cast<String, dynamic>() ?? const {};
    final street = [a['road'] ?? a['pedestrian'] ?? a['footway'], a['house_number']].whereType<String>().join(' ');
    final area = a['suburb'] ?? a['neighbourhood'] ?? a['quarter'];
    final city = a['city'] ?? a['town'] ?? a['village'] ?? a['county'];
    final parts = [if (street.isNotEmpty) street, area, city].whereType<String>().where((s) => s.isNotEmpty).toList();
    if (parts.isNotEmpty) return parts.join(', ');
    final name = json['display_name'] as String?;
    return name?.split(',').take(3).map((s) => s.trim()).join(', ');
  }
}
