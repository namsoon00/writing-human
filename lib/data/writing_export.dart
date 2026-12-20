import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'model.dart';
import 'original_photo_store.dart';
import '../source/source_scan.dart';
import 'writing_title.dart';

List<WritingPage> _orderedPages(Library library, String recordId) =>
    library.pages.where((p) => p.recordId == recordId).toList()
      ..sort((a, b) => a.number.compareTo(b.number));

Uint8List exportRecordText(Library library, WritingRecord record) =>
    utf8.encode(
      [
        writingTitle(record, _orderedPages(library, record.id)),
        ..._orderedPages(library, record.id).map((p) => p.text),
      ].join('\n\n'),
    );

Future<Uint8List> exportBookPdf(Library library, Book book) async {
  final fonts = await (
    rootBundle.load('assets/fonts/WritingHumanDevelopment-Regular.ttf'),
    rootBundle.load('assets/fonts/NanumMyeongjo-Regular.ttf'),
    rootBundle.load('assets/fonts/NanumGothic-Regular.ttf'),
  ).wait;
  final entries =
      <({String title, List<({String text, List<Uint8List> images})> pages})>[];
  for (final record in library.records.where((r) => r.bookId == book.id)) {
    final pages = _orderedPages(library, record.id);
    if (pages.isEmpty) continue;
    final bodies = <({String text, List<Uint8List> images})>[];
    for (final page in pages) {
      final images = <Uint8List>[];
      if (page.notebookPhoto case final photo?) {
        final original = await const OriginalPhotoStore().load(photo.photoId);
        if (original == null) {
          throw const FormatException('이 기기에서 노트 사진을 찾을 수 없어요.');
        }
        for (final region in photo.displayRegions) {
          final image = await ScanImage.decode(
            original,
            region: region == null
                ? null
                : Rect.fromLTRB(region[0], region[1], region[2], region[3]),
            sampleDimension: 1600,
          );
          images.add(image.bytes);
        }
      }
      bodies.add((text: page.text, images: images));
    }
    entries.add((title: writingTitle(record, pages), pages: bodies));
  }
  return compute(_buildPdf, (book: book, fonts: fonts, entries: entries));
}

Future<Uint8List> _buildPdf(
  ({
    Book book,
    (ByteData, ByteData, ByteData) fonts,
    List<({String title, List<({String text, List<Uint8List> images})> pages})>
    entries,
  })
  input,
) async {
  final document = pw.Document(
    title: input.book.title,
    author: input.book.author,
  );
  final font = pw.Font.ttf(input.fonts.$1);
  final fallback = [pw.Font.ttf(input.fonts.$2), pw.Font.ttf(input.fonts.$3)];
  final ink = PdfColor.fromHex('#302c27');
  final muted = PdfColor.fromHex('#655d52');
  pw.TextStyle style(double size, PdfColor color) => pw.TextStyle(
    font: font,
    fontFallback: fallback,
    fontSize: size,
    color: color,
    lineSpacing: 6,
  );
  document.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(58, 62, 58, 50),
      maxPages: 10000,
      footer: (context) => pw.Align(
        alignment: pw.Alignment.center,
        child: pw.Text('${context.pageNumber}', style: style(10, muted)),
      ),
      build: (_) => [
        pw.Text(
          input.book.title,
          style: style(28, ink),
          overflow: pw.TextOverflow.span,
        ),
        if (input.book.author.isNotEmpty)
          pw.Text(
            input.book.author,
            style: style(12, muted),
            overflow: pw.TextOverflow.span,
          ),
        pw.SizedBox(height: 26),
        for (final entry in input.entries) ...[
          pw.NewPage(freeSpace: 80),
          pw.Text(
            entry.title,
            style: style(15, muted),
            overflow: pw.TextOverflow.span,
          ),
          pw.SizedBox(height: 12),
          for (final body in entry.pages) ...[
            pw.Text(
              body.text,
              style: style(13, ink),
              overflow: pw.TextOverflow.span,
            ),
            for (final image in body.images) ...[
              pw.NewPage(freeSpace: 360),
              pw.Center(
                child: pw.Image(
                  pw.MemoryImage(image),
                  height: 340,
                  fit: pw.BoxFit.contain,
                ),
              ),
              pw.SizedBox(height: 8),
            ],
            pw.SizedBox(height: 14),
          ],
          pw.SizedBox(height: 12),
        ],
      ],
    ),
  );
  return document.save();
}
