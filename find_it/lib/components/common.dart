import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:intl/intl.dart';

import '../app/theme.dart';
import '../models/item.dart';

/// Formatos de fecha en español.
class Fmt {
  static String date(DateTime d) => DateFormat("d MMM. y", 'es').format(d).replaceAll('..', '.');
  static String time(DateTime d) => DateFormat('h:mm a', 'es').format(d).replaceAll('a. m.', 'a. m.').toLowerCase();
  static String hm(DateTime d) => DateFormat('HH:mm').format(d);

  static String ago(DateTime d) {
    final diff = DateTime.now().difference(d);
    if (diff.inMinutes < 1) return 'Hace un momento';
    if (diff.inMinutes < 60) return 'Hace ${diff.inMinutes} min';
    if (diff.inHours < 24) return 'Hace ${diff.inHours} h';
    if (diff.inDays == 1) return 'Ayer';
    if (diff.inDays < 7) return 'Hace ${diff.inDays} días';
    return date(d);
  }
}

class FindItLogo extends StatelessWidget {
  const FindItLogo({super.key, this.size = 120});
  final double size;

  @override
  Widget build(BuildContext context) =>
      SvgPicture.asset('assets/brand/logo.svg', width: size, height: size, semanticsLabel: 'Logo Find It');
}

class StatusBadge extends StatelessWidget {
  const StatusBadge(this.status, {super.key});
  final ItemStatus status;

  @override
  Widget build(BuildContext context) {
    final (fg, bg, icon) = switch (status) {
      ItemStatus.lost => (AppColors.primary, AppColors.primarySoft, Icons.search_rounded),
      ItemStatus.found => (AppColors.found, AppColors.foundSoft, Icons.check_rounded),
      ItemStatus.returned => (AppColors.returned, AppColors.returnedSoft, Icons.task_alt_rounded),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 12, color: fg),
        const SizedBox(width: 4),
        Text(status.label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: fg)),
      ]),
    );
  }
}

/// Muestra una foto del objeto (asset de demo o archivo tomado con la cámara).
class ItemPhoto extends StatelessWidget {
  const ItemPhoto({super.key, required this.item, this.index = 0, this.radius = 12, this.iconSize = 30});
  final Item item;
  final int index;
  final double radius;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final child = item.photos.length > index
        ? PhotoImage(item.photos[index])
        : Container(
            color: AppColors.primarySoft,
            alignment: Alignment.center,
            child: Icon(item.category.icon, color: AppColors.primary, size: iconSize),
          );
    return ClipRRect(borderRadius: BorderRadius.circular(radius), child: child);
  }
}

class PhotoImage extends StatelessWidget {
  const PhotoImage(this.path, {super.key, this.fit = BoxFit.cover});
  final String path;
  final BoxFit fit;

  static final Map<String, Uint8List> _decoded = {};

  @override
  Widget build(BuildContext context) {
    if (path.startsWith('assets/')) {
      return Image.asset(path, fit: fit, width: double.infinity, height: double.infinity);
    }
    if (path.startsWith('data:')) {
      // Fotos subidas desde el celular, guardadas en Firestore como base64.
      final bytes = _decoded.putIfAbsent(path, () => base64Decode(path.substring(path.indexOf(',') + 1)));
      return Image.memory(bytes, fit: fit, width: double.infinity, height: double.infinity, gaplessPlayback: true);
    }
    return Image.file(File(path), fit: fit, width: double.infinity, height: double.infinity);
  }
}

class ItemCard extends StatelessWidget {
  const ItemCard({super.key, required this.item, this.onTap, this.trailing, this.bordered = true});
  final Item item;
  final VoidCallback? onTap;
  final Widget? trailing;
  final bool bordered;

  @override
  Widget build(BuildContext context) {
    Widget meta(IconData icon, String text) => Row(children: [
          Icon(icon, size: 14, color: AppColors.textMuted),
          const SizedBox(width: 4),
          Flexible(
            child: Text(text,
                maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
          ),
        ]);
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: bordered ? const BorderSide(color: AppColors.border) : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(children: [
            SizedBox(width: 76, height: 76, child: ItemPhoto(item: item)),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(item.title,
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                meta(Icons.location_on_outlined, item.place),
                const SizedBox(height: 2),
                meta(Icons.calendar_today_outlined, Fmt.date(item.date)),
                const SizedBox(height: 6),
                StatusBadge(item.status),
              ]),
            ),
            trailing ?? const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
          ]),
        ),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, required this.message, this.actions = const []});
  final IconData icon;
  final String title;
  final String message;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 48, 16, 24),
        child: Column(children: [
          Container(
            width: 96,
            height: 96,
            decoration: const BoxDecoration(color: AppColors.primarySoft, shape: BoxShape.circle),
            child: Icon(icon, size: 44, color: AppColors.primary),
          ),
          const SizedBox(height: 16),
          Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Text(message,
              textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, color: AppColors.textMuted, height: 1.5)),
          const SizedBox(height: 16),
          ...actions,
        ]),
      );
}

/// Aviso cuando no hay conexión: los datos que se ven vienen de SQLite (el teléfono).
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(color: AppColors.warningSoft, borderRadius: BorderRadius.circular(12)),
        child: const Row(children: [
          Icon(Icons.wifi_off_rounded, size: 18, color: AppColors.warning),
          SizedBox(width: 10),
          Expanded(
            child: Text('Sin conexión: mostrando los datos guardados en este teléfono.',
                style: TextStyle(fontSize: 12, color: AppColors.text)),
          ),
        ]),
      );
}

class CircleIconButton extends StatelessWidget {
  const CircleIconButton({super.key, required this.icon, required this.onTap, this.light = false, this.tooltip});
  final IconData icon;
  final VoidCallback onTap;
  final bool light;
  final String? tooltip;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: tooltip ?? '',
        child: Material(
          color: light ? Colors.white.withValues(alpha: 0.9) : AppColors.surface,
          shape: CircleBorder(side: light ? BorderSide.none : const BorderSide(color: AppColors.border)),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(width: 44, height: 44, child: Icon(icon, size: 22, color: AppColors.text)),
          ),
        ),
      );
}

class Avatar extends StatelessWidget {
  const Avatar({super.key, required this.name, this.size = 44, this.light = false});
  final String name;
  final double size;
  final bool light;

  @override
  Widget build(BuildContext context) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    final initials = parts.isEmpty ? '?' : parts.take(2).map((p) => p[0].toUpperCase()).join();
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: light ? Colors.white.withValues(alpha: 0.2) : AppColors.primarySoft,
        shape: BoxShape.circle,
        border: light ? Border.all(color: Colors.white, width: 3) : null,
      ),
      child: Text(initials,
          style: TextStyle(
              fontSize: size * 0.36, fontWeight: FontWeight.w700, color: light ? Colors.white : AppColors.primary)),
    );
  }
}

void showSnack(BuildContext context, String text, {IconData icon = Icons.check_circle_rounded}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Row(children: [
        Icon(icon, color: Colors.white, size: 20),
        const SizedBox(width: 10),
        Expanded(child: Text(text)),
      ]),
    ));
}

Future<bool> confirm(BuildContext context, {required String title, required String message, String ok = 'Aceptar', bool danger = false}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
        TextButton(
          onPressed: () => Navigator.pop(c, true),
          style: TextButton.styleFrom(foregroundColor: danger ? AppColors.danger : AppColors.primary),
          child: Text(ok),
        ),
      ],
    ),
  );
  return r ?? false;
}
