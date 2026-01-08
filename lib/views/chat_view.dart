import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import '../services/api_service.dart'; // 新增：導入 ApiService

class ChatMessage {
  final String text;
  final bool isUser;
  final DateTime time;
  final File? image;
  final Map<String, dynamic>? rawAiData; // 新增：儲存 AI 的原始 JSON
  bool isSaved; // 新增：標記是否已儲存

  ChatMessage({
    required this.text,
    required this.isUser,
    required this.time,
    this.image,
    this.rawAiData,
    this.isSaved = false,
  });
}

class ChatView extends StatefulWidget {
  @override
  _ChatViewState createState() => _ChatViewState();
}

class _ChatViewState extends State<ChatView> {
  final List<ChatMessage> _messages = [];
  final TextEditingController _controller = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  final ApiService _apiService = ApiService(); // 新增：ApiService 實例
  File? _selectedImage;

  // 根據平台獲取正確的 API URL
  String get analyzeUrl {
    // Android 模擬器使用 10.0.2.2
    // iOS 模擬器使用 localhost
    if (Platform.isAndroid) {
      return 'http://10.0.2.2:8000/ai/assistant/analyze';
    } else {
      return 'http://localhost:8000/ai/assistant/analyze';
    }
  }

  // 選擇圖片 (相簿)
  Future<void> _pickImage() async {
    final XFile? image = await _picker.pickImage(
      source: ImageSource.gallery,
    ); // 改為 gallery
    if (image != null) {
      setState(() {
        _selectedImage = File(image.path);
      });
    }
  }

  // 同步發送圖片與文字
  Future<void> _handleSend() async {
    final String text = _controller.text;
    final File? image = _selectedImage;

    if (text.isEmpty && image == null) return;

    // 1. 立即在 UI 顯示使用者發送的內容
    setState(() {
      _messages.insert(
        0,
        ChatMessage(
          text: text,
          isUser: true,
          time: DateTime.now(),
          image: image,
        ),
      );
      _selectedImage = null;
      _controller.clear();
    });

    // 2. 建立 MultipartRequest (改用 analyze 接口)
    try {
      var request = http.MultipartRequest(
        'POST',
        Uri.parse(analyzeUrl), // 使用分析接口，不自動儲存
      );

      request.fields['user_id'] = 'user_001';
      request.fields['text'] = text;

      if (image != null) {
        request.files.add(
          await http.MultipartFile.fromPath('file', image.path),
        );
      }

      // 3. 發送並處理回傳
      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        print("分析成功: ${response.body}");

        // 解析 JSON 回應
        var data = json.decode(response.body);

        setState(() {
          // 顯示 AI 回覆，並保存原始數據供後續儲存使用
          _messages.insert(
            0,
            ChatMessage(
              text: data['reply'],
              isUser: false,
              time: DateTime.now(),
              rawAiData: data['raw_data'], // 保存原始 AI 數據
              isSaved: false, // 初始狀態為未儲存
            ),
          );
        });
      } else {
        print("錯誤代碼: ${response.statusCode}, 內容: ${response.body}");
        setState(() {
          _messages.insert(
            0,
            ChatMessage(
              text: "❌ 傳送失敗: ${response.statusCode}\n內容: ${response.body}",
              isUser: false,
              time: DateTime.now(),
            ),
          );
        });
      }
    } catch (e) {
      print("發送異常: $e");
      setState(() {
        _messages.insert(
          0,
          ChatMessage(text: "❌ 網路錯誤: $e", isUser: false, time: DateTime.now()),
        );
      });
    }
  }

  // 處理確認儲存
  Future<void> _handleConfirmSave(ChatMessage msg) async {
    if (msg.rawAiData == null) return;

    try {
      // 使用 ApiService 發送數據到後端
      // 確保傳送給後端的 aiData 裡面的 diet_data 包含 protein
      final success = await _apiService.confirmSave('user_001', msg.rawAiData!);

      if (success) {
        print("儲存成功");
        setState(() {
          // 更新訊息的儲存狀態
          msg.isSaved = true;
        });

        // 顯示成功提示
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('✅ 已成功存入資料庫'),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 2),
            ),
          );
        }
      } else {
        print("儲存失敗");

        // 顯示失敗提示
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('❌ 儲存失敗'),
              backgroundColor: Colors.red,
              duration: Duration(seconds: 3),
            ),
          );
        }
      }
    } catch (e) {
      print("儲存異常: $e");

      // 顯示錯誤提示
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ 網路錯誤: $e'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 3),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("曲線管理助手")),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              reverse: true, // 讓最新的訊息在最下面
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final msg = _messages[index];
                return _buildChatBubble(msg);
              },
            ),
          ),
          if (_selectedImage != null) _buildImagePreview(), // 圖片預覽區
          _buildInputBar(),
        ],
      ),
    );
  }

  // 圖片預覽小視窗
  Widget _buildImagePreview() {
    return Container(
      padding: EdgeInsets.all(8),
      height: 100,
      color: Colors.grey[100],
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.file(_selectedImage!, fit: BoxFit.cover),
          ),
          Positioned(
            right: 0,
            top: 0,
            child: IconButton(
              icon: Icon(Icons.cancel, color: Colors.red),
              onPressed: () => setState(() => _selectedImage = null),
            ),
          ),
        ],
      ),
    );
  }

  // 對話氣泡,增加圖片顯示邏輯
  Widget _buildChatBubble(ChatMessage msg) {
    return Container(
      alignment: msg.isUser ? Alignment.centerRight : Alignment.centerLeft,
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: msg.isUser
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        children: [
          if (msg.image != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.file(msg.image!, width: 200),
            ),
          if (msg.text.isNotEmpty)
            Container(
              margin: EdgeInsets.only(top: msg.image != null ? 4 : 0),
              padding: EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: msg.isUser ? Colors.blue[100] : Colors.grey[200],
                borderRadius: BorderRadius.circular(15),
              ),
              child: Text(msg.text),
            ),
          // 如果是 AI 訊息且有原始數據且未儲存,顯示儲存按鈕
          if (!msg.isUser && msg.rawAiData != null && !msg.isSaved)
            Padding(
              padding: EdgeInsets.only(top: 8),
              child: ElevatedButton.icon(
                onPressed: () => _handleConfirmSave(msg),
                icon: Icon(Icons.save, size: 16),
                label: Text("確認儲存"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                ),
              ),
            ),
          // 如果已儲存,顯示已儲存標記
          if (!msg.isUser && msg.isSaved)
            Padding(
              padding: EdgeInsets.only(top: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.check_circle, size: 14, color: Colors.green),
                  SizedBox(width: 4),
                  Text(
                    "已儲存",
                    style: TextStyle(fontSize: 12, color: Colors.green),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildInputBar() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 4)],
      ),
      child: Row(
        children: [
          IconButton(
            icon: Icon(Icons.camera_alt, color: Colors.blue),
            onPressed: _pickImage,
          ),
          Expanded(
            child: TextField(
              controller: _controller,
              decoration: InputDecoration(
                hintText: "補充資訊或輸入指令...",
                border: InputBorder.none,
              ),
            ),
          ),
          IconButton(
            icon: Icon(Icons.send, color: Colors.blue),
            onPressed: _handleSend,
          ),
        ],
      ),
    );
  }
}
