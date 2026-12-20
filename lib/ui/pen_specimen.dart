import 'package:flutter/material.dart';

import '../data/model.dart';

/// The appearance and digital ink of an unbranded writing instrument.
class PenSpecimen {
  const PenSpecimen({
    required this.label,
    required this.barrel,
    this.opacity = 1,
    this.spread = 0,
    this.downstroke = 0,
  });

  final String label;
  final Color barrel;
  final double opacity, spread, downstroke;

  static PenSpecimen of(WritingPenPreset preset) => switch (preset) {
    WritingPenPreset.hexagonal => const PenSpecimen(
      label: '육각 볼펜',
      barrel: Color(0xffe8dfce),
    ),
    WritingPenPreset.smooth => const PenSpecimen(
      label: '매끄러운 볼펜',
      barrel: Color(0xff526963),
      opacity: .92,
      spread: .17,
    ),
    WritingPenPreset.gel => const PenSpecimen(
      label: '젤펜',
      barrel: Color(0xff75678d),
      spread: .32,
    ),
    WritingPenPreset.fountain => const PenSpecimen(
      label: '만년필',
      barrel: Color(0xff4d3328),
      opacity: .95,
      spread: .39,
      downstroke: .82,
    ),
    WritingPenPreset.pencil => const PenSpecimen(
      label: '연필',
      barrel: Color(0xffbd976b),
      opacity: .56,
      spread: .09,
    ),
    WritingPenPreset.light => const PenSpecimen(
      label: '옅은 볼펜',
      barrel: Color(0xffc69c80),
      opacity: .74,
    ),
  };
}
