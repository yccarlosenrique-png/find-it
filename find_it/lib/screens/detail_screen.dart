import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../app/theme.dart';
import '../main.dart' show lightStatusBar;
import '../models/chat.dart';
import '../models/item.dart';
import '../providers/providers.dart';
import '../components/common.dart';
import '../components/map_widgets.dart';

class DetailScreen extends StatefulWidget {
  const DetailScreen({super.key, required this.itemId});
  final String itemId;

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  int _page = 0;

  /// DELETE con confirmación (requisito de la rúbrica).
  Future<void> _delete(BuildContext context, Item item) async {
    final ok = await confirm(context,
        title: 'Eliminar publicación', message: 'Se eliminará “${item.title}” y no podrá recuperarse.', ok: 'Eliminar', danger: true);
    if (!ok || !context.mounted) return;
    final items = context.read<ItemsProvider>();
    context.pop();
    try {
      await items.delete(item.id);
    } on AppException catch (e) {
      if (context.mounted) showSnack(context, e.message, icon: Icons.error_rounded);
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = context.watch<ItemsProvider>();
    final item = items.byId(widget.itemId);
    final saved = items.isSaved(widget.itemId);
    final user = context.watch<AuthProvider>().user;
    if (item == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const EmptyState(icon: Icons.inventory_2_outlined, title: 'Objeto no disponible', message: 'Esta publicación fue eliminada.'),
      );
    }
    final isOwner = user?.id == item.ownerId;
    final point = LatLng(item.lat, item.lng);
    final photoCount = item.photos.isEmpty ? 1 : item.photos.length;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: lightStatusBar,
      child: Scaffold(
        backgroundColor: AppColors.surface,
        body: ListView(padding: EdgeInsets.zero, children: [
          SizedBox(
            height: 330,
            child: Stack(children: [
              PageView.builder(
                itemCount: photoCount,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (_, i) => ItemPhoto(item: item, index: i, radius: 0, iconSize: 80),
              ),
              Positioned(
                top: MediaQuery.paddingOf(context).top + 8,
                left: 20,
                right: 20,
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  CircleIconButton(icon: Icons.arrow_back_rounded, light: true, tooltip: 'Volver', onTap: () => context.pop()),
                  CircleIconButton(
                    icon: Icons.ios_share_rounded,
                    light: true,
                    tooltip: 'Compartir',
                    onTap: () {
                      Clipboard.setData(ClipboardData(
                          text: '${item.status.label}: ${item.title} — ${item.place} (${Fmt.date(item.date)}). Publicado en Find It.'));
                      showSnack(context, 'Datos copiados para compartir.', icon: Icons.copy_rounded);
                    },
                  ),
                ]),
              ),
              if (photoCount > 1)
                Positioned(
                  bottom: 14,
                  left: 0,
                  right: 0,
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    for (var i = 0; i < photoCount; i++)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        width: i == _page ? 18 : 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: i == _page ? Colors.white : Colors.white60,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                  ]),
                ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                StatusBadge(item.status),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: AppColors.bg, borderRadius: BorderRadius.circular(999)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(item.category.icon, size: 12, color: AppColors.textMuted),
                    const SizedBox(width: 4),
                    Text(item.category.label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.textMuted)),
                  ]),
                ),
                const Spacer(),
                Text(item.type == ItemType.lost ? 'Reporte de pérdida' : 'Reporte de hallazgo',
                    style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
              ]),
              const SizedBox(height: 12),
              Text(item.title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Text(item.description, style: const TextStyle(fontSize: 14, height: 1.5, color: AppColors.textMuted)),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: AppColors.bg, borderRadius: BorderRadius.circular(16)),
                child: Row(children: [
                  _Meta(icon: Icons.calendar_today_rounded, label: 'Fecha', value: Fmt.date(item.date)),
                  _Meta(icon: Icons.schedule_rounded, label: 'Hora', value: Fmt.time(item.date)),
                  _Meta(icon: Icons.location_on_rounded, label: 'Lugar', value: item.place),
                ]),
              ),
              const SizedBox(height: 20),
              Row(children: [
                Expanded(
                  child: Text(item.type == ItemType.lost ? 'Último lugar visto' : 'Lugar donde se encontró',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => FullMapScreen(point: point, title: item.place)),
                  ),
                  child: const Text('Abrir mapa'),
                ),
              ]),
              if (item.address != null) ...[
                // Dirección obtenida de la API REST de Nominatim al publicar.
                Row(children: [
                  const Icon(Icons.signpost_rounded, size: 16, color: AppColors.textMuted),
                  const SizedBox(width: 6),
                  Expanded(child: Text(item.address!, style: const TextStyle(fontSize: 13, color: AppColors.textMuted))),
                ]),
              ],
              const SizedBox(height: 8),
              LocationPreview(point: point),
              const SizedBox(height: 20),
              Row(children: [
                Avatar(name: item.ownerName),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(isOwner ? '${item.ownerName} (tú)' : item.ownerName,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                    Text('${Fmt.ago(item.createdAt)} · ${item.type == ItemType.lost ? 'Dueño del objeto' : 'Lo encontró'}',
                        style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                  ]),
                ),
                const Icon(Icons.verified_rounded, color: AppColors.primary, size: 20),
              ]),
            ]),
          ),
        ]),
        bottomNavigationBar: Container(
          padding: EdgeInsets.fromLTRB(20, 12, 20, 12 + MediaQuery.paddingOf(context).bottom),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: Row(children: [
            if (isOwner) ...[
              // UPDATE y DELETE: solo para el autor de la publicación.
              _SquareButton(
                icon: Icons.edit_rounded,
                tooltip: 'Editar',
                onTap: () => context.push('/edit/${item.id}'),
              ),
              const SizedBox(width: 10),
              _SquareButton(
                icon: Icons.delete_outline_rounded,
                tooltip: 'Eliminar',
                color: AppColors.danger,
                onTap: () => _delete(context, item),
              ),
            ] else
              _SquareButton(
                icon: saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                tooltip: saved ? 'Quitar de guardados' : 'Guardar',
                active: saved,
                onTap: () {
                  context.read<ItemsProvider>().toggleSaved(item.id);
                  showSnack(context, saved ? 'Quitado de Guardados.' : 'Guardado en este teléfono.', icon: Icons.bookmark_rounded);
                },
              ),
            const SizedBox(width: 12),
            Expanded(child: _primaryAction(context, item, isOwner)),
          ]),
        ),
      ),
    );
  }

  Widget _primaryAction(BuildContext context, Item item, bool isOwner) {
    if (item.status == ItemStatus.returned) {
      return FilledButton.icon(
        onPressed: null,
        icon: const Icon(Icons.task_alt_rounded),
        label: const Text('Objeto devuelto'),
      );
    }
    if (isOwner) {
      return FilledButton.icon(
        style: FilledButton.styleFrom(backgroundColor: AppColors.found),
        onPressed: () async {
          final ok = await confirm(context,
              title: 'Marcar como devuelto', message: '¿“${item.title}” ya fue devuelto a su dueño? Se cerrará el caso.', ok: 'Sí, cerrar');
          if (!ok || !context.mounted) return;
          context.read<ItemsProvider>().setStatus(item.id, ItemStatus.returned);
          context.read<NotificationsProvider>().add(AppNotification(
                kind: NotificationKind.closed,
                title: 'Caso cerrado',
                body: 'Marcaste “${item.title}” como devuelto. ¡Gracias por ayudar!',
                createdAt: DateTime.now(),
                itemId: item.id,
              ));
          showSnack(context, '¡Caso cerrado! Gracias por usar Find It.');
        },
        icon: const Icon(Icons.task_alt_rounded),
        label: const Text('Marcar devuelto'),
      );
    }
    return FilledButton.icon(
      onPressed: () => context.push('/chat/${item.id}'),
      icon: const Icon(Icons.chat_rounded),
      label: const Text('Contactar'),
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta({required this.icon, required this.label, required this.value});
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, size: 18, color: AppColors.primary),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
          Text(value, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        ]),
      );
}

/// Botón cuadrado de la barra inferior (guardar, editar, eliminar).
class _SquareButton extends StatelessWidget {
  const _SquareButton({required this.icon, required this.tooltip, required this.onTap, this.active = false, this.color});
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool active;
  final Color? color;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: tooltip,
        child: Material(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: AppColors.border)),
          color: active ? AppColors.primarySoft : AppColors.surface,
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: onTap,
            child: SizedBox(width: 54, height: 54, child: Icon(icon, color: color ?? (active ? AppColors.primary : AppColors.text))),
          ),
        ),
      );
}
