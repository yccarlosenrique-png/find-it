import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../app/theme.dart';
import '../main.dart' show lightStatusBar;
import '../models/item.dart';
import '../providers/providers.dart';
import '../components/common.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final items = context.watch<ItemsProvider>();
    final user = context.watch<AuthProvider>().user;
    final unread = context.watch<NotificationsProvider>().unread;
    final recent = items.recent.take(6).toList();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: lightStatusBar,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 110),
        children: [
          Container(
            padding: EdgeInsets.fromLTRB(20, MediaQuery.paddingOf(context).top + 16, 20, 24),
            decoration: const BoxDecoration(
              gradient: AppColors.headerGradient,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
            ),
            child: Column(children: [
              Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(user == null ? 'Hola 👋' : 'Hola, ${user.firstName} 👋',
                        style: const TextStyle(fontSize: 14, color: Color(0xFFC7D6FF))),
                    const Text('Find It', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: Colors.white)),
                  ]),
                ),
                _BellButton(unread: unread),
              ]),
              const SizedBox(height: 16),
              Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => context.push('/search'),
                  child: const SizedBox(
                    height: 50,
                    child: Row(children: [
                      SizedBox(width: 16),
                      Icon(Icons.search_rounded, color: AppColors.textMuted),
                      SizedBox(width: 10),
                      Text('Buscar objeto, lugar…', style: TextStyle(fontSize: 14, color: AppColors.textMuted)),
                    ]),
                  ),
                ),
              ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (items.offline)
                const OfflineBanner(),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                const _CategoryButton(icon: Icons.grid_view_rounded, label: 'Todos', selected: true),
                for (final c in Category.values) _CategoryButton(icon: c.icon, label: c.label, category: c),
              ]),
              const SizedBox(height: 22),
              Row(children: [
                _Stat(value: items.lostToday(), label: 'Perdidos hoy', color: AppColors.primary, bg: AppColors.primarySoft),
                const SizedBox(width: 12),
                _Stat(value: items.countStatus(ItemStatus.found), label: 'Encontrados', color: AppColors.found, bg: AppColors.foundSoft),
                const SizedBox(width: 12),
                _Stat(value: items.countStatus(ItemStatus.returned), label: 'Devueltos', color: AppColors.returned, bg: AppColors.returnedSoft),
              ]),
              const SizedBox(height: 22),
              Row(children: [
                const Expanded(child: Text('Objetos recientes', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600))),
                TextButton(onPressed: () => context.push('/search'), child: const Text('Ver todos')),
              ]),
              const SizedBox(height: 6),
              // Estados de carga, error y vacío.
              if (items.loading && recent.isEmpty)
                const Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator()))
              else if (items.error != null && recent.isEmpty)
                EmptyState(icon: Icons.cloud_off_rounded, title: 'No se pudo cargar', message: items.error!)
              else if (recent.isEmpty)
                const EmptyState(
                    icon: Icons.inventory_2_outlined, title: 'Aún no hay reportes', message: 'Sé el primero en reportar un objeto.')
              else
                for (final item in recent) ...[
                  ItemCard(item: item, onTap: () => context.push('/item/${item.id}')),
                  const SizedBox(height: 12),
                ],
            ]),
          ),
        ],
      ),
    );
  }
}

class _BellButton extends StatelessWidget {
  const _BellButton({required this.unread});
  final int unread;

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Notificaciones, $unread sin leer',
        button: true,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () => context.push('/notifications'),
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.15), shape: BoxShape.circle),
            child: Badge(
              isLabelVisible: unread > 0,
              backgroundColor: const Color(0xFFFF5A5F),
              smallSize: 8,
              alignment: const AlignmentDirectional(0.45, -0.45),
              child: const Center(child: Icon(Icons.notifications_rounded, color: Colors.white, size: 22)),
            ),
          ),
        ),
      );
}

class _CategoryButton extends StatelessWidget {
  const _CategoryButton({required this.icon, required this.label, this.category, this.selected = false});
  final IconData icon;
  final String label;
  final Category? category;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => context.push(category == null ? '/search' : '/search?cat=${category!.name}'),
      child: Column(children: [
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: selected ? null : Border.all(color: AppColors.border),
          ),
          child: Icon(icon, color: selected ? Colors.white : AppColors.primary),
        ),
        const SizedBox(height: 6),
        Text(label,
            style: TextStyle(
                fontSize: 11, fontWeight: selected ? FontWeight.w600 : FontWeight.w500, color: selected ? AppColors.primary : AppColors.textMuted)),
      ]),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label, required this.color, required this.bg});
  final int value;
  final String label;
  final Color color;
  final Color bg;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('$value', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: color)),
            Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
          ]),
        ),
      );
}
