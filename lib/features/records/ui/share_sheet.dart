import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/tokens.dart';
import '../../../core/api/api_error.dart';
import '../../../core/models/json.dart';
import '../../../core/widgets/ui.dart';
import '../data/records_repository.dart';

Future<void> showShareSheet(BuildContext context, {List<String> selected = const []}) => showModalBottomSheet<void>(
  useRootNavigator: true,
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  builder: (_) => _ShareSheet(selected),
);

class _ShareSheet extends ConsumerStatefulWidget {
  const _ShareSheet(this.selected);
  final List<String> selected;
  @override
  ConsumerState<_ShareSheet> createState() => _ShareSheetState();
}

class _ShareSheetState extends ConsumerState<_ShareSheet> {
  final _q = TextEditingController(), _note = TextEditingController();
  late final Set<String> _records = {...widget.selected};
  J? _to;
  int _days = 7;
  String? _error;

  @override
  void dispose() {
    _q.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _share() async {
    if (_to == null) return setState(() => _error = 'Choose who to share with.');
    if (_records.isEmpty) return setState(() => _error = 'Choose at least one record to share.');
    setState(() => _error = null);
    try {
      await ref
          .read(recordsRepoProvider)
          .share(
            recipient: _to!,
            records: _records.toList(),
            days: _days,
            note: _note.text.trim().isEmpty ? null : _note.text.trim(),
          );
      if (!mounted) return;
      toast(context, 'Shared with ${_to!['name']} for $_days days.');
      Navigator.pop(context);
    } catch (e) {
      if (mounted) setState(() => _error = ApiError.from(e).message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final records = ref.watch(recordsProvider).value ?? const <HealthRecord>[];
    final found = ref.watch(recipientsProvider(_q.text.trim())).value ?? const <J>[];
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(T.pad, 0, T.pad, 16 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Share records', style: T.cardTitle),
          const Gap(4),
          Text('Only the records you tick, only with who you choose. You can stop at any time.', style: T.small),
          const Gap(16),
          Text('1. Who with?', style: T.h3),
          const Gap(8),
          if (_to == null) ...[
            TextField(
              controller: _q,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(hintText: 'Search a dentist or clinic on FMD'),
            ),
            for (final r in found)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Avatar(name: r['name'] as String, size: 40),
                title: Text(r['name'] as String, style: T.body),
                subtitle: Text(r['detail'] as String? ?? '', style: T.small),
                onTap: () => setState(() => _to = r),
              ),
          ] else
            CardBox(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Avatar(name: _to!['name'] as String, size: 40),
                  const SizedBox(width: 12),
                  Expanded(child: Text(_to!['name'] as String, style: T.h3)),
                  LinkText('Change', onTap: () => setState(() => _to = null)),
                ],
              ),
            ),
          const Gap(16),
          Text('2. Which records?', style: T.h3),
          for (final r in records)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: _records.contains(r.id),
              onChanged: (v) => setState(() => v == true ? _records.add(r.id) : _records.remove(r.id)),
              title: Text(r.title, style: T.body),
              subtitle: Text(recordTypes[r.type] ?? r.type, style: T.small),
            ),
          const Gap(12),
          Text('3. For how long?', style: T.h3),
          const Gap(8),
          Segmented(
            tabs: const ['7 days', '30 days'],
            index: _days == 7 ? 0 : 1,
            onChanged: (i) => setState(() => _days = i == 0 ? 7 : 30),
          ),
          const Gap(14),
          Field(
            label: 'Note for them',
            optional: true,
            controller: _note,
            maxLength: 200,
            hint: 'e.g. for my second opinion',
          ),
          ErrorBox(_error),
          Btn('Share', icon: 'share', busyLabel: 'Sharing…', onPressed: _share),
        ],
      ),
    );
  }
}
