import 'package:flutter/material.dart';
import '../../../design/app_colors.dart';
import '../../../design/app_pill.dart';
import '../../../design/app_sheet.dart';
import '../../../models/instrument_catalog.dart';

/// Optional "Looking for these instruments" row. Tapping it opens a rounded
/// sheet with a search box and instruments grouped by family. Nothing ticked
/// means the backend works the instruments out itself.
class InstrumentPicker extends StatelessWidget {
  final Set<String> selected;
  final bool enabled;
  final ValueChanged<Set<String>> onChanged;

  const InstrumentPicker({
    super.key,
    required this.selected,
    required this.enabled,
    required this.onChanged,
  });

  String _summary() {
    if (selected.isEmpty) return 'Automatic';
    final names = [
      for (final o in instrumentCatalog)
        if (selected.contains(o.id)) o.label
    ];
    return names.join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Semantics(
      button: true,
      label: 'Instruments, ${_summary()}',
      child: Material(
        color: c.soft.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: enabled
              ? () => showAppSheet(context,
                  title: 'Instruments',
                  child: _InstrumentSheet(initial: selected, onChanged: onChanged))
              : null,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(children: [
                Icon(Icons.piano_rounded, size: 22, color: c.accent),
                const SizedBox(width: 12),
                Text('Instruments',
                    style: TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w600, color: c.text)),
                const SizedBox(width: 10),
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                        color: c.card, borderRadius: BorderRadius.circular(12)),
                    child: Text(_summary(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: c.onSoft)),
                  ),
                ),
                const Spacer(),
                Icon(Icons.chevron_right_rounded, color: c.muted),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _InstrumentSheet extends StatefulWidget {
  final Set<String> initial;
  final ValueChanged<Set<String>> onChanged;
  const _InstrumentSheet({required this.initial, required this.onChanged});

  @override
  State<_InstrumentSheet> createState() => _InstrumentSheetState();
}

class _InstrumentSheetState extends State<_InstrumentSheet> {
  final _search = TextEditingController();
  late Set<String> _chosen = {...widget.initial};

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _set(Set<String> next) {
    setState(() => _chosen = next);
    widget.onChanged(next);
  }

  void _toggle(String id) {
    final next = {..._chosen};
    next.contains(id) ? next.remove(id) : next.add(id);
    _set(next);
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final matches = searchInstruments(_search.text);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      TextField(
        controller: _search,
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
          hintText: 'Search instruments',
          prefixIcon: const Icon(Icons.search_rounded),
          filled: true,
          fillColor: c.card,
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
          suffixIcon: _search.text.isEmpty
              ? null
              : IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => setState(_search.clear)),
        ),
      ),
      const SizedBox(height: 12),
      if (_chosen.isNotEmpty)
        Align(
          alignment: Alignment.centerLeft,
          child: AppPill(
            label: 'Clear all (${_chosen.length})',
            icon: Icons.clear_all_rounded,
            semanticLabel: 'Clear all instruments',
            active: true,
            onTap: () => _set({}),
          ),
        ),
      if (matches.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Text('Nothing matches "${_search.text}".',
              style: TextStyle(color: c.muted)),
        ),
      for (final family in InstrumentFamily.values) ..._family(c, family, matches),
    ]);
  }

  List<Widget> _family(AppColors c, InstrumentFamily family, List<InstrumentOption> matches) {
    final inFamily = [for (final o in matches) if (o.family == family) o];
    if (inFamily.isEmpty) return const [];
    return [
      Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 4),
        child: Text(family.label,
            style: TextStyle(
                fontSize: 13, fontWeight: FontWeight.w700, color: c.accent)),
      ),
      Wrap(spacing: 8, children: [
        for (final option in inFamily)
          AppPill(
            label: option.label,
            semanticLabel: option.label,
            active: _chosen.contains(option.id),
            onTap: () => _toggle(option.id),
          ),
      ]),
    ];
  }
}
