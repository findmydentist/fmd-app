import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens.dart';
import '../../core/api/api_error.dart';
import '../../core/format.dart';
import '../../core/models/json.dart';
import '../../core/widgets/scaffolds.dart';
import '../../core/widgets/ui.dart';
import '../explore/data/explore_repository.dart';
import '../explore/ui/explore_widgets.dart';

/// Chats list, as on the website.
class ChatsScreen extends ConsumerStatefulWidget {
  const ChatsScreen({super.key});
  @override
  ConsumerState<ChatsScreen> createState() => _ChatsScreenState();
}

class _ChatsScreenState extends ConsumerState<ChatsScreen> {
  String _q = '';
  @override
  Widget build(BuildContext context) {
    final r = ref.watch(chatsProvider);
    return PushedPage(
      title: 'Chats',
      children: [
        TextField(
          onChanged: (v) => setState(() => _q = v.trim().toLowerCase()),
          decoration: const InputDecoration(hintText: 'Search chats'),
        ),
        const Gap(10),
        ...r.when(
          skipLoadingOnReload: true,
          loading: () => [const SkeletonList(count: 3, height: 70)],
          error: (e, _) => [ErrorView(e, onRetry: () => ref.invalidate(chatsProvider))],
          data: (all) {
            final shown = all.where((c) => (c['with_name'] as String).toLowerCase().contains(_q)).toList();
            return [
              if (shown.isEmpty)
                const StateView(icon: 'chat', title: 'No chats yet', body: 'Message a clinic from one of its posts.'),
              for (final c in shown)
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(vertical: 4),
                  leading: Monogram(c['with_name'] as String, size: 50),
                  title: Text(c['with_name'] as String, style: T.h3),
                  subtitle: Text(
                    (c['last'] as J?)?['text'] as String? ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: T.bodyMuted,
                  ),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (c['last'] != null)
                        Text(fmtAgo(DateTime.parse((c['last'] as J)['at'] as String)), style: T.small),
                      if ((c['unread'] as int? ?? 0) > 0)
                        Container(
                          margin: const EdgeInsets.only(top: 4),
                          width: 20,
                          height: 20,
                          decoration: const BoxDecoration(color: T.accent, shape: BoxShape.circle),
                          alignment: Alignment.center,
                          child: Text('${c['unread']}', style: const TextStyle(color: Colors.white, fontSize: 11)),
                        ),
                    ],
                  ),
                  onTap: () async {
                    await context.push('/chat/${c['id']}');
                    ref.invalidate(chatsProvider);
                  },
                ),
            ];
          },
        ),
      ],
    );
  }
}

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen(this.id, {super.key});
  final String id;
  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _input = TextEditingController();

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    try {
      await ref.read(exploreRepoProvider).send(widget.id, text);
      _input.clear();
    } catch (e) {
      if (mounted) toast(context, ApiError.from(e).message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = ref.watch(chatProvider(widget.id));
    return PushedPage(
      title: r.value?['with_name'] as String? ?? 'Chat',
      bottom: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _input,
              maxLength: 1000,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _send(),
              decoration: const InputDecoration(counterText: '', hintText: 'Write a message...'),
            ),
          ),
          const SizedBox(width: 8),
          RoundIconButton('send', label: 'Send', onTap: _send),
        ],
      ),
      children: [
        Notice(
          'Not medical advice. Book a consultation for anything clinical.',
          child: LinkText('Find a dentist', onTap: () => context.go('/find')),
        ),
        ...r.when(
          skipLoadingOnReload: true,
          loading: () => [const SkeletonList(count: 3, height: 50)],
          error: (e, _) => [ErrorView(e, onRetry: () => ref.invalidate(chatProvider(widget.id)))],
          data: (c) => [
            for (final m in objs(c['messages']))
              Align(
                alignment: m['mine'] == true ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .76),
                  decoration: BoxDecoration(
                    color: m['mine'] == true ? T.accent : T.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: T.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(m['text'] as String, style: T.body.copyWith(color: m['mine'] == true ? Colors.white : T.fg)),
                      Text(
                        fmtAgo(DateTime.parse(m['at'] as String)),
                        style: TextStyle(fontSize: 10.5, color: m['mine'] == true ? Colors.white70 : T.muted),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
