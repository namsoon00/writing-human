import 'dart:async';
import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';

import '../audio/user_audio.dart';
import '../audio/user_audio_context.dart';
import '../cafe/cafe_space.dart';
import 'paper.dart';
import 'paper_panel.dart';

const _deskControlsInk = ink;

const _focusPlaylist = [
  (title: '짐노페디 1번', asset: 'cafe-focus-satie.m4a', volume: .13),
  (title: '짐노페디 3번', asset: 'cafe-focus-satie-3.m4a', volume: .142),
  (title: '종이의 여백', asset: 'cafe-score-paper.m4a', volume: .30),
  (title: '저녁의 쪽지', asset: 'cafe-score-dusk.m4a', volume: .33),
];

class CafeFocusHeader extends StatefulWidget {
  const CafeFocusHeader({
    super.key,
    required this.room,
    required this.title,
    required this.onBack,
    required this.onCafe,
    required this.typing,
    required this.onReview,
    this.onChooseNotebook,
    this.createPlayer = AudioPlayer.new,
    this.inCafe = false,
    this.editing = false,
  });

  final CafeSpaceStore room;
  final AudioPlayer Function() createPlayer;
  final String title;
  final bool typing, inCafe, editing;
  final VoidCallback? onBack, onCafe, onReview, onChooseNotebook;

  @override
  State<CafeFocusHeader> createState() => _CafeFocusHeaderState();
}

class _CafeFocusHeaderState extends State<CafeFocusHeader>
    with WidgetsBindingObserver {
  final _session = UserAudioSession(mode: UserAudioMode.ambient);
  AudioPlayer? _player;
  StreamSubscription<void>? _completion;
  var _trackIndex = 0, _playbackGeneration = 0;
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

  bool get _canPlay => mounted && _active && _enabled;

  void _cancelCompletion() {
    _playbackGeneration++;
    // Cancellation removes our subscription immediately. The player owns
    // the source stream and keeps it open for the next track.
    unawaited(_completion?.cancel());
    _completion = null;
  }

  Future<void> _applyMusic({
    int? completedGeneration,
  }) => _operation = _operation.then((_) async {
    if (completedGeneration != null &&
        (completedGeneration != _playbackGeneration || !_canPlay)) {
      return;
    }
    try {
      if (!_canPlay) {
        _cancelCompletion();
        await _player?.stop();
        _session.release();
        if (mounted && _playing) setState(() => _playing = false);
        return;
      }
      if (completedGeneration != null) {
        _trackIndex = (_trackIndex + 1) % _focusPlaylist.length;
      } else if (_playing) {
        return;
      }
      _cancelCompletion();
      if (!_canPlay) return;

      final track = _focusPlaylist[_trackIndex];
      _session.activate();
      final player = _player ??= widget.createPlayer();
      await player.setReleaseMode(ReleaseMode.stop);
      if (!_canPlay) {
        _session.release();
        return;
      }
      final generation = _playbackGeneration;
      _completion = player.onPlayerComplete.listen(
        (_) => unawaited(_applyMusic(completedGeneration: generation)),
        // The player reports these errors and a failed play is handled below.
        onError: (Object _) {},
      );
      await player.play(
        AssetSource('audio/${track.asset}'),
        volume: track.volume,
        ctx: AudioContext(
          android: const AudioContextAndroid(
            audioFocus: AndroidAudioFocus.none,
            usageType: AndroidUsageType.media,
          ),
          iOS: userAudioIOS(),
        ),
      );
      if (!_canPlay) {
        _cancelCompletion();
        await player.stop();
        _session.release();
        return;
      }
      setState(() => _playing = true);
    } catch (_) {
      _cancelCompletion();
      _session.release();
      if (mounted) {
        setState(() {
          _playing = false;
          if (_canPlay) _error = '음악 아이콘을 눌러 다시 재생해 주세요.';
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
    unawaited(
      _operation.then((_) async {
        _cancelCompletion();
        await _player?.dispose();
      }),
    );
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const target = PaperLayout.minTarget;
    const notebookWidth = 89.0;
    const titleStyle = TextStyle(color: _deskControlsInk, fontSize: 17);
    final back = IconButton(
      key: ValueKey(widget.inCafe ? 'cafe-return-to-room' : 'open-bookshelf'),
      tooltip: widget.inCafe ? '책상으로 돌아가기' : '책장',
      onPressed: widget.onBack,
      icon: const Icon(Icons.arrow_back),
      color: _deskControlsInk,
    );
    final leadingActions = [
      if (!widget.inCafe)
        IconButton(
          key: const ValueKey('cafe-return-to-room'),
          tooltip: '카페로 돌아가기',
          onPressed: widget.onCafe,
          icon: const Icon(Icons.local_cafe_outlined),
          color: _deskControlsInk,
        ),
      if (!widget.inCafe && widget.onReview != null)
        IconButton(
          key: const ValueKey('cafe-focus-review'),
          tooltip: '첫 문장 다시 보기',
          onPressed: widget.onReview,
          color: _deskControlsInk,
          icon: const Icon(Icons.play_circle_outline),
        ),
    ];
    final notebook = widget.inCafe
        ? TextButton(
            key: const ValueKey('cafe-focus-choose-notebook'),
            onPressed: widget.onChooseNotebook,
            style: TextButton.styleFrom(
              foregroundColor: _deskControlsInk,
              minimumSize: const Size(target, target),
              padding: const EdgeInsets.symmetric(horizontal: 4),
            ),
            child: const Text(
              '쓰는 책 고르기',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13),
            ),
          )
        : null;
    final music = IconButton(
      key: const ValueKey('cafe-focus-music'),
      tooltip: _playing
          ? '음악 끄기 · ${_focusPlaylist[_trackIndex].title}'
          : '음악 켜기',
      onPressed: _changing ? null : _toggle,
      icon: Icon(_playing ? Icons.music_note : Icons.music_off_outlined),
      color: _deskControlsInk,
    );
    final title = Semantics(
      header: true,
      child: InkMarkedLabel(
        color: _deskControlsInk,
        emphasized: widget.editing,
        child: Text(
          widget.title,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: titleStyle,
        ),
      ),
    );
    final actionExtent = math.max(
      target * (1 + leadingActions.length),
      target + (notebook == null ? 0 : notebookWidth),
    );
    final inheritedStyle = DefaultTextStyle.of(context).style.merge(titleStyle);
    final titleWidth = TextPainter.computeWidth(
      text: TextSpan(
        text: widget.title,
        style: MediaQuery.boldTextOf(context)
            ? inheritedStyle.copyWith(fontWeight: FontWeight.bold)
            : inheritedStyle,
      ),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      locale: Localizations.maybeLocaleOf(context),
      maxLines: 1,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        // InkMarkedLabel reserves 12 logical pixels on each side.
        final stackActions =
            actionExtent > target &&
            constraints.maxWidth < 2 * actionExtent + titleWidth + 24;
        return Column(
          key: const ValueKey('cafe-focus-header'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PaperHeaderRow(
              actionExtent: stackActions || widget.typing
                  ? target
                  : actionExtent,
              children: [
                back,
                if (!stackActions && !widget.typing) ...leadingActions,
                Expanded(child: title),
                if (!stackActions && !widget.typing && notebook != null)
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: notebookWidth),
                    child: notebook,
                  ),
                music,
              ],
            ),
            if (stackActions)
              Visibility(
                // Keep the photographed desk in place as the keyboard opens.
                visible: !widget.typing,
                maintainState: true,
                maintainAnimation: true,
                maintainSize: true,
                child: Wrap(
                  alignment: leadingActions.isEmpty
                      ? WrapAlignment.end
                      : WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (leadingActions.isNotEmpty)
                      Wrap(children: leadingActions),
                    ?notebook,
                  ],
                ),
              ),
            if (_error != null)
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: _deskControlsInk, fontSize: 12),
              ),
          ],
        );
      },
    );
  }
}

class CafeFocusFooter extends StatelessWidget {
  const CafeFocusFooter({
    super.key,
    required this.status,
    required this.typing,
    required this.pageLabel,
    this.onFindOriginal,
    this.onTools,
    this.onPages,
    this.onPrevious,
    this.onNext,
    this.showPageTurns = false,
    this.nextAddsPage = false,
    this.onDismissKeyboard,
  });

  final String status, pageLabel;
  final bool typing, showPageTurns, nextAddsPage;
  final VoidCallback? onFindOriginal, onTools, onPages, onDismissKeyboard;
  final VoidCallback? onPrevious, onNext;

  @override
  Widget build(BuildContext context) {
    final saved = Text(
      status,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(color: _deskControlsInk, fontSize: 12),
    );
    final label = typing
        ? saved
        : Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                pageLabel,
                style: const TextStyle(color: muted, fontSize: 12),
              ),
              saved,
            ],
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
                      key: const ValueKey('cafe-desk-find-original'),
                      onPressed: onFindOriginal,
                      style: TextButton.styleFrom(
                        foregroundColor: _deskControlsInk,
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        minimumSize: const Size(48, 48),
                      ),
                      child: const Text(
                        '원문 찾기',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
          ),
          if (!typing && showPageTurns)
            IconButton(
              tooltip: '이전 쪽',
              onPressed: onPrevious,
              icon: const Icon(Icons.chevron_left, size: 21),
              color: _deskControlsInk,
            ),
          ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: kMinInteractiveDimension,
            ),
            child: Center(
              child: typing || onPages == null
                  ? label
                  : TextButton(
                      onPressed: onPages,
                      style: TextButton.styleFrom(
                        minimumSize: const Size.square(
                          kMinInteractiveDimension,
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                      ),
                      child: Tooltip(message: '쪽 목록', child: label),
                    ),
            ),
          ),
          if (!typing && showPageTurns)
            IconButton(
              tooltip: nextAddsPage ? '한 쪽 더' : '다음 쪽',
              onPressed: onNext,
              icon: const Icon(Icons.chevron_right, size: 21),
              color: _deskControlsInk,
            ),
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: Semantics(
                // Give each action its own gesture and accessibility node.
                // Web input can blur before the semantic click is dispatched.
                key: ValueKey(typing ? 'cafe-keyboard-dismiss' : 'cafe-tools'),
                identifier: typing ? 'cafe-keyboard-dismiss' : 'cafe-tools',
                container: true,
                button: true,
                enabled: (typing ? onDismissKeyboard : onTools) != null,
                label: typing ? '키보드 내리기' : '쓰기 도구',
                onTap: typing ? onDismissKeyboard : onTools,
                excludeSemantics: true,
                child: IconButton(
                  tooltip: typing ? '키보드 내리기' : '쓰기 도구',
                  onPressed: typing ? onDismissKeyboard : onTools,
                  color: _deskControlsInk,
                  icon: Icon(
                    typing ? Icons.keyboard_hide_outlined : Icons.tune,
                    size: 20,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
