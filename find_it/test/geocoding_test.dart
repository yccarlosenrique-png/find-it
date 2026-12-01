import 'dart:convert';
import 'dart:io';

import 'package:find_it/services/geocoding_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Prueba el cliente de la API REST de Nominatim con respuestas simuladas (sin internet).
void main() {
  const sample = {
    'display_name': 'Biblioteca, Calle Ticaco, Cercado, Tacna, Perú',
    'address': {'road': 'Calle Ticaco', 'house_number': '120', 'suburb': 'Cercado', 'city': 'Tacna'},
  };

  test('arma el endpoint correcto', () {
    final uri = GeocodingService.reverseUri(-18.0066, -70.2463);
    expect(uri.host, 'nominatim.openstreetmap.org');
    expect(uri.path, '/reverse');
    expect(uri.queryParameters['format'], 'jsonv2');
    expect(uri.queryParameters['lat'], '-18.006600');
  });

  test('convierte la respuesta en una dirección corta', () {
    expect(GeocodingService.parseAddress(sample), 'Calle Ticaco 120, Cercado, Tacna');
    expect(GeocodingService.parseAddress({'error': 'Unable to geocode'}), isNull);
  });

  test('respuesta 200: devuelve la dirección y envía User-Agent', () async {
    String? agent;
    final client = MockClient((req) async {
      agent = req.headers['User-Agent'];
      return http.Response.bytes(utf8.encode(jsonEncode(sample)), 200);
    });
    final r = await GeocodingService(client: client).reverse(-18.0066, -70.2463);
    expect(r.isOk, isTrue);
    expect(r.address, 'Calle Ticaco 120, Cercado, Tacna');
    expect(agent, contains('FindIt'));
  });

  test('sin conexión: devuelve un mensaje claro', () async {
    final client = MockClient((_) async => throw const SocketException('sin red'));
    final r = await GeocodingService(client: client).reverse(-18.1, -70.2);
    expect(r.isOk, isFalse);
    expect(r.error, contains('Sin conexión'));
  });

  test('error del servidor: informa el código', () async {
    final client = MockClient((_) async => http.Response('fallo', 503));
    final r = await GeocodingService(client: client).reverse(-18.2, -70.2);
    expect(r.error, contains('503'));
  });
}
