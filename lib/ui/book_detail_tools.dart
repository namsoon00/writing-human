import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../data/library_controller.dart';
import '../data/model.dart';
import 'book_detail_design.dart';
import 'book_details.dart';
import 'paper.dart' show paperGrain;
import 'paper_panel.dart';
import 'paper_palette.dart';
import 'pencil_marks.dart';
import 'reading_details.dart';

class BookDetailTools extends StatelessWidget {
  const BookDetailTools({super.key, required this.controller});
  final LibraryController controller;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (context, _) => Column(
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(
            PaperLayout.pageGutter,
            6,
            PaperLayout.pageGutter,
            8,
          ),
          child: PaperPanelHeader('기본 장식'),
        ),
        Expanded(
          child: ListView(
            key: const PageStorageKey('default-decoration-list'),
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 4, bottom: 12),
                child: Text(
                  '책에서 따로 고르지 않은 장식에 적용돼요.\n책 없이 쓴 글에도 써요.',
                  style: TextStyle(color: muted, fontSize: 14, height: 1.4),
                ),
              ),
              for (final kind in BookDetailKind.values)
                if (kind != BookDetailKind.binding &&
                    kind != BookDetailKind.sourceSlip) ...[
                  if (kind != BookDetailKind.ribbon) const Divider(height: 1),
                  _item(context, kind),
                ],
            ],
          ),
        ),
        if (controller.saveError != null)
          PaperSettingsSaveNotice(onRetry: controller.retrySave),
      ],
    ),
  );

  Widget _item(BuildContext context, BookDetailKind kind) {
    final design = BookDetailDesign.of(kind),
        choice = controller.library.style.bookDetails.choice(kind);
    return ListTile(
      key: ValueKey('detail-${kind.name}'),
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      minTileHeight: 60,
      horizontalTitleGap: 12,
      leading: BookDetailSample(
        kind: kind,
        choice: choice,
        size: const Size(44, 40),
      ),
      title: Text(design.title, style: const TextStyle(fontSize: 17)),
      subtitle: Text(
        choice.enabled
            ? '${design.variants[choice.variant]} · ${design.tones[choice.tone]}'
            : '표시 안 함',
        style: const TextStyle(color: detailMetadataInk, fontSize: 14),
      ),
      trailing: const Icon(
        CupertinoIcons.chevron_right,
        color: brandInk,
        size: 14,
      ),
      onTap: () => Navigator.of(context).push<void>(
        paperPanelRoute<void>(
          (_) => PaperPanel(
            child: _DefaultDecorationEditor(controller: controller, kind: kind),
          ),
          fullscreenDialog: false,
        ),
      ),
    );
  }
}

class _DefaultDecorationEditor extends StatelessWidget {
  const _DefaultDecorationEditor({
    required this.controller,
    required this.kind,
  });

  final LibraryController controller;
  final BookDetailKind kind;

  void _change(BookDetailChoice Function(BookDetailChoice) update) {
    final style = controller.library.style;
    final choice = update(style.bookDetails.choice(kind));
    controller.setStyle(
      style.copy(bookDetails: style.bookDetails.withChoice(kind, choice)),
    );
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (context, _) {
      final style = controller.library.style;
      final choice = style.bookDetails.choice(kind);
      final design = BookDetailDesign.of(kind);
      final ribbon = kind == BookDetailKind.ribbon;
      final target = ribbon ? '책갈피' : design.title;
      return Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              PaperLayout.pageGutter,
              6,
              PaperLayout.pageGutter,
              8,
            ),
            child: PaperPanelHeader(design.title, showBackButton: true),
          ),
          Expanded(
            child: ListView(
              key: ValueKey('default-decoration-editor-${kind.name}'),
              padding: const EdgeInsets.fromLTRB(24, 4, 24, 16),
              children: [
                if (!ribbon) ...[
                  Text(
                    design.description,
                    style: const TextStyle(
                      color: detailMetadataInk,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: const Color(0xffefe4d4),
                    border: Border.all(color: line),
                    borderRadius: BorderRadius.circular(3),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Semantics(
                      image: true,
                      label: choice.enabled
                          ? '${design.title} 미리보기, ${design.variants[choice.variant]}, ${design.tones[choice.tone]}'
                          : '${design.title} 미리보기, 표시 안 함',
                      child: ExcludeSemantics(
                        child: ExcludeFocus(
                          child: IgnorePointer(
                            child: BookDetailPreview(
                              kind: kind,
                              choice: choice,
                              stock: style.paperIndex,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                BookDetailOptions(
                  kind: kind,
                  choice: choice,
                  onChanged: _change,
                ),
                const SizedBox(height: 4),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    key: ValueKey('detail-${kind.name}-reset'),
                    onPressed: () => _change((_) => const BookDetailChoice()),
                    child: Text('$target 설정 초기화'),
                  ),
                ),
              ],
            ),
          ),
          if (controller.saveError != null)
            PaperSettingsSaveNotice(onRetry: controller.retrySave),
        ],
      );
    },
  );
}

class _DetailChoices extends StatelessWidget {
  const _DetailChoices({
    required this.title,
    required this.control,
    required this.labels,
    required this.selected,
    required this.onSelected,
    this.specimen,
    this.compact = false,
  });

  final String title, control;
  final List<String> labels;
  final int selected;
  final ValueChanged<int>? onSelected;
  final Widget Function(int)? specimen;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final buildSpecimen = specimen;
    final inlineTitle = compact && buildSpecimen == null;
    final labelSize = inlineTitle ? 13.0 : 14.0;
    const gap = 6.0;
    final scaler = MediaQuery.textScalerOf(context);
    final longest = labels.map((label) => label.length).reduce(math.max);
    final minWidth = scaler.scale(labelSize) * longest + 12;
    final choose = onSelected;
    final heading = Semantics(
      header: true,
      child: Text(title, style: const TextStyle(fontSize: 16)),
    );
    return LayoutBuilder(
      builder: (context, box) {
        final titleWidth = scaler.scale(16) * title.length;
        final inline =
            inlineTitle &&
            box.maxWidth >= titleWidth + labels.length * (minWidth + gap);
        final choiceWidth = inline
            ? box.maxWidth - titleWidth - gap
            : box.maxWidth;
        final columns = ((choiceWidth + gap) ~/ (minWidth + gap)).clamp(
          1,
          labels.length,
        );
        final width = (choiceWidth - (columns - 1) * gap) / columns;
        final choices = Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (var i = 0; i < labels.length; i++)
              SizedBox(
                width: width,
                child: Semantics(
                  selected: selected == i,
                  child: OutlinedButton(
                    key: ValueKey('$control-$i'),
                    onPressed: choose == null ? null : () => choose(i),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      padding: EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: compact ? 4 : 6,
                      ),
                      backgroundColor: selected == i
                          ? panelSelectedColor(paper)
                          : null,
                      side: BorderSide(
                        color: selected == i
                            ? brandInk
                            : inlineTitle
                            ? Colors.transparent
                            : line,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (buildSpecimen != null) ...[
                              Center(
                                child: ExcludeSemantics(
                                  child: Opacity(
                                    opacity: choose == null ? .42 : 1,
                                    child: buildSpecimen(i),
                                  ),
                                ),
                              ),
                              SizedBox(height: compact ? 2 : 4),
                            ],
                            Text(
                              labels[i],
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: labelSize),
                            ),
                          ],
                        ),
                        if (selected == i && buildSpecimen != null)
                          const Positioned(
                            right: 1,
                            top: 0,
                            child: Icon(CupertinoIcons.checkmark, size: 12),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
        return inline
            ? Row(
                children: [
                  SizedBox(width: titleWidth, child: heading),
                  const SizedBox(width: gap),
                  Expanded(child: choices),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  heading,
                  SizedBox(height: compact ? 4 : 6),
                  choices,
                ],
              );
      },
    );
  }
}

class _DetailColors extends StatelessWidget {
  const _DetailColors({
    required this.kind,
    required this.design,
    required this.choice,
    required this.onSelected,
  });

  final BookDetailKind kind;
  final BookDetailDesign design;
  final BookDetailChoice choice;
  final ValueChanged<int>? onSelected;

  @override
  Widget build(BuildContext context) {
    final choose = onSelected;
    return SizedBox(
      width: double.infinity,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 6,
        children: [
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 7,
            children: [
              Semantics(
                header: true,
                child: const Text('색', style: TextStyle(fontSize: 16)),
              ),
              Text(
                design.tones[choice.tone],
                semanticsLabel: '현재 색: ${design.tones[choice.tone]}',
                style: const TextStyle(color: detailMetadataInk, fontSize: 13),
              ),
            ],
          ),
          Wrap(
            children: [
              for (var index = 0; index < design.colors.length; index++)
                _swatch(index, choose),
            ],
          ),
        ],
      ),
    );
  }

  Widget _swatch(int index, ValueChanged<int>? choose) {
    final color = design.colors[index];
    final selected = choice.tone == index;
    return Semantics(
      label: design.tones[index],
      selected: selected,
      child: Tooltip(
        message: design.tones[index],
        excludeFromSemantics: true,
        child: IconButton(
          key: ValueKey('detail-${kind.name}-tone-$index'),
          onPressed: choose == null ? null : () => choose(index),
          style: IconButton.styleFrom(
            minimumSize: const Size.square(48),
            padding: EdgeInsets.zero,
            tapTargetSize: MaterialTapTargetSize.padded,
            visualDensity: VisualDensity.standard,
          ),
          icon: Opacity(
            opacity: choose == null ? .42 : 1,
            child: Container(
              width: 28,
              height: 28,
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? brandInk : Colors.transparent,
                ),
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color,
                  border: Border.all(
                    color: detailMetadataInk.withValues(alpha: .6),
                  ),
                ),
                child: selected
                    ? Icon(
                        CupertinoIcons.checkmark,
                        size: 13,
                        color: color.computeLuminance() > .35
                            ? ink
                            : Colors.white,
                      )
                    : const SizedBox.expand(),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RibbonSpread extends StatelessWidget {
  const _RibbonSpread({required this.choice, required this.stock});

  final BookDetailChoice choice;
  final int stock;

  @override
  Widget build(BuildContext context) {
    final color = paperColors[stock];
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 285),
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border.all(color: muted.withValues(alpha: .56)),
            borderRadius: BorderRadius.circular(4),
            color: const Color(0xffcfbda4),
            boxShadow: const [
              BoxShadow(
                color: Color(0x265a4432),
                blurRadius: 6,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(3, 3, 3, 5),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: color,
                    image: paperGrain(color, paperGrainOpacity[stock] + .15),
                    gradient: LinearGradient(
                      colors: [color, panelSelectedColor(color), color, color],
                      stops: const [.42, .497, .53, 1],
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(10, 39, 10, 8),
                    child: MediaQuery.withNoTextScaling(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              children: [
                                for (var i = 0; i < 3; i++)
                                  const Divider(height: 13),
                              ],
                            ),
                          ),
                          const SizedBox(width: 15),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '천천히 책을 펼쳤다.\n어제 남긴 한 줄이\n그 자리에 있었다.',
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: ink,
                                    fontSize: 11,
                                    height: 1.2,
                                  ),
                                ),
                                SizedBox(height: 5),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: Text(
                                    '– 7 –',
                                    style: TextStyle(
                                      color: detailMetadataInk,
                                      fontSize: 10,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  right: 17,
                  top: -5,
                  child: RibbonBookmark(choice: choice, width: 13, height: 37),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class BookDetailOptions extends StatelessWidget {
  const BookDetailOptions({
    super.key,
    required this.kind,
    required this.choice,
    required this.onChanged,
    this.heading,
    this.description,
  });

  final BookDetailKind kind;
  final BookDetailChoice choice;
  final ValueChanged<BookDetailChoice Function(BookDetailChoice)> onChanged;
  final Widget? heading;
  final String? description;

  @override
  Widget build(BuildContext context) {
    final design = BookDetailDesign.of(kind);
    final ribbon = kind == BookDetailKind.ribbon;
    final target = ribbon ? '책갈피' : design.title;
    final title = heading;
    final compact = title != null;
    final inlineSwitch =
        compact && MediaQuery.textScalerOf(context).scale(16) <= 24;
    final note = description;
    final switchKey = ValueKey('detail-${kind.name}-enabled');
    void switchDisplay(bool value) =>
        onChanged((current) => current.copy(enabled: value));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (inlineSwitch)
          Row(
            children: [
              Expanded(child: title),
              const SizedBox(width: 4),
              const ExcludeSemantics(
                child: Text('표시', style: TextStyle(fontSize: 14)),
              ),
              Semantics(
                label: '$target 표시',
                child: Switch(
                  key: switchKey,
                  value: choice.enabled,
                  activeTrackColor: panelSwitchTrack,
                  activeThumbColor: panelSwitchThumb,
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                  onChanged: switchDisplay,
                ),
              ),
            ],
          )
        else ...[
          ?title,
          SwitchListTile(
            key: switchKey,
            contentPadding: EdgeInsets.zero,
            title: Text('$target 표시'),
            value: choice.enabled,
            activeTrackColor: panelSwitchTrack,
            activeThumbColor: panelSwitchThumb,
            onChanged: switchDisplay,
          ),
        ],
        if (note != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              note,
              style: const TextStyle(fontSize: 14, color: detailMetadataInk),
            ),
          ),
        const Divider(height: 1),
        SizedBox(height: compact ? 6 : 12),
        _DetailChoices(
          compact: compact,
          title: kind == BookDetailKind.pencil ? '농도' : '모양',
          control: 'detail-${kind.name}-variant',
          labels: design.variants,
          selected: choice.variant,
          onSelected: choice.enabled
              ? (index) => onChanged((current) => current.copy(variant: index))
              : null,
          specimen: (index) {
            final option = choice.copy(enabled: true, variant: index);
            return switch (kind) {
              BookDetailKind.ribbon => RibbonBookmark(
                choice: option,
                width: 26,
                height: 46,
              ),
              BookDetailKind.pressedFlower => PressedFlower(
                choice: option,
                size: 51,
              ),
              _ => BookDetailSample(
                kind: kind,
                choice: option,
                size: const Size(92, 48),
              ),
            };
          },
        ),
        SizedBox(height: compact ? 5 : 10),
        _DetailColors(
          kind: kind,
          design: design,
          choice: choice,
          onSelected: choice.enabled
              ? (index) => onChanged((current) => current.copy(tone: index))
              : null,
        ),
        const Divider(height: 1),
        if (kind == BookDetailKind.pressedFlower) ...[
          SizedBox(height: compact ? 5 : 10),
          _DetailChoices(
            compact: compact,
            title: '위치',
            control: 'detail-pressedFlower-placement',
            labels: const ['오른쪽 아래', '왼쪽 아래', '아래 가운데'],
            selected: choice.placement,
            onSelected: choice.enabled
                ? (index) =>
                      onChanged((current) => current.copy(placement: index))
                : null,
          ),
        ],
      ],
    );
  }
}

class BookDetailSample extends StatelessWidget {
  const BookDetailSample({
    super.key,
    required this.kind,
    required this.choice,
    this.size = const Size(62, 38),
  });

  final BookDetailKind kind;
  final BookDetailChoice choice;
  final Size size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: IgnorePointer(
      child: ExcludeFocus(
        child: SizedBox(
          width: size.width,
          height: size.height,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(5),
              border: Border.all(color: line),
              color: const Color(0xfff3eadb),
            ),
            child: Opacity(
              opacity: choice.enabled ? 1 : .42,
              child: MediaQuery.withNoTextScaling(
                child: Padding(
                  padding: const EdgeInsets.all(5),
                  child: switch (kind) {
                    BookDetailKind.ribbon => Center(
                      child: RibbonBookmark(
                        choice: choice.copy(enabled: true),
                        width: 10,
                        height: 25,
                      ),
                    ),
                    BookDetailKind.pressedFlower => Center(
                      child: PressedFlower(
                        choice: choice.copy(enabled: true),
                        size: 26,
                      ),
                    ),
                    _ => FittedBox(
                      fit: BoxFit.contain,
                      child: SizedBox(
                        width: 155,
                        child: BookDetailPreview(
                          kind: kind,
                          choice: choice.copy(enabled: true),
                        ),
                      ),
                    ),
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Synthetic specimens: never create pages, owner data, marks or dates.
class BookDetailPreview extends StatelessWidget {
  const BookDetailPreview({
    super.key,
    required this.kind,
    required this.choice,
    this.stock = 0,
  });
  final BookDetailKind kind;
  final BookDetailChoice choice;
  final int stock;
  @override
  Widget build(BuildContext context) => switch (kind) {
    BookDetailKind.ribbon => _RibbonSpread(choice: choice, stock: stock),
    BookDetailKind.bookplate => Bookplate(
      title: '오래 곁에 둘 문장들',
      owner: '쓰는 사람',
      summary: '모양 미리보기',
      onOwner: () {},
      choice: choice,
      margin: EdgeInsets.zero,
    ),
    BookDetailKind.sourceSlip => SourceSlip(
      choice: choice,
      child: const Text(
        '오래 곁에 두고 싶은\n문장을 한 줄씩 옮깁니다.',
        style: TextStyle(
          fontFamily: appFontFamily,
          fontFamilyFallback: appFontFallback,
          fontSize: 16,
          height: 1.8,
          color: ink,
        ),
      ),
    ),
    BookDetailKind.pencil => Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Text.rich(
        pencilTextSpan(
          value: const TextEditingValue(text: '마음이 머문 문장을 씁니다.'),
          marks: const [PencilMark(0, 9)],
          choice: choice,
        ),
        style: const TextStyle(
          fontFamily: appFontFamily,
          fontFamilyFallback: appFontFallback,
          fontSize: 18,
          height: 1.8,
          color: ink,
        ),
      ),
    ),
    BookDetailKind.ornament => Padding(
      padding: const EdgeInsets.symmetric(vertical: 22),
      child: Center(
        child: SizedBox(
          width: 220,
          child: PageOrnament(
            choice: choice,
            child: const Text(
              '12 / 24',
              textAlign: TextAlign.center,
              style: TextStyle(color: muted, fontSize: 13),
            ),
          ),
        ),
      ),
    ),
    BookDetailKind.binding => SizedBox(
      height: 110,
      child: ColoredBox(
        color: paper,
        child: Stack(
          fit: StackFit.expand,
          children: [
            BookBinding(choice: choice),
            const Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: EdgeInsets.only(left: 32),
                child: Text(
                  '한 권의 안쪽',
                  style: TextStyle(
                    fontFamily: appFontFamily,
                    fontFamilyFallback: appFontFallback,
                    fontSize: 18,
                    color: ink,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
    BookDetailKind.recordDivider => RecordDivider(choice: choice),
    BookDetailKind.pressedFlower => SizedBox(
      height: 112,
      child: Align(
        alignment: flowerAlignment(choice),
        child: PressedFlower(choice: choice, size: 92),
      ),
    ),
    BookDetailKind.dateStamp => Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Center(
        child: DateStamp(date: '2026-11-10', choice: choice),
      ),
    ),
  };
}
