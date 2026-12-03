import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens.dart';
import '../../core/api/api_error.dart';
import '../../core/models/json.dart';
import '../../core/state.dart';
import '../../core/widgets/scaffolds.dart';
import '../../core/widgets/ui.dart';
import '../explore/data/explore_repository.dart';
import '../find/data/find_repository.dart';

const _ideas = ['My tooth hurts with cold water', 'My gums bleed when I brush', 'How do I prepare for my first visit?'];

/// FMD AI, as on the website: scripted replies behind the safety rules (assistant_script.dart, on the server side).
class AssistantScreen extends ConsumerStatefulWidget {
  const AssistantScreen({super.key});
  @override
  ConsumerState<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends ConsumerState<AssistantScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  List<J> _messages = [];
  String? _conversation, _error;
  bool _busy = false;

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _reset() => setState(() {
    _messages = [];
    _conversation = null;
    _error = null;
  });

  Future<void> _send([String? text]) async {
    final q = (text ?? _input.text).trim();
    if (q.isEmpty || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
      _messages = [
        ..._messages,
        {'role': 'user', 'text': q},
      ];
    });
    _input.clear();
    try {
      final c = await ref.read(exploreRepoProvider).ask(q, _conversation);
      if (!mounted) return;
      setState(() {
        _conversation = c['id'] as String;
        _messages = objs(c['messages']);
      });
    } catch (e) {
      if (mounted) setState(() => _error = ApiError.from(e).message);
    } finally {
      if (mounted) setState(() => _busy = false);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) _scroll.jumpTo(_scroll.position.maxScrollExtent);
      });
    }
  }

  void _go(String href) {
    final u = Uri.parse(href);
    if (u.path == '/find') {
      ref.read(findPresetProvider.notifier).set((
        specialty: u.queryParameters['specialty'],
        treatment: u.queryParameters['treatment'],
      ));
    }
    context.go(u.path);
  }

  @override
  Widget build(BuildContext context) {
    // A different person never sees this conversation.
    ref.listen(sessionProvider.select((s) => s.value?.id), (_, _) => _reset());
    final draft = ref.watch(aiDraftProvider);
    if (draft != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(aiDraftProvider.notifier).set(null);
        _input.text = draft;
      });
    }
    final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(T.pad, 10, 12, 6),
              child: Row(
                children: [
                  Text('FMD AI', style: T.cardTitle),
                  const SizedBox(width: 8),
                  Text('English', style: T.bodyMuted),
                  const SizedBox(width: 8),
                  const Pill('Demo', color: T.muted),
                  const Spacer(),
                  RoundIconButton('edit', label: 'New conversation', onTap: _reset),
                ],
              ),
            ),
            Expanded(
              child: _messages.isEmpty
                  ? Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(T.pad),
                        child: Column(
                          children: [
                            Image.asset('assets/img/mascot-guide-1024.webp', height: 130, excludeFromSemantics: true),
                            const Gap(16),
                            Text(
                              'Ask about your teeth, in your own words',
                              textAlign: TextAlign.center,
                              style: T.title.copyWith(fontSize: 22),
                            ),
                            const Gap(18),
                            for (final idea in _ideas)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Btn.small(idea, onPressed: () => _send(idea)),
                              ),
                            const Gap(8),
                            Text(
                              'General information, not a diagnosis. In an emergency, call 112.',
                              style: T.small,
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView(
                      controller: _scroll,
                      padding: const EdgeInsets.fromLTRB(T.pad, 8, T.pad, 8),
                      children: [
                        for (final m in _messages) _Bubble(m, onAction: _go),
                        if (_busy) const Padding(padding: EdgeInsets.all(8), child: Skeleton(height: 18, width: 120)),
                        ErrorBox(_error),
                      ],
                    ),
            ),
            Container(
              margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
              decoration: BoxDecoration(
                color: T.surface,
                borderRadius: BorderRadius.circular(26),
                border: Border.all(color: T.border),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _input,
                      minLines: 1,
                      maxLines: 4,
                      maxLength: 1000,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: const InputDecoration(
                        counterText: '',
                        filled: false,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        hintText: "Describe what you're noticing…",
                      ),
                    ),
                  ),
                  RoundIconButton('send', label: 'Send', onTap: _busy ? null : _send),
                ],
              ),
            ),
            if (!keyboard) const Gap(dockClearance - 12),
          ],
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble(this.m, {required this.onAction});
  final J m;
  final ValueChanged<String> onAction;
  @override
  Widget build(BuildContext context) {
    final mine = m['role'] == 'user';
    final urgent = m['urgent'] == true;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .84),
        decoration: BoxDecoration(
          color: mine ? T.accent : (urgent ? T.tint(T.error) : T.surface),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: urgent ? T.error : T.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (urgent)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const FmdIcon('alert', size: 16, color: T.error),
                    const SizedBox(width: 6),
                    Text('See a dentist today', style: T.h3.copyWith(color: T.error)),
                  ],
                ),
              ),
            Text(m['text'] as String, style: T.body.copyWith(color: mine ? Colors.white : T.fg)),
            if (objs(m['actions']).isNotEmpty) ...[
              const Gap(10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final a in objs(m['actions']))
                    Btn.small(a['label'] as String, onPressed: () => onAction(a['href'] as String)),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
