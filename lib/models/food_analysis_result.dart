class FoodAnalysisResult {
  final String foodName;
  final double rawCalories;
  final double adjustedCalories;
  final String suggestedReply;
  final double protein; // 新增蛋白質欄位
  final double? carbs; // 碳水化合物 (可選)
  final double? fats; // 脂肪 (可選)

  FoodAnalysisResult({
    required this.foodName,
    required this.rawCalories,
    required this.adjustedCalories,
    required this.suggestedReply,
    required this.protein, // 新增蛋白質
    this.carbs,
    this.fats,
  });

  // 從 JSON 轉化為物件的工廠方法
  factory FoodAnalysisResult.fromJson(Map<String, dynamic> json) {
    return FoodAnalysisResult(
      foodName: json['food_name'] ?? "未知食物",
      rawCalories: (json['raw_calories'] as num?)?.toDouble() ?? 0.0,
      adjustedCalories: (json['adjusted_calories'] as num?)?.toDouble() ?? 0.0,
      suggestedReply: json['suggested_reply'] ?? "",
      protein: (json['protein'] as num?)?.toDouble() ?? 0.0, // 新增蛋白質解析
      carbs: (json['carbs'] as num?)?.toDouble(),
      fats: (json['fats'] as num?)?.toDouble(),
    );
  }

  // 轉換成 JSON 以便傳回給後端儲存
  Map<String, dynamic> toJson() {
    return {
      'food_name': foodName,
      'raw_calories': rawCalories,
      'protein': protein,
      if (carbs != null) 'carbs': carbs,
      if (fats != null) 'fats': fats,
    };
  }
}
