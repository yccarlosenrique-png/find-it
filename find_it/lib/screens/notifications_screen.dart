import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../app/theme.dart';
import '../models/chat.dart';
import '../providers/providers.dart';
import '../components/common.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  static (IconData, Color, Color) _style(NotificationKind k) => switch (k) {
        NotificationKind.message => (Icons.chat_rounded, AppColors.primary, AppColors.primarySoft),
        NotificationKind.match => (Icons.check_circle_rounded, AppColors.found, AppColors.foundSoft),
        NotificationKind.alert => (Icons.notifications_active_rounded, AppColors.warning, AppColors.warningSoft),
        NotificationKind.closed => (Icons.task_alt_rounded, AppColors.returned, AppColors.returnedSoft),
        NotificationKind.category => (Icons.campaign_rounded, AppColors.primary, AppColors.primarySoft),
      };

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<NotificationsProvider>();
    final all = provider.all;
    final now = DateTime.now();
    final today = all.where((n) => now.difference(n.createdAt).inHours < 24).toList();
    final older = all.where((n) => now.difference(n.createdAt).inHours >= 24).toList();

    Widget group(String title, List<AppNotification> list) {
      if (list.isEmpty) return const SizedBox.shrink();
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.only(top: 16, bottom: 10),
          child: Text(title.toUpperCase(),
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 0.6, color: AppColors.textMuted)),
        ),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(children: [
            for (var i = 0; i < list.length; i++) ...[
              if (i > 0) const Divider(),
              _tile(context, list[i]),
            ],
          ]),
        ),
      ]);
    }

    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 24), children: [
          Row(children: [
            CircleIconButton(icon: Icons.arrow_back_rounded, tooltip: 'Volver', onTap: () => context.pop()),
            const SizedBox(width: 12),
            const Expanded(child: Text('Notificaciones', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700))),
            TextButton(onPressed: provider.unread == 0 ? null : provider.markAllRead, child: const Text('Marcar leídas')),
          ]),
          if (all.isEmpty)
            const EmptyState(icon: Icons.notifications_none_rounded, title: 'Sin notificaciones', message: 'Aquí verás mensajes y avisos.'),
          group('Hoy', today),
          group('Anteriores', older),
        ]),
      ),
    );
  }

  Widget _tile(BuildContext context, AppNotification n) {
    final (icon, fg, bg) = _style(n.kind);
    return Material(
      color: n.read ? AppColors.surface : const Color(0xFFF4F7FF),
      child: InkWell(
        onTap: () {
          context.read<NotificationsProvider>().markRead(n);
          if (n.itemId == null) return;
          final route = n.kind == NotificationKind.message ? '/chat/${n.itemId}' : '/item/${n.itemId}';
          context.push(route);
        },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: fg, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(n.title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(n.body, style: const TextStyle(fontSize: 13, height: 1.4, color: AppColors.textMuted)),
                const SizedBox(height: 4),
                Text(Fmt.ago(n.createdAt), style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
              ]),
            ),
            if (!n.read)
              Container(
                margin: const EdgeInsets.only(top: 6, left: 8),
                width: 8,
                height: 8,
                decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
              ),
          ]),
        ),
      ),
    );
  }
}
