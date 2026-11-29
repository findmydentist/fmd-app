import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/tokens.dart';
import '../../../core/api/api_error.dart';
import '../../../core/format.dart';
import '../../../core/widgets/scaffolds.dart';
import '../../../core/widgets/ui.dart';
import '../data/records_repository.dart';
import 'record_widgets.dart';
import 'share_sheet.dart';

/// The patient's records: library and who it is shared with.
class RecordsScreen extends ConsumerStatefulWidget {
  const RecordsScreen({super.key});
  @override
  ConsumerState<RecordsScreen> createState() => _RecordsScreenState();
}

class _RecordsScreenState extends ConsumerState<RecordsScreen> {
  int _tab = 0;
  String? _type;

  @override
  Widget build(BuildContext context) {
    final records = ref.watch(recordsProvider);
    final shares = ref.watch(sharesProvider).value ?? const <RecordShare>[];
    final active = shares.where((s) => s.active).length;
    return TabPage(
      onRefresh: () async => ref
        ..invalidate(recordsProvider)
        ..invalidate(sharesProvider),
      children: [
        const Heading('Records', sub: 'Your X-rays, reports and prescriptions in one private place.'),
        ...records.when(
          skipLoadingOnReload: true,
          loading: () => [const SkeletonList(count: 3, height: 120)],
          error: (e, _) => [ErrorView(e, onRetry: () => ref.invalidate(recordsProvider))],
          data: (all) {
            final types = {for (final r in all) r.type};
            final shown = all.where((r) => _type == null || r.type == _type).toList();
            return [
              PrivacyBanner(count: all.length, shares: active),
              const Gap(14),
              Row(
                children: [
                  Expanded(
                    child: Btn('Upload', icon: 'upload', onPressed: _upload),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Btn.secondary(
                      'Share',
                      icon: 'share',
                      onPressed: all.isEmpty ? null : () => showShareSheet(context),
                    ),
                  ),
                ],
              ),
              const Gap(16),
              Segmented(
                tabs: ['My records', 'Shared${active > 0 ? ' ($active)' : ''}'],
                index: _tab,
                onChanged: (i) => setState(() => _tab = i),
              ),
              const Gap(14),
              if (_tab == 0) ...[
                if (all.isEmpty)
                  const StateView(
                    icon: 'folder',
                    title: 'No records yet',
                    body: 'Upload an X-ray or a prescription. Records a clinic releases to you also appear here.',
                  )
                else ...[
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final t in [null, ...recordTypes.keys.where(types.contains)])
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(
                                t == null ? 'All' : recordTypes[t]!,
                                style: const TextStyle(fontSize: 12.5, color: T.fg),
                              ),
                              selected: _type == t,
                              showCheckmark: false,
                              selectedColor: T.soft,
                              backgroundColor: T.surface,
                              side: BorderSide(color: _type == t ? T.accent : T.border),
                              shape: const StadiumBorder(),
                              onSelected: (_) => setState(() => _type = t),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const Gap(12),
                  GridView.count(
                    crossAxisCount: MediaQuery.sizeOf(context).width > 600 ? 3 : 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    // Taller when the system text is larger, so titles don't overflow.
                    childAspectRatio: .78 / MediaQuery.textScalerOf(context).scale(1).clamp(1, 1.5),
                    children: [for (final r in shown) RecordCard(r, onTap: () => context.push('/record/${r.id}'))],
                  ),
                ],
              ] else
                ..._shares(shares, all),
            ];
          },
        ),
      ],
    );
  }

  List<Widget> _shares(List<RecordShare> shares, List<HealthRecord> all) {
    if (shares.isEmpty) {
      return [
        const StateView(
          icon: 'share',
          title: 'Nothing shared',
          body: 'Only you can see your records until you share them.',
        ),
      ];
    }
    final names = {for (final r in all) r.id: r.title};
    return [
      for (final s in shares)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: CardBox(
            edge: s.active ? T.accent : null,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(s.recipient, style: T.h3)),
                    Pill(switch (s.state) {
                      'active' => 'Active',
                      'expired' => 'Expired',
                      _ => 'Stopped',
                    }, color: s.active ? T.ok : T.muted),
                  ],
                ),
                const Gap(6),
                Text(s.recordIds.map((id) => names[id]).whereType<String>().join(' · '), style: T.bodyMuted),
                if (s.note != null) Text('“${s.note}”', style: T.small),
                if (s.active) ...[
                  const Gap(8),
                  Row(
                    children: [
                      const FmdIcon('clock', size: 14, color: T.muted),
                      const SizedBox(width: 6),
                      Expanded(child: Text('Ends on ${fmtDate(s.expiresAt)}', style: T.small)),
                    ],
                  ),
                  const Gap(10),
                  Btn.small(
                    'Stop sharing',
                    kind: BtnKind.danger,
                    busyLabel: 'Stopping…',
                    onPressed: () async {
                      try {
                        await ref.read(recordsRepoProvider).stopSharing(s.id);
                        if (mounted) toast(context, 'Sharing stopped. They can no longer open these.');
                      } catch (e) {
                        if (mounted) toast(context, ApiError.from(e).message);
                      }
                    },
                  ),
                ],
              ],
            ),
          ),
        ),
    ];
  }

  Future<void> _upload() async {
    final source = await showModalBottomSheet<String>(
      useRootNavigator: true,
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(T.pad, 0, T.pad, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Add a record', style: T.cardTitle),
              const Gap(14),
              Btn('Take a photo', icon: 'camera', onPressed: () => Navigator.pop(c, 'camera')),
              const Gap(10),
              Btn.secondary('Choose a photo or PDF', icon: 'file', onPressed: () => Navigator.pop(c, 'file')),
            ],
          ),
        ),
      ),
    );
    if (source == null) return;
    String? path, name;
    if (source == 'camera') {
      final f = await ImagePicker().pickImage(
        source: ImageSource.camera,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 80,
      );
      path = f?.path;
      name = f?.name;
    } else {
      final f = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png', 'webp'],
      );
      path = f?.path;
      name = f?.name;
    }
    if (path == null || name == null || !mounted) return;
    await showModalBottomSheet<void>(
      useRootNavigator: true,
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _UploadSheet(path: path!, name: name!),
    );
  }
}

class _UploadSheet extends ConsumerStatefulWidget {
  const _UploadSheet({required this.path, required this.name});
  final String path, name;
  @override
  ConsumerState<_UploadSheet> createState() => _UploadSheetState();
}

class _UploadSheetState extends ConsumerState<_UploadSheet> {
  final _title = TextEditingController();
  String _type = 'report';
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_title.text.trim().isEmpty) return setState(() => _error = 'Give the record a title');
    setState(() => _error = null);
    try {
      await ref
          .read(recordsRepoProvider)
          .upload(path: widget.path, filename: widget.name, title: _title.text.trim(), type: _type);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) setState(() => _error = ApiError.from(e).message);
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(T.pad, 0, T.pad, 16 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Name this record', style: T.cardTitle),
          const Gap(4),
          Text(widget.name, style: T.small),
          const Gap(14),
          Field(label: 'Title', controller: _title, maxLength: 120, hint: 'e.g. X-ray from my previous dentist'),
          SelectField<String>(
            label: 'Type',
            items: recordTypes,
            value: _type,
            onChanged: (v) => setState(() => _type = v ?? 'other'),
          ),
          ErrorBox(_error),
          Btn('Save record', busyLabel: 'Uploading…', onPressed: _save),
        ],
      ),
    ),
  );
}
