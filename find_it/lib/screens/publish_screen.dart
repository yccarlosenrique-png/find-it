import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../app/theme.dart';
import '../data/seed_data.dart';
import '../models/chat.dart';
import '../models/item.dart';
import '../providers/providers.dart';
import '../components/common.dart';
import '../components/map_widgets.dart';

/// Formulario para **crear** un reporte o, si recibe [editId], **editar** uno existente.
class PublishScreen extends StatefulWidget {
  const PublishScreen({super.key, this.editId});

  /// Id de la publicación a editar (null = nueva publicación).
  final String? editId;

  @override
  State<PublishScreen> createState() => _PublishScreenState();
}

class _PublishScreenState extends State<PublishScreen> {
  static const _maxPhotos = 4;
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _desc = TextEditingController();
  final _picker = ImagePicker();

  ItemType _type = ItemType.lost;
  Category _category = Category.tecnologia;
  DateTime _date = DateTime.now();
  TimeOfDay _time = TimeOfDay.now();
  final List<String> _photos = [];
  PickedLocation? _location;
  bool _submitted = false;
  bool _saving = false;
  Item? _editing;

  bool get _isEdit => widget.editId != null;

  @override
  void initState() {
    super.initState();
    if (_isEdit) {
      // Carga los datos actuales para editarlos.
      final item = context.read<ItemsProvider>().byId(widget.editId!);
      if (item != null) {
        _editing = item;
        _title.text = item.title;
        _desc.text = item.description;
        _type = item.type;
        _category = item.category;
        _date = item.date;
        _time = TimeOfDay.fromDateTime(item.date);
        _photos.addAll(item.photos);
        _location = PickedLocation(LatLng(item.lat, item.lng), item.place, address: item.address);
      }
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    super.dispose();
  }

  void _reset() {
    _form.currentState?.reset();
    _title.clear();
    _desc.clear();
    setState(() {
      _type = ItemType.lost;
      _category = Category.tecnologia;
      _date = DateTime.now();
      _time = TimeOfDay.now();
      _photos.clear();
      _location = null;
      _submitted = false;
    });
  }

  Future<void> _addPhoto() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      useRootNavigator: true, // por encima de la barra inferior
      builder: (c) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const Icon(Icons.photo_camera_rounded, color: AppColors.primary),
            title: const Text('Tomar foto'),
            onTap: () => Navigator.pop(c, ImageSource.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_rounded, color: AppColors.primary),
            title: const Text('Elegir de la galería'),
            onTap: () => Navigator.pop(c, ImageSource.gallery),
          ),
          const SizedBox(height: 8),
        ]),
      ),
    );
    if (source == null) return;
    try {
      final file = await _picker.pickImage(source: source, maxWidth: 800, maxHeight: 800, imageQuality: 60);
      if (file != null) setState(() => _photos.add(file.path));
    } catch (e) {
      if (mounted) showSnack(context, 'No se pudo abrir la ${source == ImageSource.camera ? 'cámara' : 'galería'}.', icon: Icons.error_rounded);
    }
  }

  Future<void> _pickLocation() async {
    final r = await Navigator.of(context).push<PickedLocation>(MaterialPageRoute(
      builder: (_) => MapPickerScreen(
        initial: _location?.point ?? const LatLng(SeedData.campusLat, SeedData.campusLng),
        place: _location?.place ?? '',
      ),
    ));
    if (r != null) setState(() => _location = r);
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime.now().subtract(const Duration(days: 90)),
      lastDate: DateTime.now(),
    );
    if (d != null) setState(() => _date = d);
  }

  Future<void> _pickTime() async {
    final t = await showTimePicker(context: context, initialTime: _time);
    if (t != null) setState(() => _time = t);
  }

  Future<void> _submit() async {
    if (_saving) return;
    setState(() => _submitted = true);
    final formOk = _form.currentState!.validate();
    if (!formOk || _photos.isEmpty || _location == null) {
      showSnack(context, 'Completa los campos marcados: foto, datos y ubicación.', icon: Icons.error_rounded);
      return;
    }
    setState(() => _saving = true);
    final user = context.read<AuthProvider>().user!;
    final notifications = context.read<NotificationsProvider>();
    final when = DateTime(_date.year, _date.month, _date.day, _time.hour, _time.minute);
    if (_editing != null) {
      await _saveEdit(when);
      return;
    }
    try {
      final item = await context.read<ItemsProvider>().add(
            type: _type,
            title: _title.text,
            description: _desc.text,
            category: _category,
            photos: List.of(_photos),
            place: _location!.place,
            address: _location!.address,
            lat: _location!.point.latitude,
            lng: _location!.point.longitude,
            date: when,
            owner: user,
          );
      await notifications.add(AppNotification(
        kind: NotificationKind.category,
        title: 'Reporte publicado',
        body: '“${item.title}” ya es visible para toda la comunidad.',
        createdAt: DateTime.now(),
        itemId: item.id,
        read: true,
      ));
      if (!mounted) return;
      _reset();
      showSnack(context, '¡Reporte publicado! Te avisaremos si alguien responde.');
      context.push('/item/${item.id}');
    } on AppException catch (e) {
      if (mounted) showSnack(context, e.message, icon: Icons.error_rounded);
    } catch (_) {
      if (mounted) showSnack(context, 'No se pudo publicar. Revisa tu conexión e inténtalo otra vez.', icon: Icons.error_rounded);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// UPDATE: guarda los cambios y vuelve al detalle.
  Future<void> _saveEdit(DateTime when) async {
    try {
      await context.read<ItemsProvider>().update(_editing!.copyWith(
            type: _type,
            title: _title.text.trim(),
            description: _desc.text.trim(),
            category: _category,
            photos: List.of(_photos),
            place: _location!.place,
            address: _location!.address,
            lat: _location!.point.latitude,
            lng: _location!.point.longitude,
            date: when,
          ));
      if (!mounted) return;
      showSnack(context, 'Cambios guardados.');
      context.pop();
    } on AppException catch (e) {
      if (mounted) showSnack(context, e.message, icon: Icons.error_rounded);
    } catch (_) {
      if (mounted) showSnack(context, 'No se pudieron guardar los cambios.', icon: Icons.error_rounded);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lost = _type == ItemType.lost;
    final photoError = _submitted && _photos.isEmpty;
    final locError = _submitted && _location == null;

    return Scaffold(
      body: SafeArea(
        child: Form(
          key: _form,
          autovalidateMode: _submitted ? AutovalidateMode.always : AutovalidateMode.disabled,
          child: ListView(padding: EdgeInsets.fromLTRB(20, 8, 20, _isEdit ? 32 : 110), children: [
            Row(children: [
              if (_isEdit) ...[
                CircleIconButton(icon: Icons.arrow_back_rounded, tooltip: 'Volver', onTap: () => context.pop()),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Text(_isEdit ? 'Editar publicación' : 'Reportar objeto',
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
              ),
              if (!_isEdit) CircleIconButton(icon: Icons.close_rounded, tooltip: 'Limpiar', onTap: _reset),
            ]),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(children: [
                _typeOption('Lo perdí', Icons.search_rounded, ItemType.lost),
                _typeOption('Lo encontré', Icons.volunteer_activism_rounded, ItemType.found),
              ]),
            ),
            const SizedBox(height: 18),
            SizedBox(
              height: 96,
              child: ListView(scrollDirection: Axis.horizontal, children: [
                if (_photos.length < _maxPhotos)
                  InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: _addPhoto,
                    child: Container(
                      width: 96,
                      decoration: BoxDecoration(
                        color: photoError ? const Color(0xFFFDECEC) : AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: photoError ? AppColors.danger : AppColors.primary, width: 1.5),
                      ),
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Icon(Icons.add_a_photo_rounded, color: photoError ? AppColors.danger : AppColors.primary, size: 26),
                        const SizedBox(height: 4),
                        Text('Foto ${_photos.length}/$_maxPhotos',
                            style: TextStyle(
                                fontSize: 11, fontWeight: FontWeight.w600, color: photoError ? AppColors.danger : AppColors.primary)),
                      ]),
                    ),
                  ),
                for (var i = 0; i < _photos.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(left: 10),
                    child: Stack(children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: SizedBox(width: 96, height: 96, child: PhotoImage(_photos[i])),
                      ),
                      Positioned(
                        top: 4,
                        right: 4,
                        child: InkWell(
                          onTap: () => setState(() => _photos.removeAt(i)),
                          child: Container(
                            padding: const EdgeInsets.all(3),
                            decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                            child: const Icon(Icons.close_rounded, size: 14, color: Colors.white),
                          ),
                        ),
                      ),
                    ]),
                  ),
              ]),
            ),
            if (photoError)
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text('Agrega al menos una foto', style: TextStyle(fontSize: 12, color: AppColors.danger)),
              ),
            const SizedBox(height: 18),
            _label(lost ? '¿Qué perdiste?' : '¿Qué encontraste?'),
            TextFormField(
              controller: _title,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(prefixIcon: Icon(Icons.edit_outlined), hintText: 'Ej. Audífonos Sony negros'),
              validator: (v) => (v == null || v.trim().length < 3) ? 'Escribe un nombre (mín. 3 letras)' : null,
            ),
            const SizedBox(height: 16),
            _label('Categoría'),
            DropdownButtonFormField<Category>(
              initialValue: _category,
              decoration: InputDecoration(prefixIcon: Icon(_category.icon)),
              borderRadius: BorderRadius.circular(14),
              items: [for (final c in Category.values) DropdownMenuItem(value: c, child: Text(c.label))],
              onChanged: (c) => setState(() => _category = c ?? _category),
            ),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  _label('Fecha'),
                  _pickerField(Icons.calendar_today_outlined, Fmt.date(_date), _pickDate),
                ]),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  _label('Hora aprox.'),
                  _pickerField(Icons.schedule_outlined, _time.format(context), _pickTime),
                ]),
              ),
            ]),
            const SizedBox(height: 16),
            _label('Descripción'),
            TextFormField(
              controller: _desc,
              minLines: 3,
              maxLines: 5,
              maxLength: 300,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(hintText: 'Color, marca, señas particulares, qué tenía dentro…'),
              validator: (v) => (v == null || v.trim().length < 10) ? 'Describe el objeto (mín. 10 caracteres)' : null,
            ),
            const SizedBox(height: 8),
            _label('Ubicación'),
            Material(
              color: AppColors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: locError ? AppColors.danger : AppColors.border),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: _pickLocation,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(color: const Color(0xFFE8EEF6), borderRadius: BorderRadius.circular(12)),
                      child: const Icon(Icons.location_on_rounded, color: AppColors.primary),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(_location?.place ?? 'Elegir lugar', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                        Text(_location == null ? 'Toca para marcarlo en el mapa' : (_location!.address ?? 'Toca para ajustar en el mapa'),
                            style: TextStyle(fontSize: 12, color: locError ? AppColors.danger : AppColors.textMuted)),
                      ]),
                    ),
                    const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
                  ]),
                ),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _saving ? null : _submit,
              icon: _saving
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                  : const Icon(Icons.send_rounded),
              label: Text(_saving ? 'Guardando…' : (_isEdit ? 'Guardar cambios' : 'Publicar reporte')),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _typeOption(String label, IconData icon, ItemType type) {
    final sel = _type == type;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _type = type),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 42,
          decoration: BoxDecoration(color: sel ? AppColors.primary : Colors.transparent, borderRadius: BorderRadius.circular(11)),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, size: 18, color: sel ? Colors.white : AppColors.textMuted),
            const SizedBox(width: 6),
            Flexible(
              child: Text(label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 14, fontWeight: sel ? FontWeight.w600 : FontWeight.w500, color: sel ? Colors.white : AppColors.textMuted)),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(t, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
      );

  Widget _pickerField(IconData icon, String value, VoidCallback onTap) => Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: AppColors.border)),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: SizedBox(
            height: 50,
            child: Row(children: [
              const SizedBox(width: 14),
              Icon(icon, size: 20, color: AppColors.textMuted),
              const SizedBox(width: 10),
              Expanded(child: Text(value, style: const TextStyle(fontSize: 14))),
              const Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.textMuted),
              const SizedBox(width: 10),
            ]),
          ),
        ),
      );
}
