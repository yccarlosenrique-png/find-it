import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../app/theme.dart';
import '../services/geocoding_service.dart';

const _tiles = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
const _ua = 'pe.edu.jbasadre.find_it';

TileLayer _tileLayer() => TileLayer(urlTemplate: _tiles, userAgentPackageName: _ua);

class MapPin extends StatelessWidget {
  const MapPin({super.key});

  @override
  Widget build(BuildContext context) => Container(
        width: 64,
        height: 64,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.2), shape: BoxShape.circle),
        child: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: AppColors.primary,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 3),
          ),
          child: const Icon(Icons.location_on_rounded, color: Colors.white, size: 18),
        ),
      );
}

/// Mapa pequeño, sin interacción, con el marcador del último lugar visto.
class LocationPreview extends StatelessWidget {
  const LocationPreview({super.key, required this.point, this.height = 150, this.zoom = 17});
  final LatLng point;
  final double height;
  final double zoom;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: SizedBox(
          height: height,
          child: FlutterMap(
            options: MapOptions(
              initialCenter: point,
              initialZoom: zoom,
              interactionOptions: const InteractionOptions(flags: InteractiveFlag.none),
            ),
            children: [
              _tileLayer(),
              MarkerLayer(markers: [Marker(point: point, width: 64, height: 64, child: const MapPin())]),
            ],
          ),
        ),
      );
}

/// Mapa a pantalla completa (solo lectura).
class FullMapScreen extends StatelessWidget {
  const FullMapScreen({super.key, required this.point, required this.title});
  final LatLng point;
  final String title;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(title)),
        body: FlutterMap(
          options: MapOptions(initialCenter: point, initialZoom: 18),
          children: [
            _tileLayer(),
            MarkerLayer(markers: [Marker(point: point, width: 64, height: 64, child: const MapPin())]),
            const SimpleAttributionWidget(source: Text('OpenStreetMap')),
          ],
        ),
      );
}

class PickedLocation {
  PickedLocation(this.point, this.place, {this.address});
  final LatLng point;
  final String place;

  /// Dirección devuelta por la API REST (null si no hubo conexión).
  final String? address;
}

/// Permite tocar el mapa para marcar el lugar y escribir su nombre.
class MapPickerScreen extends StatefulWidget {
  const MapPickerScreen({super.key, required this.initial, this.place = ''});
  final LatLng initial;
  final String place;

  @override
  State<MapPickerScreen> createState() => _MapPickerScreenState();
}

class _MapPickerScreenState extends State<MapPickerScreen> {
  late LatLng _point = widget.initial;
  late final _place = TextEditingController(text: widget.place);
  static const _suggestions = ['Biblioteca', 'Cafetería', 'Patio principal', 'Laboratorio de cómputo', 'Aula 304', 'Pabellón A'];

  // Estado de la consulta a la API REST de direcciones.
  bool _loadingAddress = false;
  GeocodeResult? _address;
  int _request = 0;

  @override
  void initState() {
    super.initState();
    _lookup();
  }

  /// Pide a la API de Nominatim la dirección del punto marcado.
  Future<void> _lookup() async {
    final id = ++_request;
    setState(() => _loadingAddress = true);
    final r = await context.read<GeocodingService>().reverse(_point.latitude, _point.longitude);
    if (!mounted || id != _request) return; // el usuario ya marcó otro punto
    setState(() {
      _loadingAddress = false;
      _address = r;
    });
  }

  void _move(LatLng p) {
    setState(() => _point = p);
    _lookup();
  }

  @override
  void dispose() {
    _place.dispose();
    super.dispose();
  }

  Widget _addressRow() {
    final Widget icon;
    final String text;
    Color color = AppColors.textMuted;
    if (_loadingAddress) {
      icon = const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2));
      text = 'Buscando dirección…';
    } else if (_address?.isOk ?? false) {
      icon = const Icon(Icons.signpost_rounded, size: 18, color: AppColors.primary);
      text = _address!.address!;
      color = AppColors.text;
    } else {
      icon = const Icon(Icons.wifi_off_rounded, size: 18, color: AppColors.warning);
      text = _address?.error ?? 'Sin dirección';
    }
    return Row(children: [
      icon,
      const SizedBox(width: 8),
      Expanded(child: Text(text, style: TextStyle(fontSize: 13, color: color))),
      if (!_loadingAddress && !(_address?.isOk ?? true))
        TextButton(onPressed: _lookup, child: const Text('Reintentar')),
    ]);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Ubicación')),
        body: Column(children: [
          Expanded(
            child: FlutterMap(
              options: MapOptions(
                initialCenter: _point,
                initialZoom: 17,
                onTap: (_, p) => _move(p),
              ),
              children: [
                _tileLayer(),
                MarkerLayer(markers: [Marker(point: _point, width: 64, height: 64, child: const MapPin())]),
                const SimpleAttributionWidget(source: Text('OpenStreetMap')),
              ],
            ),
          ),
          Container(
            color: AppColors.surface,
            padding: EdgeInsets.fromLTRB(20, 16, 20, 16 + MediaQuery.paddingOf(context).bottom),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              const Text('Toca el mapa para mover el marcador', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
              const SizedBox(height: 8),
              _addressRow(),
              const SizedBox(height: 10),
              TextField(
                controller: _place,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(hintText: 'Nombre del lugar (ej. Biblioteca – 2.º piso)', prefixIcon: Icon(Icons.place_outlined)),
              ),
              const SizedBox(height: 10),
              Wrap(spacing: 8, runSpacing: 6, children: [
                for (final s in _suggestions) ActionChip(label: Text(s), onPressed: () => setState(() => _place.text = s)),
              ]),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _place.text.trim().isEmpty
                    ? null
                    : () => Navigator.pop(
                          context,
                          PickedLocation(_point, _place.text.trim(), address: (_address?.isOk ?? false) ? _address!.address : null),
                        ),
                child: const Text('Usar esta ubicación'),
              ),
            ]),
          ),
        ]),
      );
}
