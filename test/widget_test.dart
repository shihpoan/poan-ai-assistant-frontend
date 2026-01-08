// 成功者助理 App - Widget 測試
//
// 測試 ChatView 的基本功能

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ai_frontend/main.dart';

void main() {
  testWidgets('App 啟動測試', (WidgetTester tester) async {
    // 建構 App 並觸發一幀
    await tester.pumpWidget(SuccessAssistantApp());

    // 驗證 App 標題存在
    expect(find.text('成功者全方位助理'), findsOneWidget);

    // 驗證輸入框存在
    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('聊天介面基本元素測試', (WidgetTester tester) async {
    // 建構 App
    await tester.pumpWidget(SuccessAssistantApp());

    // 驗證發送按鈕存在
    expect(find.byIcon(Icons.send), findsOneWidget);

    // 驗證相機按鈕存在
    expect(find.byIcon(Icons.camera_alt), findsOneWidget);
  });
}
