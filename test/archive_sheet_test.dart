import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:writing_human/data/library_backup.dart';
import 'package:writing_human/data/library_controller.dart';
import 'package:writing_human/data/model.dart';
import 'package:writing_human/ui/archive_sheet.dart';

import 'widget_test.dart' show MemoryStore;

class _BackupPicker extends FilePicker {
  late LibraryBackup backup;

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
