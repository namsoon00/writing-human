import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:writing_human/data/model.dart';
import 'package:writing_human/main.dart';
import 'package:writing_human/ui/editor.dart';
import 'package:writing_human/ui/paper_panel.dart';
import 'package:writing_human/ui/source_reading.dart';
import 'navigation_flow_test.dart' show fixture;
import 'widget_test.dart' show MemoryStore;

void main() {
  testWidgets(
    'Short web paper scrolls on touch without selecting existing writing',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 360);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final body = List.filled(30, '창가에서 쓰던 글을 이어 씁니다.').join('\n');
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PageEditor(
              page: WritingPage(
                id: 'paper',
                recordId: 'record',
                number: 1,
                text: body,
              ),
              onChanged: (_, _, _, _, _) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final field = tester.widget<TextField>(
        find.byKey(const ValueKey('page-text')),
      );

      final start = tester.getCenter(find.byKey(const ValueKey('page-text')));
      for (var i = 0; i < 3; i++) {
        await tester.timedDragFrom(
          start,
          const Offset(0, -144),
          const Duration(milliseconds: 250),
        );
        await tester.pumpAndSettle();
      }
      expect(field.scrollController!.offset, greaterThan(100));
      expect(field.controller!.selection.isCollapsed, isTrue);
      expect(field.controller!.text, body);

      final held = await tester.startGesture(
        start,
        kind: PointerDeviceKind.touch,
      );
      await tester.pump(const Duration(milliseconds: 650));
      await held.up();
      await tester.pumpAndSettle();
      expect(field.controller!.selection.isCollapsed, isFalse);
    },
    skip: !kIsWeb,
    variant: const TargetPlatformVariant({TargetPlatform.macOS}),
  );

  testWidgets(
    'Edge back follows a local source/list step before leaving the route',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = MemoryStore()..data = fixture;
      await tester.pumpWidget(WritingHumanApp(store: store));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('writing-originals')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('종이 위에 문장을 씁니다.'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('paper-internal-back-edge')),
        findsOneWidget,
      );
      await tester.dragFrom(const Offset(5, 300), const Offset(200, 0));
      await tester.pumpAndSettle();
      expect(find.byType(SourceReading), findsOneWidget);
      expect(find.byKey(const ValueKey('source-reading-text')), findsNothing);
      expect(store.data.activePageId, 'pa');
    },
    variant: TargetPlatformVariant({
      TargetPlatform.iOS,
      TargetPlatform.android,
      TargetPlatform.linux,
    }),
  );

  testWidgets(
    'iOS native edge gesture pops a full page and keeps the underlying screen',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(platform: TargetPlatform.iOS),
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.push(
                  context,
                  paperPanelRoute(
                    (_) => const PaperPanel(
                      child: Column(
                        children: [PaperPanelHeader('원문'), Text('읽는 내용')],
                      ),
                    ),
                  ),
                ),
                child: const Text('열기'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('열기'));
      await tester.pumpAndSettle();
      await tester.dragFrom(const Offset(1, 300), const Offset(320, 0));
      await tester.pumpAndSettle();
      expect(find.text('읽는 내용'), findsNothing);
      expect(find.text('열기'), findsOneWidget);
    },
  );

  testWidgets('Full-screen back cannot bypass a failed-save guard', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.push(
                context,
                paperSheetRoute(
                  (_) => const PopScope(
                    canPop: false,
                    child: PaperPanel(child: Text('저장 실패 · 다시 저장')),
                  ),
                ),
              ),
              child: const Text('열기'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('열기'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('paper-sheet-handle')), findsNothing);
    expect(find.byKey(const ValueKey('paper-panel-page')), findsOneWidget);
    await tester.dragFrom(const Offset(5, 300), const Offset(200, 0));
    await tester.pumpAndSettle();
    expect(find.text('저장 실패 · 다시 저장'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('저장 실패 · 다시 저장'), findsOneWidget);
  });
}
