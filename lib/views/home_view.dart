import 'package:flutter/material.dart';
import 'chat_view.dart';
import 'chat/history_view.dart';

class HomeView extends StatefulWidget {
  const HomeView({super.key});

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  int _currentIndex = 0;

  // 1. 定義 GlobalKey，指定型別為 HistoryViewState
  final GlobalKey<HistoryViewState> _historyKey = GlobalKey<HistoryViewState>();

  // 2. 處理 Tab 切換
  void _onItemTapped(int index) {
    setState(() {
      _currentIndex = index;
    });

    // 3. 【關鍵】如果切換到「紀錄」頁 (Index 1)，主動觸發刷新
    if (index == 1) {
      print("📊 切換到歷史頁面，觸發自動刷新");
      // 使用此方法可以確保每次切換 Tab 就重新抓取資料
      _historyKey.currentState?.refreshData();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: [
          ChatView(),
          // 4. 將 Key 綁定給 HistoryView
          HistoryView(key: _historyKey),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: _onItemTapped,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.assistant), label: '助理'),
          BottomNavigationBarItem(icon: Icon(Icons.history), label: '紀錄'),
        ],
      ),
    );
  }
}
