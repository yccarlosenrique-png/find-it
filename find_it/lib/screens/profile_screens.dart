import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../app/theme.dart';
import '../main.dart' show lightStatusBar;
import '../models/item.dart';
import '../providers/providers.dart';
import '../components/common.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _edit(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    final name = TextEditingController(text: auth.user!.name);
    final phone = TextEditingController(text: auth.user!.phone);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Editar perfil'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: name, decoration: const InputDecoration(labelText: 'Nombre')),
          const SizedBox(height: 12),
          TextField(controller: phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Teléfono')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Guardar')),
        ],
      ),
    );
    if (ok == true) {
      auth.updateProfile(name: name.text, phone: phone.text);
      if (context.mounted) showSnack(context, 'Perfil actualizado.');
    }
    name.dispose();
    phone.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    if (user == null) return const SizedBox.shrink();
    final mine = context.watch<ItemsProvider>().byOwner(user.id);
    final returned = mine.where((i) => i.status == ItemStatus.returned).length;
    final notif = context.watch<NotificationsProvider>();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: lightStatusBar,
      child: ListView(padding: const EdgeInsets.only(bottom: 110), children: [
        Container(
          padding: EdgeInsets.fromLTRB(20, MediaQuery.paddingOf(context).top + 20, 20, 28),
          decoration: const BoxDecoration(
            gradient: AppColors.headerGradient,
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
          ),
          child: Column(children: [
            Avatar(name: user.name, size: 92, light: true),
            const SizedBox(height: 14),
            Text(user.name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Colors.white)),
            Text('${user.role} · Jorge Basadre', style: const TextStyle(fontSize: 13, color: Color(0xFFC7D6FF))),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.all(20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              padding: const EdgeInsets.symmetric(vertical: 16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: IntrinsicHeight(
                child: Row(children: [
                  _stat('${mine.length}', 'Publicados', AppColors.text),
                  const VerticalDivider(),
                  _stat('$returned', 'Devueltos', AppColors.found),
                  const VerticalDivider(),
                  _stat('4.9', 'Reputación', AppColors.warning),
                ]),
              ),
            ),
            _section('Cuenta'),
            _menu([
              _row(Icons.person_rounded, 'Editar perfil', onTap: () => _edit(context)),
              _row(Icons.mail_rounded, 'Correo', value: user.email),
              _row(Icons.call_rounded, 'Teléfono', value: user.phone, onTap: () => _edit(context)),
              _row(Icons.notifications_rounded, 'Notificaciones',
                  trailing: Switch(value: notif.enabled, onChanged: notif.toggle, activeThumbColor: AppColors.primary)),
            ]),
            _section('General'),
            _menu([
              _row(Icons.bookmark_rounded, 'Guardados en este teléfono', value: '${context.watch<ItemsProvider>().savedItems.length}', onTap: () => context.push('/saved')),
              _row(Icons.help_rounded, 'Ayuda y manual de usuario', onTap: () => context.push('/help')),
              _row(Icons.shield_rounded, 'Privacidad y seguridad',
                  onTap: () => showDialog<void>(
                        context: context,
                        builder: (c) => AlertDialog(
                          title: const Text('Privacidad'),
                          content: const Text(
                              'Tu correo y teléfono no se muestran públicamente. Solo puedes chatear sobre un objeto específico, '
                              'y únicamente el autor puede editar, cerrar o eliminar su publicación.\n\n'
                              'Recomendación: entrega o recibe objetos en lugares públicos del instituto.'),
                          actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('Entendido'))],
                        ),
                      )),
              _row(Icons.logout_rounded, 'Cerrar sesión', danger: true, onTap: () async {
                final ok = await confirm(context, title: 'Cerrar sesión', message: '¿Seguro que deseas salir?', ok: 'Salir', danger: true);
                if (!ok || !context.mounted) return;
                context.read<AuthProvider>().logout();
                context.go('/welcome');
              }),
            ]),
          ]),
        ),
      ]),
    );
  }

  Widget _stat(String n, String l, Color c) => Expanded(
        child: Column(children: [
          Text(n, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: c)),
          Text(l, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
        ]),
      );

  Widget _section(String t) => Padding(
        padding: const EdgeInsets.only(top: 22, bottom: 10),
        child: Text(t.toUpperCase(),
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 0.6, color: AppColors.textMuted)),
      );

  Widget _menu(List<Widget> rows) => Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(children: [
          for (var i = 0; i < rows.length; i++) ...[if (i > 0) const Divider(), rows[i]],
        ]),
      );

  Widget _row(IconData icon, String label, {String? value, VoidCallback? onTap, Widget? trailing, bool danger = false}) => ListTile(
        onTap: onTap,
        leading: Icon(icon, color: danger ? AppColors.danger : AppColors.primary),
        title: Text(label,
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: danger ? AppColors.danger : AppColors.text)),
        trailing: trailing ??
            Row(mainAxisSize: MainAxisSize.min, children: [
              if (value != null)
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 170),
                  child: Text(value, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, color: AppColors.textMuted)),
                ),
              if (onTap != null && !danger) const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
            ]),
      );
}

/// Manual de usuario dentro de la app (también sirve de base para el entregable).
class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  static const _steps = [
    (Icons.login_rounded, 'Crea tu cuenta', 'Desde Bienvenida toca “Inicia sesión” → “Registrarme”. Usa tu correo institucional.'),
    (Icons.search_rounded, 'Busca un objeto', 'En Inicio toca el buscador y escribe una palabra (ej. “mochila”). Filtra por estado o categoría con el botón de ajustes.'),
    (Icons.notifications_active_rounded, 'Crea una alerta', 'Si no hay resultados, toca “Crear alerta”: te avisaremos cuando alguien publique algo que coincida.'),
    (Icons.add_circle_rounded, 'Reporta un objeto', 'Toca “Publicar”, elige “Lo perdí” o “Lo encontré”, agrega fotos, datos y marca el lugar en el mapa.'),
    (Icons.chat_rounded, 'Contacta', 'En el detalle de un objeto toca “Contactar” para coordinar la entrega por chat.'),
    (Icons.task_alt_rounded, 'Cierra el caso', 'Cuando recuperes o devuelvas el objeto, toca “Marcar devuelto” en Mis casos o en el chat.'),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Manual de usuario')),
        body: ListView.separated(
          padding: const EdgeInsets.all(20),
          itemCount: _steps.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (_, i) {
            final (icon, title, body) = _steps[i];
            return Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(12)),
                  child: Icon(icon, color: AppColors.primary),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${i + 1}. $title', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    Text(body, style: const TextStyle(fontSize: 13, height: 1.5, color: AppColors.textMuted)),
                  ]),
                ),
              ]),
            );
          },
        ),
      );
}

/// Objetos marcados como "Guardados" (tabla `saved_items` de SQLite).
class SavedScreen extends StatelessWidget {
  const SavedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final items = context.watch<ItemsProvider>();
    final saved = items.savedItems;
    return Scaffold(
      appBar: AppBar(title: const Text('Guardados')),
      body: saved.isEmpty
          ? const SingleChildScrollView(
              child: EmptyState(
                icon: Icons.bookmark_border_rounded,
                title: 'Sin guardados',
                message: 'Toca el marcador en el detalle de un objeto para guardarlo en este teléfono, aunque no tengas internet.',
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(20),
              itemCount: saved.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (_, i) {
                final item = saved[i];
                return Dismissible(
                  key: ValueKey(item.id),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 24),
                    decoration: BoxDecoration(color: AppColors.danger, borderRadius: BorderRadius.circular(16)),
                    child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
                  ),
                  onDismissed: (_) {
                    items.toggleSaved(item.id);
                    showSnack(context, 'Quitado de Guardados.', icon: Icons.bookmark_remove_rounded);
                  },
                  child: ItemCard(item: item, onTap: () => context.push('/item/${item.id}')),
                );
              },
            ),
    );
  }
}
