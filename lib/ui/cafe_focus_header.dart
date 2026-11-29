import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';

import '../audio/user_audio.dart';
import '../audio/user_audio_context.dart';
import '../cafe/cafe_space.dart';
import 'paper.dart';

class CafeFocusHeader extends StatefulWidget {
  const CafeFocusHeader({
    super.key,
    required this.room,
    required this.title,
    required this.showWindow,
    required this.onBack,
    required this.typing,
    required this.onReview,
  });

  final CafeSpaceStore room;
  final String title;
  final bool showWindow, typing;
  final VoidCallback? onBack, onReview;

  @override
  State<CafeFocusHeader> createState() => _CafeFocusHeaderState();
}

class _CafeFocusHeaderState extends State<CafeFocusHeader>
    with WidgetsBindingObserver {
  final _session = UserAudioSession();
  AudioPlayer? _player;
  Future<void> _operation = Future.value();
  bool _active = false, _playing = false, _enabled = false, _changing = true;
  bool _routeVisible = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_readPreference());
  }

  Future<void> _readPreference() async {
    try {
      final space = await widget.room.load();
      if (!mounted) return;
      setState(() {
        _enabled = space.focusMusicEnabled;
        _changing = false;
      });
      unawaited(_applyMusic());
    } catch (_) {
      if (mounted) {
        setState(() {
          _changing = false;
          _error = '음악 설정을 읽지 못했어요.';
        });
      }
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _routeVisible = ModalRoute.isCurrentOf(context) != false;
    _updateActivity();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => _updateActivity();

  bool get _foreground {
    final state = WidgetsBinding.instance.lifecycleState;
    return state == null || state == AppLifecycleState.resumed;
  }

  void _updateActivity() {
    final visible = _routeVisible && _foreground;
    if (_active == visible) return;
    _active = visible;
    unawaited(_applyMusic());
  }

  Future<void> _applyMusic() => _operation = _operation.then((_) async {
    try {
      if (!mounted || !_active || !_enabled) {
        await _player?.stop();
        _session.release();
        if (mounted && _playing) setState(() => _playing = false);
        return;
      }
      if (_playing) return;
      _session.activate();
      final player = _player ??= AudioPlayer();
      await player.setReleaseMode(ReleaseMode.loop);
      await player.play(
        AssetSource('audio/cafe-focus-satie.m4a'),
        volume: .16,
        ctx: AudioContext(
          android: const AudioContextAndroid(
            audioFocus: AndroidAudioFocus.none,
            usageType: AndroidUsageType.media,
          ),
          iOS: userAudioIOS(),
        ),
      );
      if (!mounted || !_active || !_enabled) {
        await player.stop();
        _session.release();
        return;
      }
      setState(() => _playing = true);
    } catch (_) {
      _session.release();
      // Web autoplay may require another user gesture after reopening.
      if (mounted && _active && _enabled) {
        setState(() {
          _playing = false;
          _error = '음악 아이콘을 눌러 다시 재생해 주세요.';
        });
      }
    }
  });

  Future<void> _toggle() async {
    if (_changing) return;
    final next = !_playing;
    final previous = _enabled;
    setState(() {
      _changing = true;
      _error = null;
      _enabled = next;
    });
    final playback = _applyMusic();
    try {
      final latest = await widget.room.load();
      if (latest.focusMusicEnabled != next) {
        await widget.room.save(latest.copy(focusMusicEnabled: next));
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _enabled = previous;
          _error = '음악 설정을 저장하지 못했어요.';
        });
        unawaited(_applyMusic());
      }
    } finally {
      await playback;
      if (mounted) setState(() => _changing = false);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _active = false;
    _session.release();
    unawaited(_operation.then((_) => _player?.dispose()));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    key: const ValueKey('cafe-focus-header'),
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          IconButton(
            key: const ValueKey('open-bookshelf'),
            tooltip: '책장',
            onPressed: _changing ? null : widget.onBack,
            icon: const Icon(Icons.arrow_back),
            color: brandInk,
          ),
          if (!widget.typing) const SizedBox(width: 48),
          Expanded(
            child: Text(
              widget.title,
              textAlign: TextAlign.center,
              maxLines: 1,
              style: const TextStyle(color: brandInk, fontSize: 17),
            ),
          ),
          if (!widget.typing)
            IconButton(
              key: const ValueKey('cafe-focus-review'),
              tooltip: '첫 문장 다시 보기',
              onPressed: widget.onReview,
              color: brandInk,
              icon: const Icon(Icons.play_circle_outline),
            ),
          IconButton(
            key: const ValueKey('cafe-focus-music'),
            tooltip: _playing ? '음악 끄기 · 짐노페디 1번' : '음악 켜기 · 짐노페디 1번',
            onPressed: _changing ? null : _toggle,
            icon: Icon(_playing ? Icons.music_note : Icons.music_off_outlined),
            color: brandInk,
          ),
        ],
      ),
      if (widget.showWindow && !widget.typing)
        LayoutBuilder(
          builder: (context, constraints) => SizedBox(
            key: const ValueKey('cafe-focus-window'),
            height: (constraints.maxWidth * .39).clamp(96, 176),
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(9),
              ),
              child: Image.asset(
                'assets/images/cafe-focus-desk.webp',
                fit: BoxFit.cover,
                alignment: const Alignment(0, .11),
                excludeFromSemantics: true,
              ),
            ),
          ),
        ),
      if (_error != null)
        Text(
          _error!,
          textAlign: TextAlign.center,
          style: const TextStyle(color: burgundy, fontSize: 12),
        ),
    ],
  );
}

class CafeFocusFooter extends StatelessWidget {
  const CafeFocusFooter({
    super.key,
    required this.status,
    required this.typing,
    this.onExplore,
    this.onTools,
    this.onPages,
    this.onDismissKeyboard,
  });

  final String status;
  final bool typing;
  final VoidCallback? onExplore, onTools, onPages, onDismissKeyboard;

  @override
  Widget build(BuildContext context) {
    final label = Text(
      status,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(color: muted, fontSize: 12),
    );
    return TextFieldTapRegion(
      child: Row(
        children: [
          Expanded(
            child: typing
                ? const SizedBox()
                : Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      key: const ValueKey('cafe-explore'),
                      onPressed: onExplore,
                      style: TextButton.styleFrom(
                        foregroundColor: brandInk,
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        minimumSize: const Size(48, 48),
                      ),
                      child: const Text(
                        '카페 둘러보기',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
          ),
          Expanded(
            child: Center(
              child: typing || onPages == null
                  ? label
                  : TextButton(
                      onPressed: onPages,
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 48),
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                      ),
                      child: Tooltip(message: '쪽 목록', child: label),
                    ),
            ),
          ),
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: IconButton(
                tooltip: typing ? '키보드 내리기' : '쓰기 도구',
                onPressed: typing ? onDismissKeyboard : onTools,
                color: muted,
                icon: Icon(
                  typing ? Icons.keyboard_hide_outlined : Icons.tune,
                  size: 20,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
