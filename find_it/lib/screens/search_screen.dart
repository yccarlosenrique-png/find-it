import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../app/theme.dart';
import '../models/item.dart';
import '../providers/providers.dart';
import '../components/common.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, this.initialQuery = '', this.initialCategory});
  final String initialQuery;
  final String? initialCategory;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  late final _query = TextEditingController(text: widget.initialQuery);
  ItemStatus? _status;
  late Category? _category = Category.values.where((c) => c.name == widget.initialCategory).firstOrNull;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _openFilters() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (c) => StatefulBuilder(
        builder: (c, setSheet) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Filtrar por categoría', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final cat in [null, ...Category.values])
                ChoiceChip(
                  label: Text(cat?.label ?? 'Todas'),
                  avatar: cat == null ? null : Icon(cat.icon, size: 18),
                  selected: _category == cat,
                  onSelected: (_) {
                    setState(() => _category = cat);
                    setSheet(() {});
                  },
                ),
            ]),
            const SizedBox(height: 20),
            FilledButton(onPressed: () => Navigator.pop(c), child: const Text('Aplicar')),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ItemsProvider>();
    final results = provider.search(query: _query.text, status: _status, category: _category);
    final q = _query.text.trim();

    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: Row(children: [
              CircleIconButton(icon: Icons.arrow_back_rounded, tooltip: 'Volver', onTap: () => context.pop()),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _query,
                  autofocus: widget.initialQuery.isEmpty && widget.initialCategory == null,
                  textInputAction: TextInputAction.search,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Buscar objeto, lugar…',
                    prefixIcon: const Icon(Icons.search_rounded, color: AppColors.primary),
                    suffixIcon: q.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Borrar',
                            icon: const Icon(Icons.close_rounded, size: 18),
                            onPressed: () => setState(_query.clear),
                          ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Material(
                color: _category == null ? AppColors.primary : AppColors.primaryDark,
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: _openFilters,
                  child: const SizedBox(width: 48, height: 48, child: Icon(Icons.tune_rounded, color: Colors.white)),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 38,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                _chip('Todos', _status == null, () => setState(() => _status = null)),
                _chip('Perdidos', _status == ItemStatus.lost, () => setState(() => _status = ItemStatus.lost)),
                _chip('Encontrados', _status == ItemStatus.found, () => setState(() => _status = ItemStatus.found)),
                _chip('Devueltos', _status == ItemStatus.returned, () => setState(() => _status = ItemStatus.returned)),
                if (_category != null)
                  _chip('${_category!.label}  ✕', true, () => setState(() => _category = null), dark: false),
              ],
            ),
          ),
          Expanded(
            child: provider.loading && results.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : results.isEmpty
                ? SingleChildScrollView(
                    child: EmptyState(
                      icon: Icons.search_off_rounded,
                      title: 'Sin coincidencias',
                      message: q.isEmpty
                          ? 'No hay objetos con estos filtros. Prueba quitando alguno.'
                          : 'No encontramos objetos para “$q”. Prueba con otra palabra o crea una alerta y te avisaremos cuando alguien lo reporte.',
                      actions: [
                        if (q.isNotEmpty)
                          FilledButton.icon(
                            style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
                            onPressed: () {
                              final created = context.read<NotificationsProvider>().createAlert(q);
                              showSnack(context, created ? 'Alerta creada: te avisaremos si aparece “$q”.' : 'Ya tienes una alerta para “$q”.',
                                  icon: Icons.notifications_active_rounded);
                            },
                            icon: const Icon(Icons.notifications_active_rounded),
                            label: const Text('Crear alerta'),
                          ),
                        TextButton(onPressed: () => context.go('/publish'), child: const Text('Reportar como perdido')),
                      ],
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                    children: [
                      Text(
                        q.isEmpty
                            ? '${results.length} ${results.length == 1 ? 'objeto' : 'objetos'}'
                            : '${results.length} ${results.length == 1 ? 'resultado' : 'resultados'} para “$q”',
                        style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
                      ),
                      const SizedBox(height: 12),
                      for (final item in results) ...[
                        ItemCard(item: item, onTap: () => context.push('/item/${item.id}')),
                        const SizedBox(height: 12),
                      ],
                    ],
                  ),
          ),
        ]),
      ),
    );
  }

  Widget _chip(String label, bool selected, VoidCallback onTap, {bool dark = true}) {
    final bg = selected ? (dark ? AppColors.text : AppColors.primarySoft) : AppColors.surface;
    final fg = selected ? (dark ? Colors.white : AppColors.primary) : AppColors.text;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Material(
        color: bg,
        shape: StadiumBorder(side: selected ? BorderSide.none : const BorderSide(color: AppColors.border)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            child: Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: fg)),
          ),
        ),
      ),
    );
  }
}
