import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:kondate_app/main.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  testWidgets('App smoke test - renders without crash', (WidgetTester tester) async {
    await tester.pumpWidget(const KondateApp());
    await tester.pump();

    // ホームアイコンが表示されていること（カスタムボトムナビ確認）
    expect(find.byIcon(Icons.home_rounded), findsOneWidget);
  });
}
