import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../app/theme.dart';
import '../models/chat.dart';
import '../models/item.dart';
import '../providers/providers.dart';
import '../components/common.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.itemId});
  final String itemId;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _text = TextEditingController();
  final _scroll = ScrollController();
  bool _opening = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _open());
  }

  /// La primera persona que escribe queda como contacto del caso; recién entonces
  /// las reglas de Firestore le permiten leer la conversación.
  Future<void> _open() async {
    final item = context.read<ItemsProvider>().byId(widget.itemId);
    final me = context.read<AuthProvider>().user;
    if (item != null && me != null && item.ownerId != me.id && item.contactEmail == null) {
      try {
        await context.read<ItemsProvider>().setContact(item.id, me);
      } catch (_) {}
    }
    if (!mounted) return;
    context.read<ChatProvider>().watch(widget.itemId);
    setState(() => _opening = false);
  }

  @override
  void dispose() {
    _text.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send(Item item, AppUser me) async {
    final t = _text.text;
    if (t.trim().isEmpty) return;
    _text.clear();
    try {
      await context.read<ChatProvider>().send(item, t, me);
      _scrollToEnd();
    } catch (_) {
      if (mounted) showSnack(context, 'No se pudo enviar. Revisa tu conexión.', icon: Icons.error_rounded);
    }
  }

  void _scrollToEnd() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) {
          _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
        }
      });

  @override
  Widget build(BuildContext context) {
    final item = context.watch<ItemsProvider>().byId(widget.itemId);
    final me = context.watch<AuthProvider>().user;
    final messages = context.watch<ChatProvider>().messages(widget.itemId);
    if (item == null || me == null) {
      return Scaffold(appBar: AppBar(), body: const Center(child: Text('Conversación no disponible')));
    }
    final isOwner = item.ownerId == me.id;
    final counterpart = isOwner ? (item.contactName ?? 'Persona interesada') : item.ownerName;
    final canConfirm = isOwner && item.status != ItemStatus.returned && messages.isNotEmpty;
    final taken = !isOwner && item.contactEmail != null && item.contactEmail != me.email;
    if (taken) {
      return Scaffold(
        appBar: AppBar(title: const Text('Conversación')),
        body: EmptyState(
          icon: Icons.lock_outline_rounded,
          title: 'Caso en conversación',
          message: '${item.ownerName} ya está coordinando la devolución con otra persona. '
              'Si crees que el objeto es tuyo, vuelve a intentarlo más tarde.',
        ),
      );
    }
    if (_opening) {
      return Scaffold(appBar: AppBar(), body: const Center(child: CircularProgressIndicator()));
    }
    _scrollToEnd();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        titleSpacing: 0,
        shape: const Border(bottom: BorderSide(color: AppColors.border)),
        title: Row(children: [
          Avatar(name: counterpart, size: 42),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(counterpart, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              const Row(children: [
                Icon(Icons.circle, size: 7, color: AppColors.found),
                SizedBox(width: 5),
                Text('En línea', style: TextStyle(fontSize: 12, color: AppColors.found)),
              ]),
            ]),
          ),
        ]),
        actions: [
          IconButton(
            tooltip: 'Llamar',
            onPressed: () => showSnack(context, 'Por privacidad, las llamadas se habilitan cuando ambos aceptan.', icon: Icons.call_rounded),
            icon: const Icon(Icons.call_rounded, color: AppColors.primary),
          ),
        ],
      ),
      body: Column(children: [
        Material(
          color: AppColors.primarySoft,
          child: InkWell(
            onTap: () => context.push('/item/${item.id}'),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(children: [
                SizedBox(width: 36, height: 36, child: ItemPhoto(item: item, radius: 8, iconSize: 18)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(item.title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    Text('${item.status.label} · ${item.place} · ${Fmt.date(item.date)}',
                        style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                  ]),
                ),
                const Text('Ver', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.primary)),
              ]),
            ),
          ),
        ),
        Expanded(
          child: ListView(
            controller: _scroll,
            padding: const EdgeInsets.all(16),
            children: [
              if (messages.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 40),
                  child: Text(
                    'Escribe a $counterpart para coordinar la devolución.\nTip: acuerden un lugar público del instituto.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.textMuted, height: 1.5),
                  ),
                )
              else
                Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(999)),
                    child: const Text('Hoy', style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
                  ),
                ),
              const SizedBox(height: 10),
              for (final m in messages) _Bubble(m, fromMe: m.fromEmail == me.email),
              if (canConfirm)
                Container(
                  margin: const EdgeInsets.only(top: 6),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: AppColors.foundSoft, borderRadius: BorderRadius.circular(14)),
                  child: Row(children: [
                    const Icon(Icons.handshake_rounded, color: AppColors.found),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(item.type == ItemType.lost ? '¿Ya recuperaste tu objeto?' : '¿Ya lo devolviste?',
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                    ),
                    FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: AppColors.found, minimumSize: const Size(0, 36)),
                      onPressed: () {
                        context.read<ItemsProvider>().setStatus(item.id, ItemStatus.returned);
                        context.read<NotificationsProvider>().add(AppNotification(
                              kind: NotificationKind.closed,
                              title: 'Caso cerrado',
                              body: '“${item.title}” fue devuelto. ¡Gracias, $counterpart!',
                              createdAt: DateTime.now(),
                              itemId: item.id,
                            ));
                        showSnack(context, '¡Genial! El caso quedó como devuelto.');
                      },
                      child: const Text('Confirmar', style: TextStyle(fontSize: 12)),
                    ),
                  ]),
                ),
            ],
          ),
        ),
        Container(
          padding: EdgeInsets.fromLTRB(16, 10, 16, 10 + MediaQuery.paddingOf(context).bottom),
          decoration: const BoxDecoration(color: AppColors.surface, border: Border(top: BorderSide(color: AppColors.border))),
          child: Row(children: [
            Expanded(
              child: TextField(
                controller: _text,
                textCapitalization: TextCapitalization.sentences,
                minLines: 1,
                maxLines: 4,
                onSubmitted: (_) => _send(item, me),
                decoration: InputDecoration(
                  hintText: 'Escribe un mensaje…',
                  fillColor: AppColors.bg,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(22), borderSide: BorderSide.none),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(22), borderSide: BorderSide.none),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(22), borderSide: BorderSide.none),
                ),
              ),
            ),
            const SizedBox(width: 10),
            IconButton.filled(
              tooltip: 'Enviar',
              style: IconButton.styleFrom(backgroundColor: AppColors.primary, fixedSize: const Size(44, 44)),
              onPressed: () => _send(item, me),
              icon: const Icon(Icons.send_rounded, color: Colors.white, size: 20),
            ),
          ]),
        ),
      ]),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble(this.m, {required this.fromMe});
  final ChatMessage m;
  final bool fromMe;

  @override
  Widget build(BuildContext context) => Align(
        alignment: fromMe ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          margin: const EdgeInsets.only(bottom: 10),
          constraints: const BoxConstraints(maxWidth: 260),
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
          decoration: BoxDecoration(
            color: fromMe ? AppColors.primary : AppColors.surface,
            border: fromMe ? null : Border.all(color: AppColors.border),
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(16),
              topRight: const Radius.circular(16),
              bottomLeft: Radius.circular(fromMe ? 16 : 4),
              bottomRight: Radius.circular(fromMe ? 4 : 16),
            ),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(m.text, style: TextStyle(fontSize: 14, height: 1.4, color: fromMe ? Colors.white : AppColors.text)),
            const SizedBox(height: 2),
            Text(Fmt.hm(m.sentAt), style: TextStyle(fontSize: 10, color: fromMe ? const Color(0xFFC7D6FF) : AppColors.textMuted)),
          ]),
        ),
      );
}
