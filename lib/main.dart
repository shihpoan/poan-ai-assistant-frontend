import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart'; // 確保導入這個
import 'firebase_options.dart'; // 導入生成的 Firebase 配置
import 'views/home_view.dart'; // 導入導覽首頁

void main() async {
  // 1. 確保 Flutter 引擎的 Widget 綁定已經初始化
  WidgetsFlutterBinding.ensureInitialized();

  // 2. 初始化 Firebase (使用自動生成的平台配置)
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // 3. 正式啟動 App
  runApp(SuccessAssistantApp());
}

class SuccessAssistantApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '成功者全方位助理',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.blue,
        scaffoldBackgroundColor: Color(0xFFF5F5F5), // 淺灰色背景,讓聊天氣泡更明顯
        appBarTheme: AppBarTheme(
          backgroundColor: Colors.white,
          elevation: 1,
          titleTextStyle: TextStyle(
            color: Colors.black,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
          iconTheme: IconThemeData(color: Colors.black),
        ),
      ),
      home: const HomeView(), // 設為入口頁面
    );
  }
}
