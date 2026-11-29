import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens.dart';
import '../../core/api/api_error.dart';
import '../../core/format.dart';
import '../../core/models/json.dart';
import '../../core/widgets/scaffolds.dart';
import '../../core/widgets/ui.dart';
import 'business_repository.dart';

/// A dental company's page: about, products clinics see, and quote requests to answer.
class CompanyScreen extends ConsumerWidget {
  const CompanyScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = ref.watch(companyProvider);
    return PushedPage(
      title: 'Company page',
      children: r.when(
        skipLoadingOnReload: true,
        loading: () => [const SkeletonList(count: 3, height: 120)],
        error: (e, _) => [ErrorView(e, onRetry: () => ref.invalidate(companyProvider))],
        data: (d) {
          final c = d['company'] as J;
          return [
            CardBox(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Avatar(name: c['name'] as String, size: 56),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(c['name'] as String, style: T.cardTitle),
                            Text('${c['city']} · Dental company', style: T.small),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const Gap(10),
                  Text(c['about'] as String, style: T.body),
                  LinkText('Edit about', onTap: () => _edit(context, ref, c['about'] as String)),
                ],
              ),
            ),
            const Gap(12),
            Row(
              children: [
                Expanded(
                  child: Btn.secondary('Post a job', icon: 'brief', onPressed: () => context.push('/jobs')),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Btn.secondary('Add product', icon: 'plus', onPressed: () => _add(context, ref)),
                ),
              ],
            ),
            const Gap(16),
            SectionTitle('Products', sub: '${objs(d['products']).length} listed. Clinics see these under Suppliers.'),
            for (final p in objs(d['products']))
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(p['name'] as String, style: T.body),
                subtitle: Text(p['price'] as String, style: T.small),
              ),
            const Gap(12),
            const SectionTitle('Quote requests'),
            if (objs(d['quotes']).isEmpty) Text('None yet.', style: T.bodyMuted),
            for (final q in objs(d['quotes']))
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: CardBox(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${q['clinic_name']} · ${q['product']} × ${q['quantity']}', style: T.h3),
                      Text(fmtAgo(DateTime.parse(q['at'] as String)), style: T.small),
                      if (q['reply'] != null)
                        Text('You replied: “${q['reply']}”', style: T.bodyMuted)
                      else
                        Btn.small(
                          'Reply',
                          kind: BtnKind.primary,
                          onPressed: () => _reply(context, ref, q['id'] as String),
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

  Future<String?> _ask(BuildContext context, String title, {String initial = '', String hint = ''}) async {
    final c = TextEditingController(text: initial);
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text(title, style: T.h3),
        content: TextField(
          controller: c,
          maxLines: 4,
          minLines: 1,
          decoration: InputDecoration(hintText: hint),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(d, true), child: const Text('Save')),
        ],
      ),
    );
    return ok == true ? c.text.trim() : null;
  }

  Future<void> _run(BuildContext context, Future<void> Function() f) async {
    try {
      await f();
    } catch (e) {
      if (context.mounted) toast(context, ApiError.from(e).message);
    }
  }

  Future<void> _edit(BuildContext context, WidgetRef ref, String about) async {
    final text = await _ask(context, 'About the company', initial: about);
    if (text != null && context.mounted) await _run(context, () => ref.read(businessRepoProvider).saveAbout(text));
  }

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final name = await _ask(context, 'Product name', hint: 'e.g. Nitrile gloves, small');
    if (name == null || name.isEmpty || !context.mounted) return;
    final price = await _ask(context, 'Price', hint: 'e.g. ₹420 a box, or leave empty for quotes');
    if (context.mounted) await _run(context, () => ref.read(businessRepoProvider).addProduct(name, price ?? ''));
  }

  Future<void> _reply(BuildContext context, WidgetRef ref, String quote) async {
    final text = await _ask(context, 'Reply to the clinic', hint: 'Price, delivery time, terms');
    if (text != null && text.isNotEmpty && context.mounted) {
      await _run(context, () => ref.read(businessRepoProvider).replyQuote(quote, text));
    }
  }
}
