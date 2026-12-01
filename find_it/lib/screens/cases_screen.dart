import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../app/theme.dart';
import '../models/chat.dart';
import '../models/item.dart';
import '../providers/providers.dart';
import '../components/common.dart';

class CasesScreen extends StatelessWidget {
  const CasesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final mine = user == null ? <Item>[] : context.watch<ItemsProvider>().byOwner(user.id);
    final active = mine.where((i) => i.status != ItemStatus.returned).toList();
    final returned = mine.where((i) => i.status == ItemStatus.returned).toList();

    return DefaultTabController(
      length: 2,
      child: SafeArea(
        child: Column(children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('Mis casos', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
            ),
          ),
          TabBar(
            labelColor: AppColors.primary,
            unselectedLabelColor: AppColors.textMuted,
            indicatorColor: AppColors.primary,
            indicatorSize: TabBarIndicatorSize.tab,
            dividerColor: AppColors.border,
            labelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
            padding: const EdgeInsets.symmetric(horizontal: 20),
            tabs: [
              Tab(child: _TabLabel('Activos', active.length)),
              Tab(child: _TabLabel('Devueltos', returned.length)),
            ],
          ),
          Expanded(
            child: TabBarView(children: [
              _CaseList(items: active, emptyText: 'No tienes casos activos. Cuando reportes un objeto aparecerá aquí.'),
              _CaseList(items: returned, emptyText: 'Aún no cierras ningún caso.'),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _TabLabel extends StatelessWidget {
  const _TabLabel(this.text, this.count);
  final String text;
  final int count;

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        Text(text),
        const SizedBox(width: 6),
        Badge(
          label: Text('$count'),
          backgroundColor: AppColors.primary,
          textColor: Colors.white,
        ),
      ]);
}

class _CaseList extends StatelessWidget {
  const _CaseList({required this.items, required this.emptyText});
  final List<Item> items;
  final String emptyText;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return SingleChildScrollView(
        child: EmptyState(
          icon: Icons.inventory_2_outlined,
          title: 'Nada por aquí',
          message: emptyText,
          actions: [TextButton(onPressed: () => context.go('/publish'), child: const Text('Reportar un objeto'))],
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 110),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 14),
      itemBuilder: (_, i) => _CaseCard(item: items[i]),
    );
  }
}

class _CaseCard extends StatelessWidget {
  const _CaseCard({required this.item});
  final Item item;

  Future<void> _markReturned(BuildContext context) async {
    final ok = await confirm(context,
        title: 'Marcar como devuelto', message: '¿“${item.title}” ya está con su dueño? El caso pasará a Devueltos.', ok: 'Sí, cerrar');
    if (!ok || !context.mounted) return;
    context.read<ItemsProvider>().setStatus(item.id, ItemStatus.returned);
    context.read<NotificationsProvider>().add(AppNotification(
          kind: NotificationKind.closed,
          title: 'Caso cerrado',
          body: 'Marcaste “${item.title}” como devuelto. ¡Gracias por ayudar!',
          createdAt: DateTime.now(),
          itemId: item.id,
        ));
    showSnack(context, '¡Caso cerrado! Se movió a Devueltos.');
  }

  Future<void> _delete(BuildContext context) async {
    final ok = await confirm(context,
        title: 'Eliminar publicación', message: 'Se eliminará “${item.title}” y no podrá recuperarse.', ok: 'Eliminar', danger: true);
    if (!ok || !context.mounted) return;
    context.read<ItemsProvider>().delete(item.id);
    showSnack(context, 'Publicación eliminada.', icon: Icons.delete_rounded);
  }

  @override
  Widget build(BuildContext context) {
    final chat = context.watch<ChatProvider>()..watch(item.id);
    final myEmail = context.read<AuthProvider>().user?.email ?? '';
    final msgs = chat.unreadFor(item.id, myEmail);
    final returned = item.status == ItemStatus.returned;
    final ready = item.status == ItemStatus.found && item.contactName != null;
    final msgText = returned
        ? 'Devuelto${item.contactName != null ? ' con ayuda de ${item.contactName}' : ''}'
        : ready
            ? '${item.contactName!.split(' ').first} quiere devolverlo'
            : msgs > 0
                ? '$msgs ${msgs == 1 ? 'mensaje' : 'mensajes'}'
                : 'Sin mensajes';
    final accent = returned ? AppColors.returned : (ready ? AppColors.found : AppColors.primary);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: [
        ItemCard(
          item: item,
          bordered: false,
          onTap: () => context.push('/item/${item.id}'),
          trailing: PopupMenuButton<String>(
            tooltip: 'Opciones',
            icon: const Icon(Icons.more_vert_rounded, color: AppColors.textMuted),
            onSelected: (v) => switch (v) {
              'ver' => context.push('/item/${item.id}'),
              'chat' => context.push('/chat/${item.id}'),
              'edit' => context.push('/edit/${item.id}'),
              _ => _delete(context),
            },
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'ver', child: Text('Ver publicación')),
              if (!returned) const PopupMenuItem(value: 'edit', child: Text('Editar')),
              if (!returned) const PopupMenuItem(value: 'chat', child: Text('Abrir chat')),
              const PopupMenuItem(value: 'del', child: Text('Eliminar', style: TextStyle(color: AppColors.danger))),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: Row(children: [
            Expanded(
              child: InkWell(
                onTap: returned ? null : () => context.push('/chat/${item.id}'),
                child: Row(children: [
                  Icon(returned ? Icons.task_alt_rounded : Icons.chat_bubble_rounded, size: 16, color: accent),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(msgText,
                        overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: accent)),
                  ),
                ]),
              ),
            ),
            if (!returned)
              Material(
                color: ready ? AppColors.found : AppColors.bg,
                borderRadius: BorderRadius.circular(10),
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => _markReturned(context),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Row(children: [
                      Icon(Icons.task_alt_rounded, size: 16, color: ready ? Colors.white : AppColors.text),
                      const SizedBox(width: 6),
                      Text('Marcar devuelto',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: ready ? Colors.white : AppColors.text)),
                    ]),
                  ),
                ),
              ),
          ]),
        ),
      ]),
    );
  }
}
