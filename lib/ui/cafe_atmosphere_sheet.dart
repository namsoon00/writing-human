import 'package:flutter/material.dart';
import '../cafe/cafe_atmosphere.dart';
import 'paper.dart';
import 'paper_panel.dart';

class CafeAtmosphereSheet extends StatefulWidget {
  const CafeAtmosphereSheet({
    super.key,
    required this.value,
    required this.onSave,
    this.legacyRain = false,
  });
  final CafeAtmosphere value;
  final bool legacyRain;
  final Future<bool> Function(CafeAtmosphere) onSave;
  @override
  State<CafeAtmosphereSheet> createState() => _CafeAtmosphereSheetState();
}

class _CafeAtmosphereSheetState extends State<CafeAtmosphereSheet> {
  late var draft = widget.value;
  bool busy = false;
  String? error;
  Future<void> save(CafeAtmosphere next) async {
    if (busy) return;
    setState(() {
      draft = next;
      busy = true;
      error = null;
    });
    try {
      final ok = await widget.onSave(next);
      if (mounted && !ok) {
        setState(() => error = '공간을 저장하지 못했어요. 다시 저장해 주세요.');
      }
    } catch (_) {
      if (mounted) setState(() => error = '공간을 저장하지 못했어요. 다시 저장해 주세요.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy && error == null,
    child: PaperPanel(
      child: Column(
        children: [
          PaperPanelHeader(
            '빛과 날씨',
            backLabel: '카페',
            canClose: !busy && error == null,
          ),
          if (error != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(error!, style: const TextStyle(color: burgundy)),
                  TextButton(
                    key: const ValueKey('cafe-atmosphere-retry'),
                    onPressed: busy ? null : () => save(draft),
                    child: const Text('다시 저장'),
                  ),
                ],
              ),
            ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 14, 24, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('창밖의 풍경', style: TextStyle(fontSize: 19)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final weather in CafeWeather.values)
                        ChoiceChip(
                          key: ValueKey('cafe-weather-${weather.name}'),
                          label: Text(
                            const ['맑음', '비', '낙엽', '눈'][weather.index],
                          ),
                          selected:
                              (draft.weather ??
                                  (widget.legacyRain
                                      ? CafeWeather.rain
                                      : CafeWeather.clear)) ==
                              weather,
                          onSelected: busy
                              ? null
                              : (_) => save(draft.copy(weather: weather)),
                        ),
                    ],
                  ),
                  SwitchListTile.adaptive(
                    activeTrackColor: brandInk,
                    contentPadding: EdgeInsets.zero,
                    key: const ValueKey('cafe-weather-motion'),
                    title: const Text('천천히 움직이는 날씨'),
                    subtitle: const Text('끄면 눈과 낙엽이 머문 풍경으로 보여요.'),
                    value: draft.weatherMotion,
                    onChanged: busy
                        ? null
                        : (v) => save(draft.copy(weatherMotion: v)),
                  ),
                  SwitchListTile.adaptive(
                    activeTrackColor: brandInk,
                    contentPadding: EdgeInsets.zero,
                    key: const ValueKey('cafe-light-flow'),
                    title: const Text('흔들리는 잎 그림자'),
                    value: draft.flow,
                    onChanged: busy ? null : (v) => save(draft.copy(flow: v)),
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
