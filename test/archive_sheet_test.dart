import 'dart:convert';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:writing_human/data/original_photo_store.dart';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:writing_human/data/library_backup.dart';
import 'package:writing_human/data/library_controller.dart';
import 'package:writing_human/data/model.dart';
import 'package:writing_human/ui/archive_sheet.dart';

import 'widget_test.dart' show MemoryStore;
import 'source_intake_test.dart' show preparePhotoStorage;

class _BackupPicker extends FilePicker {
  late LibraryBackup backup;
  int saved = 0;
  @override
  Future<String?> saveFile({
    String? dialogTitle,
    String? fileName,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Uint8List? bytes,
    bool lockParentWindow = false,
  }) async {
    saved++;
    return '/synthetic-backup.json';
  }

  @override
  Future<FilePickerResult?> pickFiles({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileLoading,
    bool allowCompression = false,
    int compressionQuality = 0,
    bool allowMultiple = false,
    bool withData = false,
    bool withReadStream = false,
    bool lockParentWindow = false,
    bool readSequential = false,
  }) async {
    final bytes = utf8.encode(backup.encode());
    return FilePickerResult([
      PlatformFile(
        name: 'backup.json',
        size: bytes.length,
        readStream: Stream.value(bytes),
      ),
    ]);
  }
}

void main() {
  testWidgets(
    'Missing photos require confirmation and a later backup repairs without duplication',
    (tester) async {
      await preparePhotoStorage(tester);
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final bytes = Uint8List.fromList([1, 2, 3]);
      final id = sha256.convert(bytes).toString();
      final original = RegisteredOriginal(
        'original',
        '',
        photoId: id,
        photoGuide: true,
        photoRegion: const [.1, .2, .9, .7],
      );
      final data = Library(
        records: [
          WritingRecord(id: 'r', title: '사진 필사', originals: [original]),
        ],
        pages: [
          WritingPage(
            id: 'p',
            recordId: 'r',
            number: 1,
            text: '쓴 문장',
            base: 2,
            extent: 2,
          ),
        ],
        activePageId: 'p',
      );
      final picker = _BackupPicker()
        ..backup = LibraryBackup(data, DateTime(2026, 12, 8));
      FilePicker.platform = picker;
      final store = MemoryStore();
      final controller = LibraryController(store, store.data);
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ArchiveSheet(controller: controller, canAccess: () => true),
          ),
        ),
      );
      Future<void> settle() async {
        for (var i = 0; i < 10; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)),
          );
          await tester.pump(const Duration(milliseconds: 100));
        }
      }

      Future<void> tap(String label) async {
        final f = find.text(label);
        await tester.ensureVisible(f);
        await tester.runAsync(() => tester.tap(f));
        await settle();
      }

      await tap('백업에서 가져오기');
      expect(find.textContaining('원본 사진 1장은 파일과 이 기기에 없어요.'), findsOneWidget);
      await tap('취소');
      expect(controller.library.pages, isEmpty);
      await tap('백업에서 가져오기');
      await tap('있는 기록 가져오기');
      expect(find.textContaining('원본 사진 1장은 없어요.'), findsOneWidget);
      expect(controller.library.pages.single.extent, 2);
      await tap('전체 백업 내보내기');
      expect(find.text('사진이 빠진 백업'), findsOneWidget);
      await tap('취소');
      expect(picker.saved, 0);
      await tap('전체 백업 내보내기');
      await tap('있는 기록 내보내기');
      expect(picker.saved, 1);
      expect(controller.library.lastBackupAt, isNull);
      picker.backup = LibraryBackup(
        data,
        DateTime(2026, 12, 8),
        photos: {id: base64Encode(bytes)},
      );
      await tap('백업에서 가져오기');
      await tap('가져오기');
      expect(controller.library.pages.length, 1);
      expect(controller.library.pages.single.text, '쓴 문장');
      expect(controller.library.pages.single.extent, 2);
      final photo = await tester.runAsync(
        () => const OriginalPhotoStore().load(id),
      );
      expect(photo, bytes);
      picker.backup = LibraryBackup(data, DateTime(2026, 12, 8));
      await tap('백업에서 가져오기');
      expect(find.textContaining('이 기기에 있는 사진 1장은 그대로 사용해요.'), findsOneWidget);
      expect(find.text('있는 기록 가져오기'), findsNothing);
      await tap('가져오기');
      expect(find.text('백업을 가져왔어요.'), findsOneWidget);
      await tap('전체 백업 내보내기');
      expect(controller.library.lastBackupAt, isNotNull);
      expect(picker.saved, 2);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Backup confirmation counts ordinary and trashed pages separately',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final picker = _BackupPicker();
      FilePicker.platform = picker;

      final store = MemoryStore();
      final controller = LibraryController(store, store.data);
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ArchiveSheet(controller: controller, canAccess: () => true),
          ),
        ),
      );

      for (final hasTrashedPage in [false, true]) {
        picker.backup = LibraryBackup(
          Library(
            books: const [Book(id: 'book', title: '수첩')],
            records: const [
              WritingRecord(id: 'record', title: '필사', bookId: 'book'),
            ],
            pages: const [
              WritingPage(id: 'one', recordId: 'record', number: 1),
            ],
            trashedPages: [
              if (hasTrashedPage)
                const WritingPage(id: 'two', recordId: 'record', number: 2),
            ],
          ),
          DateTime(2026, 12, 2),
        );
        await tester.tap(find.text('백업에서 가져오기'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.textContaining('1권 · 1편 · 1쪽'), findsOneWidget);
        expect(
          find.textContaining('휴지통 1쪽'),
          hasTrashedPage ? findsOneWidget : findsNothing,
        );
        expect(
          find.widgetWithText(FilledButton, '가져오기').hitTestable(),
          findsOneWidget,
        );
        await tester.tap(find.widgetWithText(TextButton, '취소'));
        await tester.pumpAndSettle();
        expect(store.writes, 0);
      }
    },
  );
}
