import 'package:flutter/material.dart';
import '../../services/api_service.dart';

class HistoryView extends StatefulWidget {
  const HistoryView({super.key});

  @override
  // 將 State 改為公開的 HistoryViewState (移除底線)
  HistoryViewState createState() => HistoryViewState();
}

// 移除底線，讓外部可以存取這個類別
class HistoryViewState extends State<HistoryView> {
  final ApiService _apiService = ApiService();
  late Future<List<dynamic>> _dataFuture;

  @override
  void initState() {
    super.initState();
    refreshData(); // 使用公開方法
  }

  // 開放給外部呼叫的刷新方法 (移除底線)
  void refreshData() {
    print("🔄 執行重新整理...");
    setState(() {
      // 確保每次呼叫都會重新執行 API 請求
      _dataFuture = Future.wait([
        _apiService.getStats(),
        _apiService.getHistory(),
      ]);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("數據儀表板"),
        actions: [
          // 手動刷新按鈕
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: refreshData, // 使用公開方法
            tooltip: "刷新數據",
          ),
        ],
      ),
      body: RefreshIndicator(
        // 下拉刷新
        onRefresh: () async {
          refreshData();
          // 等待新數據載入
          await _dataFuture;
        },
        child: FutureBuilder<List<dynamic>>(
          // 使用 _dataFuture 而不是直接呼叫 API
          future: _dataFuture,
          builder: (context, snapshot) {
            // 1. 等待中狀態
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            // 2. 檢查是否有錯誤
            if (snapshot.hasError) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 48,
                      color: Colors.red,
                    ),
                    const SizedBox(height: 16),
                    Text("加載失敗: ${snapshot.error}"),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: refreshData,
                      child: const Text("重試"),
                    ),
                  ],
                ),
              );
            }

            // 3. 檢查是否沒有數據
            if (!snapshot.hasData || snapshot.data == null) {
              return const Center(child: Text("尚無數據"));
            }

            // 4. 安全地提取數據
            final stats = snapshot.data![0] as Map<String, dynamic>?;
            final logs = snapshot.data![1] as List<dynamic>? ?? [];

            // 5. 顯示數據 - 使用 CustomScrollView 確保滾動正常
            return CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(), // 確保下拉刷新始終可用
              slivers: [
                // 頂部統計區域
                SliverToBoxAdapter(child: _buildHeaderStats(stats)),
                // 列表內容
                logs.isEmpty
                    ? SliverFillRemaining(
                        child: const Center(child: Text("尚未有飲食紀錄，去拍一張照片吧！")),
                      )
                    : SliverList(
                        delegate: SliverChildBuilderDelegate((context, index) {
                          final item = logs[index];
                          return _buildHistoryCard(item);
                        }, childCount: logs.length),
                      ),
              ],
            );
          },
        ),
      ), // RefreshIndicator 結尾
    );
  }

  // 建立歷史記錄卡片
  Widget _buildHistoryCard(Map<String, dynamic> item) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: ListTile(
        leading: item['image_url'] != null
            ? ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  item['image_url'],
                  width: 50,
                  height: 50,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return const Icon(Icons.restaurant, color: Colors.orange);
                  },
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return const SizedBox(
                      width: 50,
                      height: 50,
                      child: Center(
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    );
                  },
                ),
              )
            : const Icon(Icons.restaurant, color: Colors.orange),
        title: Text(item['food_name'] ?? "未知食物"),
        subtitle: Text(
          "熱量: ${_getCalories(item)} kcal | 蛋白質: ${_getProtein(item)} g",
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.edit_outlined, color: Colors.blue),
              onPressed: () => _showEditDialog(item),
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.red),
              onPressed: () => _confirmDelete(item['_id']),
            ),
          ],
        ),
      ),
    );
  }

  // 刪除確認對話框
  void _confirmDelete(String id) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("刪除紀錄"),
        content: const Text("確定要刪除這筆分析嗎？"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("取消"),
          ),
          TextButton(
            onPressed: () async {
              // 呼叫後端 DELETE API
              final success = await _apiService.deleteAnalysis(id);
              Navigator.pop(context);
              if (success) {
                setState(() {}); // 重新整理頁面
              }
            },
            child: const Text("確定", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  // 編輯對話框
  void _showEditDialog(Map<String, dynamic> item) {
    // 使用輔助方法獲取正確的數值
    final initialCalories = _getCalories(item);
    final initialProtein = _getProtein(item);

    final nameController = TextEditingController(text: item['food_name'] ?? '');
    final calController = TextEditingController(
      text: initialCalories.toString(),
    );
    final proteinController = TextEditingController(
      text: initialProtein.toString(),
    );

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("修正紀錄"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: "食物名稱"),
            ),
            TextField(
              controller: calController,
              decoration: const InputDecoration(labelText: "熱量 (kcal)"),
              keyboardType: TextInputType.number,
            ),
            TextField(
              controller: proteinController,
              decoration: const InputDecoration(labelText: "蛋白質 (g)"),
              keyboardType: TextInputType.number,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("取消"),
          ),
          ElevatedButton(
            onPressed: () async {
              // 確保傳回去的型態是正確的
              final success = await _apiService.updateAnalysis(
                item['_id'],
                nameController.text,
                double.tryParse(calController.text) ?? 0.0,
                double.tryParse(proteinController.text) ?? 0.0,
              );
              if (success) {
                Navigator.pop(context);
                refreshData(); // 使用 refreshData 確保刷新
              }
            },
            child: const Text("儲存"),
          ),
        ],
      ),
    );
  }

  // 建立統計卡片
  Widget _buildHeaderStats(Map<String, dynamic>? stats) {
    if (stats == null) return const SizedBox.shrink();

    // 使用 num 再轉 double 是最安全的做法，能同時處理 int 和 double
    final totalCount = stats['total_analyses'] ?? 0;
    final double totalCals =
        (stats['total_calories'] as num?)?.toDouble() ?? 0.0;
    final double totalProtein =
        (stats['total_protein'] as num?)?.toDouble() ?? 0.0;

    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.green.shade400, Colors.green.shade700],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 10,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStatItem("總次數", "$totalCount", Icons.history),
          _buildStatItem(
            "總熱量",
            "${totalCals.toInt()} kcal",
            Icons.local_fire_department,
          ),
          _buildStatItem(
            "蛋白質",
            "${totalProtein.toInt()} g",
            Icons.fitness_center,
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Colors.white70, size: 28),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 12),
        ),
      ],
    );
  }

  // 安全取得熱量值的輔助方法
  int _getCalories(Map<String, dynamic> item) {
    // 優先使用 calories
    final cal = item['calories'];

    if (cal != null) {
      if (cal is num) return cal.toInt();
      if (cal is String) return int.tryParse(cal) ?? 0;
    }

    return 0;
  }

  // 安全取得蛋白質值的輔助方法
  int _getProtein(Map<String, dynamic> item) {
    final protein = item['protein'];

    if (protein == null) return 0;
    if (protein is num) return protein.toInt();
    if (protein is String) return int.tryParse(protein) ?? 0;

    return 0;
  }
}
