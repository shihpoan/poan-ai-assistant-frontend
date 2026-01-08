import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../services/api_service.dart';
import '../../models/food_analysis_result.dart';
import 'history_view.dart';

class FoodAnalyzeView extends StatefulWidget {
  const FoodAnalyzeView({super.key});

  @override
  State<FoodAnalyzeView> createState() => _FoodAnalyzeViewState();
}

class _FoodAnalyzeViewState extends State<FoodAnalyzeView> {
  final ApiService _apiService = ApiService();
  final ImagePicker _picker = ImagePicker();

  File? _imageFile;
  bool _isAnalyzing = false;
  bool _isSaving = false;
  FoodAnalysisResult? _result;

  // 拍照或選取照片的邏輯
  Future<void> _onPickImage(ImageSource source) async {
    final XFile? pickedFile = await _picker.pickImage(
      source: source,
      maxWidth: 1024, // 限制上傳大小，節省頻寬與 AI 處理時間
    );

    if (pickedFile != null) {
      setState(() {
        _imageFile = File(pickedFile.path);
        _isAnalyzing = true;
        _result = null; // 清除前一次的結果
      });

      // 呼叫 Service
      final jsonResponse = await _apiService.analyzeFoodImage(_imageFile!);

      setState(() {
        _isAnalyzing = false;
        if (jsonResponse != null) {
          _result = FoodAnalysisResult.fromJson(jsonResponse);
        }
      });
    }
  }

  // 儲存記錄到後端
  Future<void> _saveLog() async {
    if (_result == null) return;

    setState(() {
      _isSaving = true;
    });

    // 假設使用者 ID 為 "user_123"，實際應從登入狀態取得
    final success = await _apiService.saveConsumptionLog(
      user_id: "user_123",
      result: _result!,
      amount: 1.0, // 預設份量為 1.0
    );

    setState(() {
      _isSaving = false;
    });

    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              Icon(Icons.check_circle, color: Colors.white),
              SizedBox(width: 8),
              Text('✅ 記錄已成功儲存！'),
            ],
          ),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 2),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              Icon(Icons.error, color: Colors.white),
              SizedBox(width: 8),
              Text('❌ 儲存失敗，請稍後再試'),
            ],
          ),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AI 曲線助理'),
        backgroundColor: Colors.green[50],
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const HistoryView()),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // 圖片顯示區
            Container(
              height: 300,
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.grey[200],
                borderRadius: BorderRadius.circular(15),
              ),
              child: _imageFile != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(15),
                      child: Image.file(_imageFile!, fit: BoxFit.cover),
                    )
                  : const Icon(Icons.add_a_photo, size: 80, color: Colors.grey),
            ),
            const SizedBox(height: 20),

            // AI 分析結果卡片
            if (_isAnalyzing)
              const CircularProgressIndicator()
            else if (_result != null)
              _buildResultCard()
            else
              const Text("拍張照，讓 AI 幫你精準計算熱量"),

            const SizedBox(height: 40),

            // 操作按鈕
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildActionButton(Icons.camera_alt, "拍照", ImageSource.camera),
                _buildActionButton(
                  Icons.photo_library,
                  "相簿",
                  ImageSource.gallery,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultCard() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(
              _result!.foodName,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const Divider(),
            const SizedBox(height: 8),
            const Text(
              "熱量:",
              style: TextStyle(
                color: Colors.green,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              "${_result!.rawCalories} kcal",
              style: const TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: Colors.green,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              _result!.suggestedReply,
              textAlign: TextAlign.center,
              style: const TextStyle(fontStyle: FontStyle.italic),
            ),
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 8),
            // 儲存記錄按鈕
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isSaving ? null : _saveLog,
                icon: _isSaving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.save),
                label: Text(_isSaving ? '儲存中...' : '儲存到我的記錄'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton(IconData icon, String label, ImageSource source) {
    return ElevatedButton.icon(
      onPressed: () => _onPickImage(source),
      icon: Icon(icon),
      label: Text(label),
      style: ElevatedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      ),
    );
  }
}
