import 'dart:io';
import 'package:dio/dio.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../models/food_analysis_result.dart';

class ApiService {
  // 建立 Dio 實例並設定基礎配置
  final Dio _dio = Dio(
    BaseOptions(
      // 注意：實體機測試請換成電腦的區域 IP，例如 192.168.1.100
      // Android 模擬器使用 10.0.2.2
      baseUrl: "http://127.0.0.1:8000",
      connectTimeout: const Duration(seconds: 10), // 連線逾時
      receiveTimeout: const Duration(seconds: 30), // AI 分析較久，給 30 秒
    ),
  );

  /// 傳送照片並取得 AI 營養分析（使用 Firebase Storage）
  Future<Map<String, dynamic>?> analyzeFoodImage(File imageFile) async {
    try {
      // 1. 上傳至 Firebase Storage
      String fileName = 'foods/${DateTime.now().millisecondsSinceEpoch}.jpg';
      Reference ref = FirebaseStorage.instance.ref().child(fileName);
      await ref.putFile(imageFile);
      String imageUrl = await ref.getDownloadURL();

      // 2. 將圖片 URL 傳給你的 FastAPI
      // 注意：後端 API 也要修改成接收 image_url 參數
      final response = await _dio.post(
        "/ai/analyze-food",
        data: {"image_url": imageUrl},
      );

      if (response.statusCode == 200) {
        return response.data; // 回傳 JSON 資料
      }
    } on DioException catch (e) {
      _handleError(e);
    } catch (e) {
      print("上傳或分析失敗: $e");
    }
    return null;
  }

  /// 儲存消費記錄到後端
  Future<bool> saveConsumptionLog({
    required String user_id,
    required FoodAnalysisResult result,
    required double amount,
  }) async {
    try {
      final response = await _dio.post(
        "/ai/save-log",
        data: {
          "user_id": user_id,
          "food_name": result.foodName,
          "amount": amount,
          "raw_calories": result.rawCalories,
          "adjusted_calories": result.adjustedCalories,
        },
      );

      return response.statusCode == 200;
    } catch (e) {
      print("儲存失敗: $e");
      return false;
    }
  }

  /// 獲取歷史紀錄
  Future<List<dynamic>> getHistory() async {
    try {
      final response = await _dio.get("/ai/history");
      if (response.statusCode == 200) {
        // 後端回傳的是 {"total": x, "data": [...]}
        return response.data['data'];
      }
    } catch (e) {
      print("獲取歷史失敗: $e");
    }
    return [];
  }

  /// 刪除紀錄
  Future<bool> deleteAnalysis(String id) async {
    try {
      final response = await _dio.delete("/ai/history/$id");
      return response.statusCode == 200;
    } catch (e) {
      print("刪除失敗: $e");
      return false;
    }
  }

  /// 修正熱量、蛋白質或名稱
  Future<bool> updateAnalysis(
    String id,
    String name,
    double calories,
    double protein, // 必填參數,與後端一致
  ) async {
    try {
      final data = {
        "food_name": name,
        "calories": calories, // 統一使用 calories
        "protein": protein,
      };

      final response = await _dio.put("/ai/history/$id", data: data);
      return response.statusCode == 200;
    } catch (e) {
      print("更新失敗: $e");
      return false;
    }
  }

  /// 獲取統計數據
  Future<Map<String, dynamic>?> getStats() async {
    try {
      final response = await _dio.get("/ai/stats");
      if (response.statusCode == 200) {
        return response.data;
      }
    } catch (e) {
      print("獲取統計失敗: $e");
    }
    return null;
  }

  /// 確認儲存 AI 分析結果到資料庫
  Future<bool> confirmSave(String userId, Map<String, dynamic> aiData) async {
    try {
      // 確保傳送給後端的 aiData 裡面的 diet_data 包含 protein
      final response = await _dio.post(
        "/ai/assistant/confirm-save",
        data: {"user_id": userId, "ai_data": aiData},
      );
      return response.statusCode == 200;
    } catch (e) {
      print("儲存失敗: $e");
      return false;
    }
  }

  /// 錯誤處理邏輯
  void _handleError(DioException e) {
    if (e.type == DioExceptionType.connectionTimeout) {
      print("❌ 連線逾時，請檢查後端是否啟動");
    } else if (e.type == DioExceptionType.receiveTimeout) {
      print("❌ AI 回應太慢，請檢查 Gemini API 狀態");
    } else {
      print("❌ 發生錯誤: ${e.message}");
    }
  }
}
