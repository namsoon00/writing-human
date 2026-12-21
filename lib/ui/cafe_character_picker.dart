import 'package:flutter/material.dart';

import '../cafe/cafe_avatar.dart';
import '../cafe/cafe_camera.dart';
import '../cafe/cafe_models.dart';
import '../cafe/cafe_seated_avatar.dart';
import '../cafe/cafe_renderer.dart';
import '../cafe/cafe_space.dart';
import '../cafe/cafe_world.dart';
import 'paper.dart';
import 'paper_panel.dart';

class CafeCharacterPicker extends StatefulWidget {
  const CafeCharacterPicker({
    super.key,
    required this.current,
    required this.onSave,
    this.models = const CafeModels.empty(),
  });

  final CafeCharacter current;
  final CafeModels models;
  final Future<bool> Function(CafeCharacter) onSave;

  @override
  State<CafeCharacterPicker> createState() => _CafeCharacterPickerState();
}

class _CafeCharacterPickerState extends State<CafeCharacterPicker> {
  late CafeCharacter _selected = widget.current;
  bool _saving = false, _failed = false;
  // The previews show the same 3D meshes as the café, under a steady daylight.
  late final _portraits = {
    for (final character in CafeCharacter.values)
      character: _portrait(character),
  };

  CafeRenderer _portrait(CafeCharacter character) {
    final studio = CafeWorld(
      models: widget.models,
      space: CafeSpace(character: character),
    )..faces.clear();
    final modeled = widget.models.avatars.isNotEmpty;
    return CafeRenderer(
      world: studio,
      avatar: modeled
          ? CafeSeatedAvatar(
              widget.models.avatars[character.index],
              const CafeCamera(position: CafePoint(0, 1.18, 0)),
              const CafeDeskContact(),
              portrait: true,
            ).faces
          : CafeAvatar(
              character: character,
              eye: const CafeCamera(position: CafePoint(0, 1.62, 0)),
              yaw: 0,
            ).faces,
      camera: modeled
          ? const CafeCamera(
              position: CafePoint(-.10, .97, -.74),
              yaw: 3.007,
              pitch: -.06,
              lens: 1.0,
            )
          : const CafeCamera(
              position: CafePoint(-.30, 1.03, -1.24),
              yaw: 2.904,
              pitch: -.24,
            ),
      localTime: DateTime(2026, 12, 2, 14),
      allowPortal: false,
    );
  }

  Future<void> _save() async {
    setState(() {
      _failed = false;
      _saving = true;
    });
    final saved = await widget.onSave(_selected);
    if (!mounted) return;
    if (saved) {
      Navigator.of(context).pop();
    } else {
      setState(() {
        _saving = false;
        _failed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving,
    child: PaperPanel(
      child: Column(
        children: [
          PaperPanelHeader(
            '캐릭터 고르기',
            backLabel: '카페',
            allowWritingReturn: false,
            canClose: !_saving,
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: _card(CafeCharacter.man, '남성 캐릭터')),
                    const SizedBox(width: 12),
                    Expanded(child: _card(CafeCharacter.woman, '여성 캐릭터')),
                  ],
                ),
              ],
            ),
          ),
          if (_failed)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Semantics(
                liveRegion: true,
                child: const Text(
                  '캐릭터를 저장하지 못했어요. 다시 저장해 주세요.',
                  style: TextStyle(color: burgundy),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: PaperActionFooter(
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  key: const ValueKey('cafe-character-save'),
                  onPressed: _saving || _selected == widget.current
                      ? null
                      : _save,
                  child: Text(
                    _saving
                        ? '저장 중'
                        : _failed
                        ? '다시 저장'
                        : '캐릭터 바꾸기',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _card(CafeCharacter character, String label) {
    final selected = character == _selected;
    final radius = BorderRadius.circular(12);
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: paper,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: ValueKey('cafe-character-${character.name}'),
          onTap: _saving
              ? null
              : () => setState(() {
                  _selected = character;
                  _failed = false;
                }),
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(
                color: selected ? brandInk : line,
                width: selected ? 2 : 1,
              ),
            ),
            child: Column(
              children: [
                AspectRatio(
                  aspectRatio: .87,
                  child: RepaintBoundary(
                    child: CustomPaint(painter: _portraits[character]),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: InkMarkedLabel(
                    visible: selected,
                    emphasized: selected,
                    child: Text(label, textAlign: TextAlign.center),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
