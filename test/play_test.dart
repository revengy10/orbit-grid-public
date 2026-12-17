import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_grid/game/store.dart';
import 'package:orbit_grid/main.dart';

class MemoryStore implements GameStore {
  final entries = <String, Map<String, dynamic>>{};
  @override
  Future<Map<String, dynamic>?> read(String id) async => entries[id];
  @override
  Future<void> write(String id, Map<String, dynamic> data) async {
    entries[id] = data;
  }
}

void main() {
  testWidgets('open a chart, fill a cell, undo and return to the atlas', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final previewFont = Platform.environment['ORBIT_PREVIEW_FONT'];
    if (previewFont != null) {
      for (final family in ['Roboto', 'serif', 'OrbitPreview']) {
        final loader = FontLoader(family)
          ..addFont(
            Future.value(
              ByteData.sublistView(File(previewFont).readAsBytesSync()),
            ),
          );
        await loader.load();
      }
      final loader = FontLoader('MaterialIcons')
        ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
      await loader.load();
    }
    final store = MemoryStore();
    final boundary = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: boundary,
        child: MaterialApp(
          theme: ThemeData(
            brightness: Brightness.dark,
            scaffoldBackgroundColor: sky,
            colorScheme: ColorScheme.fromSeed(
              seedColor: mint,
              brightness: Brightness.dark,
            ),
            fontFamily: previewFont == null ? null : 'OrbitPreview',
          ),
          home: Atlas(store: store),
        ),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> capture(String name) async {
      final dir = Platform.environment['ORBIT_PREVIEW_DIR'];
      if (dir == null) return;
      final box =
          boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await box.toImage(pixelRatio: 2);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        await File('$dir/$name.png').writeAsBytes(bytes!.buffer.asUint8List());
        image.dispose();
      });
    }

    await capture('atlas');
    await tester.tap(find.text('01'));
    await tester.pumpAndSettle();
    expect(find.text('Chart 01'), findsOneWidget);
    await capture('chart');
    await tester.tap(find.bySemanticsLabel(RegExp(r'row .*empty')).first);
    await tester.pump();
    expect(store.entries['orbit-1']?['history'], isNotEmpty);
    await tester.tap(find.text('Undo'));
    await tester.pump();
    expect(store.entries['orbit-1']?['history'], isEmpty);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Orbit Grid'), findsOneWidget);
  });
}
