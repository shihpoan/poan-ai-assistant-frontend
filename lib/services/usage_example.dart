// 使用範例：儲存消費記錄

// 在 food_analyze_view.dart 中使用
// Future<void> _saveLog() async {
//   if (_result == null) return;
//   
//   // 假設使用者 ID 為 "user_123"，食物份量為 1.0
//   final success = await _apiService.saveConsumptionLog(
//     user_id: "user_123",  // 實際使用時應該從用戶登入狀態取得
//     result: _result!,
//     amount: 1.0,  // 可以讓使用者輸入份量
//   );
//   
//   if (success) {
//     ScaffoldMessenger.of(context).showSnackBar(
//       const SnackBar(content: Text('記錄已儲存！')),
//     );
//   } else {
//     ScaffoldMessenger.of(context).showSnackBar(
//       const SnackBar(content: Text('儲存失敗,請稍後再試')),
//     );
//   }
// }

// 可以在結果卡片中添加一個「儲存記錄」按鈕
// ElevatedButton(
//   onPressed: _saveLog,
//   child: const Text('儲存到我的記錄'),
// )
