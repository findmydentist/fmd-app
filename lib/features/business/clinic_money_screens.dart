import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens.dart';
import '../../core/api/api_error.dart';
import '../../core/format.dart';
import '../../core/models/json.dart';
import '../../core/state.dart';
import '../../core/widgets/scaffolds.dart';
import '../../core/widgets/ui.dart';
import 'business_repository.dart';

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value, [this.sub]);
  final String label, value;
  final String? sub;
  @override
  Widget build(BuildContext context) => Expanded(
    child: CardBox(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: T.small),
          const Gap(4),
          Text(value, style: T.cardTitle),
          if (sub != null) Text(sub!, style: T.small),
        ],
      ),
    ),
  );
}

/// Clinic OS → Billing: collections and recording a payment at the desk.
class BillingScreen extends ConsumerWidget {
  const BillingScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final clinic = ref.watch(activeClinicProvider);
    if (clinic == null) return const PushedPage(title: 'Billing', children: []);
    final r = ref.watch(billsProvider(clinic));
    return PushedPage(
      title: 'Billing',
      children: r.when(
        skipLoadingOnReload: true,
        loading: () => [const SkeletonList(count: 3, height: 90)],
        error: (e, _) => [ErrorView(e, onRetry: () => ref.invalidate(billsProvider(clinic)))],
        data: (d) {
          final bills = objs(d['bills']);
          return [
            Row(
              children: [
                _Stat('Collected today', rupees(d['today'] as int)),
                const SizedBox(width: 10),
                _Stat('This month', rupees(d['month'] as int), '${bills.length} bills'),
              ],
            ),
            const Gap(12),
            Btn(
              'Record a payment',
              icon: 'plus',
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                useRootNavigator: true,
                isScrollControlled: true,
                showDragHandle: true,
                builder: (_) => _BillSheet(clinic, (d['fees'] as Map).cast<String, dynamic>()),
              ),
            ),
            const Gap(14),
            for (final x in bills)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: CardBox(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(x['patient'] as String, style: T.h3),
                            Text(objs(x['items']).map((i) => i['what']).join(', '), style: T.small),
                            Text('${x['mode']} · ${fmtAgo(DateTime.parse(x['at'] as String))}', style: T.small),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(rupees(x['total'] as int), style: T.h3),
                          const Gap(4),
                          const Pill('Paid', color: T.ok),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
          ];
        },
      ),
    );
  }
}

class _BillSheet extends ConsumerStatefulWidget {
  const _BillSheet(this.clinic, this.fees);
  final String clinic;
  final Map<String, dynamic> fees;
  @override
  ConsumerState<_BillSheet> createState() => _BillSheetState();
}

class _BillSheetState extends ConsumerState<_BillSheet> {
  final _patient = TextEditingController();
  final _picked = <String>{};
  String _mode = 'UPI';
  String? _error;

  @override
  void dispose() {
    _patient.dispose();
    super.dispose();
  }

  int get _total => _picked.fold(0, (s, k) => s + (widget.fees[k] as int));

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(T.pad, 0, T.pad, 16 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Record a payment', style: T.cardTitle),
          const Gap(12),
          Field(label: 'Patient', controller: _patient, maxLength: 120),
          const FieldLabel('Items'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final e in widget.fees.entries)
                FilterChip(
                  label: Text(
                    '${e.key} · ${rupees(e.value as int)}',
                    style: const TextStyle(fontSize: 12.5, color: T.fg),
                  ),
                  selected: _picked.contains(e.key),
                  selectedColor: T.soft,
                  backgroundColor: T.surface2,
                  side: BorderSide.none,
                  checkmarkColor: T.accent,
                  onSelected: (on) => setState(() => on ? _picked.add(e.key) : _picked.remove(e.key)),
                ),
            ],
          ),
          const Gap(14),
          Segmented(
            tabs: const ['UPI', 'Cash', 'Card'],
            index: ['UPI', 'Cash', 'Card'].indexOf(_mode),
            onChanged: (i) => setState(() => _mode = ['UPI', 'Cash', 'Card'][i]),
          ),
          const Gap(14),
          ErrorBox(_error),
          Btn(
            'Save · ${rupees(_total)}',
            busyLabel: 'Saving…',
            onPressed: () async {
              setState(() => _error = null);
              try {
                await ref.read(businessRepoProvider).bill(widget.clinic, {
                  'patient': _patient.text,
                  'mode': _mode,
                  'items': [
                    for (final k in _picked) {'what': k, 'amount': widget.fees[k]},
                  ],
                });
                if (context.mounted) Navigator.pop(context);
              } catch (e) {
                if (mounted) setState(() => _error = ApiError.from(e).message);
              }
            },
          ),
        ],
      ),
    ),
  );
}

/// Clinic OS → Reports (owners): the last 7 days.
class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final clinic = ref.watch(activeClinicProvider);
    if (clinic == null) return const PushedPage(title: 'Reports', children: []);
    final r = ref.watch(reportsProvider(clinic));
    return PushedPage(
      title: 'Reports',
      children: r.when(
        loading: () => [const SkeletonList(count: 3, height: 120)],
        error: (e, _) => [ErrorView(e, onRetry: () => ref.invalidate(reportsProvider(clinic)))],
        data: (d) {
          final days = objs(d['days']);
          return [
            Text('Last 7 days', style: T.h3),
            const Gap(10),
            Row(
              children: [
                _Stat('Net revenue', rupees(d['revenue'] as int)),
                const SizedBox(width: 10),
                _Stat('Visits', '${d['visits']}', '${d['completed']} completed'),
              ],
            ),
            const Gap(10),
            Row(
              children: [
                _Stat('No-show rate', '${d['no_show_rate']}%'),
                const SizedBox(width: 10),
                _Stat('Patients', '${d['patients']}', '${d['fmd_bookings']} booked on FMD'),
              ],
            ),
            const Gap(16),
            _Bars('Revenue per day', [
              for (final x in days) (x['date'] as String, (x['revenue'] as int).toDouble()),
            ], money: true),
            const Gap(12),
            _Bars('Visits per day', [for (final x in days) (x['date'] as String, (x['visits'] as int).toDouble())]),
          ];
        },
      ),
    );
  }
}

class _Bars extends StatelessWidget {
  const _Bars(this.title, this.points, {this.money = false});
  final String title;
  final List<(String, double)> points;
  final bool money;
  @override
  Widget build(BuildContext context) {
    final top = points.fold<double>(0, (m, p) => p.$2 > m ? p.$2 : m);
    return CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: T.h3),
          const Gap(12),
          SizedBox(
            height: 150,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final (date, v) in points)
                  Expanded(
                    child: Semantics(
                      label: '${fmtDateIso(date)}: ${money ? rupees(v) : v.round()}',
                      excludeSemantics: true,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            money ? (v >= 1000 ? '${(v / 1000).toStringAsFixed(1)}k' : '${v.round()}') : '${v.round()}',
                            style: T.small,
                          ),
                          const Gap(4),
                          Container(
                            height: top == 0 ? 2 : 2 + 104 * v / top,
                            margin: const EdgeInsets.symmetric(horizontal: 5),
                            decoration: BoxDecoration(color: T.accent, borderRadius: BorderRadius.circular(6)),
                          ),
                          const Gap(6),
                          Text(DateTime.parse(date).day.toString(), style: T.small),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Clinic OS → Suppliers (owners): dental companies' products; request a quote.
class SuppliersScreen extends ConsumerWidget {
  const SuppliersScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final clinic = ref.watch(activeClinicProvider);
    if (clinic == null) return const PushedPage(title: 'Suppliers', children: []);
    final r = ref.watch(suppliersProvider(clinic));
    return PushedPage(
      title: 'Suppliers',
      children: r.when(
        skipLoadingOnReload: true,
        loading: () => [const SkeletonList(count: 2, height: 160)],
        error: (e, _) => [ErrorView(e, onRetry: () => ref.invalidate(suppliersProvider(clinic)))],
        data: (d) => [
          Text('Dental companies on FMD. Companies are checked by FMD; nothing here is an advert.', style: T.bodyMuted),
          const Gap(14),
          for (final s in objs(d['suppliers']))
            CardBox(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s['name'] as String, style: T.cardTitle),
                  Text('${s['city']} · ${s['about']}', style: T.small),
                  const Gap(8),
                  for (final p in objs(s['products']))
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(p['name'] as String, style: T.body),
                      subtitle: Text(p['price'] as String, style: T.small),
                      trailing: Btn.small('Quote', onPressed: () => _quote(context, ref, clinic, s, p)),
                    ),
                ],
              ),
            ),
          if (objs(d['quotes']).isNotEmpty) ...[
            const Gap(16),
            const SectionTitle('Your quote requests'),
            for (final q in objs(d['quotes']))
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: CardBox(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(child: Text('${q['product']} × ${q['quantity']}', style: T.h3)),
                          Pill(
                            q['status'] == 'answered' ? 'Answered' : 'Sent',
                            color: q['status'] == 'answered' ? T.ok : T.info,
                          ),
                        ],
                      ),
                      Text(q['company_name'] as String, style: T.small),
                      if (q['reply'] != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text('“${q['reply']}”', style: T.body),
                        ),
                    ],
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Future<void> _quote(BuildContext context, WidgetRef ref, String clinic, J s, J p) async {
    final qty = TextEditingController(text: '1');
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Quote: ${p['name']}', style: T.h3),
        content: TextField(
          controller: qty,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Quantity'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Send request')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(businessRepoProvider).requestQuote(clinic, {
        'company_id': s['id'],
        'product_id': p['id'],
        'quantity': int.tryParse(qty.text) ?? 0,
      });
      if (context.mounted) toast(context, 'Request sent to ${s['name']}.');
    } catch (e) {
      if (context.mounted) toast(context, ApiError.from(e).message);
    }
  }
}
