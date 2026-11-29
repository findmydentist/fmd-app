import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import '../../../app/theme/tokens.dart';
import '../../../core/models/json.dart';
import '../../../core/widgets/ui.dart';
import '../data/explore_repository.dart';
import 'explore_widgets.dart';

/// Clips: one short video per page, swipe up for the next. Muted until asked.
class ClipsView extends ConsumerStatefulWidget {
  const ClipsView({super.key});
  @override
  ConsumerState<ClipsView> createState() => _ClipsViewState();
}

class _ClipsViewState extends ConsumerState<ClipsView> {
  int _current = 0;
  bool _sound = false;

  @override
  Widget build(BuildContext context) => ref
      .watch(clipsProvider)
      .when(
        skipLoadingOnReload: true,
        loading: () => const Padding(
          padding: EdgeInsets.all(T.pad),
          child: Skeleton(height: 500, radius: T.radius),
        ),
        error: (e, _) => ErrorView(e, onRetry: () => ref.invalidate(clipsProvider)),
        data: (clips) => PageView.builder(
          scrollDirection: Axis.vertical,
          onPageChanged: (i) => setState(() => _current = i),
          itemCount: clips.length,
          itemBuilder: (_, i) => Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            child: _Clip(
              clips[i],
              key: ValueKey(clips[i]['id']),
              // Only the page in view, on the Explore tab, plays.
              play: i == _current && TickerMode.valuesOf(context).enabled,
              sound: _sound,
              onSound: () => setState(() => _sound = !_sound),
            ),
          ),
        ),
      );
}

class _Clip extends ConsumerStatefulWidget {
  const _Clip(this.clip, {super.key, required this.play, required this.sound, required this.onSound});
  final J clip;
  final bool play, sound;
  final VoidCallback onSound;
  @override
  ConsumerState<_Clip> createState() => _ClipState();
}

class _ClipState extends ConsumerState<_Clip> {
  VideoPlayerController? _video;
  late bool _liked = widget.clip['liked'] == true;
  late int _likes = widget.clip['likes'] as int;
  bool _paused = false;

  @override
  void initState() {
    super.initState();
    final v = VideoPlayerController.asset(widget.clip['video'] as String);
    v.initialize().then((_) {
      if (!mounted) return v.dispose();
      v.setLooping(true);
      setState(() => _video = v);
      _sync();
    }, onError: (_) => v.dispose()); // the poster stays if the phone can't play it
  }

  void _sync() {
    final v = _video;
    if (v == null) return;
    v.setVolume(widget.sound ? 1 : 0);
    // Reduced motion: don't start by itself.
    final still = MediaQuery.disableAnimationsOf(context);
    widget.play && !_paused && !still ? v.play() : v.pause();
  }

  @override
  void didUpdateWidget(_Clip old) {
    super.didUpdateWidget(old);
    _sync();
  }

  @override
  void dispose() {
    _video?.dispose();
    super.dispose();
  }

  Widget _action(String icon, String label, VoidCallback onTap, {Color color = Colors.white}) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Column(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: const BoxDecoration(color: Color(0x73000000), shape: BoxShape.circle),
              alignment: Alignment.center,
              child: FmdIcon(icon, size: 22, color: color),
            ),
            const Gap(3),
            Text(label, style: const TextStyle(color: Colors.white, fontSize: 11)),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final c = widget.clip;
    final v = _video;
    return ClipRRect(
      borderRadius: BorderRadius.circular(T.radius),
      child: ColoredBox(
        color: Colors.black,
        child: Stack(
          fit: StackFit.expand,
          children: [
            GestureDetector(
              onTap: () {
                setState(() => _paused = !_paused);
                _sync();
              },
              child: v == null
                  ? Image(image: exploreImage(c['poster'] as String), fit: BoxFit.contain)
                  : Center(
                      child: AspectRatio(aspectRatio: v.value.aspectRatio, child: VideoPlayer(v)),
                    ),
            ),
            if (_paused)
              const IgnorePointer(
                child: Center(child: FmdIcon('play', size: 54, color: Colors.white)),
              ),
            Positioned(
              top: 12,
              right: 12,
              child: TextButton(
                onPressed: widget.onSound,
                style: TextButton.styleFrom(backgroundColor: const Color(0x73000000), foregroundColor: Colors.white),
                child: Text(widget.sound ? 'Sound on' : 'Sound off'),
              ),
            ),
            Positioned(
              right: 10,
              bottom: 90,
              child: Column(
                children: [
                  _action('heart', '$_likes', () async {
                    if (!requireSignIn(context, ref)) return;
                    setState(() {
                      _liked = !_liked;
                      _likes += _liked ? 1 : -1;
                    });
                    await ref.read(exploreRepoProvider).likeClip(c['id'] as String);
                  }, color: _liked ? T.error : Colors.white),
                  _action('forward', 'Pass on', () {
                    Clipboard.setData(ClipboardData(text: '${c['title']} · FMD'));
                    toast(context, 'Copied. Paste it anywhere to pass it on.');
                  }),
                  _action('spark', 'Ask', () {
                    ref.read(aiDraftProvider.notifier).set(c['title'] as String);
                    context.go('/assistant');
                  }),
                ],
              ),
            ),
            Positioned(
              left: 14,
              right: 80,
              bottom: 14,
              child: IgnorePointer(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Monogram('FMD', size: 32),
                        const SizedBox(width: 8),
                        Text(c['creator'] as String, style: T.h3.copyWith(color: Colors.white)),
                      ],
                    ),
                    const Gap(6),
                    Text.rich(
                      TextSpan(
                        style: T.body.copyWith(color: Colors.white),
                        children: [
                          TextSpan(
                            text: '${c['title']}. ',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          TextSpan(text: c['caption'] as String),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
