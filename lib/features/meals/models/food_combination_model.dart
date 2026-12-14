class ComboFoodItem {
  final String id;
  final String name;
  final String quantity; // e.g. "2", "50", "1"
  final String unit; // "piece", "grams", "katori", "bowl", "cup", "small bowl", "no"
  final String? size; // "Small", "Medium", "Large"
  final String foodType; // 'tiffin', 'rice', 'chutney', 'protein', 'drink'
  final bool isAddOn; // for "(Add) Eggs - 1 no"
  final bool isChecked;
  final int calories;
  final double proteinGrams;
  final double carbsGrams;
  final double fatsGrams;
  final double fibreGrams;
  final double ironMg;
  final double calciumMg;
  final double vitaminCMg;
  final double potassiumMg;
  final double folateMcg;
  final String? foodId;
  final String? imageUrl;

  const ComboFoodItem({
    required this.id,
    required this.name,
    required this.quantity,
    required this.unit,
    this.size,
    this.foodType = 'tiffin',
    this.isAddOn = false,
    this.isChecked = true,
    this.calories = 0,
    this.proteinGrams = 0.0,
    this.carbsGrams = 0.0,
    this.fatsGrams = 0.0,
    this.fibreGrams = 0.0,
    this.ironMg = 0.0,
    this.calciumMg = 0.0,
    this.vitaminCMg = 0.0,
    this.potassiumMg = 0.0,
    this.folateMcg = 0.0,
    this.foodId,
    this.imageUrl,
  });

  String get displayText {
    final buffer = StringBuffer(name);
    if (quantity.isNotEmpty) {
      buffer.write(' - $quantity');
      if (unit.isNotEmpty && unit != 'no') {
        buffer.write(' $unit');
      }
    }
    if (size != null && size!.isNotEmpty) {
      buffer.write(' ($size)');
    }
    return buffer.toString();
  }

  ComboFoodItem copyWith({
    String? id,
    String? name,
    String? quantity,
    String? unit,
    String? size,
    String? foodType,
    bool? isAddOn,
    bool? isChecked,
    int? calories,
    double? proteinGrams,
    double? carbsGrams,
    double? fatsGrams,
    double? fibreGrams,
    double? ironMg,
    double? calciumMg,
    double? vitaminCMg,
    double? potassiumMg,
    double? folateMcg,
    String? foodId,
    String? imageUrl,
  }) {
    return ComboFoodItem(
      id: id ?? this.id,
      name: name ?? this.name,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      size: size ?? this.size,
      foodType: foodType ?? this.foodType,
      isAddOn: isAddOn ?? this.isAddOn,
      isChecked: isChecked ?? this.isChecked,
      calories: calories ?? this.calories,
      proteinGrams: proteinGrams ?? this.proteinGrams,
      carbsGrams: carbsGrams ?? this.carbsGrams,
      fatsGrams: fatsGrams ?? this.fatsGrams,
      fibreGrams: fibreGrams ?? this.fibreGrams,
      ironMg: ironMg ?? this.ironMg,
      calciumMg: calciumMg ?? this.calciumMg,
      vitaminCMg: vitaminCMg ?? this.vitaminCMg,
      potassiumMg: potassiumMg ?? this.potassiumMg,
      folateMcg: folateMcg ?? this.folateMcg,
      foodId: foodId ?? this.foodId,
      imageUrl: imageUrl ?? this.imageUrl,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'quantity': quantity,
      'unit': unit,
      'size': size,
      'foodType': foodType,
      'isAddOn': isAddOn,
      'isChecked': isChecked,
      'calories': calories,
      'proteinGrams': proteinGrams,
      if (carbsGrams > 0) 'carbsGrams': carbsGrams,
      if (fatsGrams > 0) 'fatsGrams': fatsGrams,
      if (fibreGrams > 0) 'fibreGrams': fibreGrams,
      if (ironMg > 0) 'ironMg': ironMg,
      if (calciumMg > 0) 'calciumMg': calciumMg,
      if (vitaminCMg > 0) 'vitaminCMg': vitaminCMg,
      if (potassiumMg > 0) 'potassiumMg': potassiumMg,
      if (folateMcg > 0) 'folateMcg': folateMcg,
      if (foodId != null && foodId!.isNotEmpty) 'foodId': foodId,
      if (imageUrl != null && imageUrl!.isNotEmpty) 'imageUrl': imageUrl,
    };
  }

  factory ComboFoodItem.fromMap(Map<String, dynamic> map) {
    return ComboFoodItem(
      id: map['id'] as String? ?? '',
      name: map['name'] as String? ?? '',
      quantity: map['quantity'] as String? ?? '',
      unit: map['unit'] as String? ?? 'piece',
      size: map['size'] as String?,
      foodType: map['foodType'] as String? ?? 'tiffin',
      isAddOn: map['isAddOn'] as bool? ?? false,
      isChecked: map['isChecked'] as bool? ?? true,
      calories: (map['calories'] as num?)?.toInt() ?? 0,
      proteinGrams: (map['proteinGrams'] as num?)?.toDouble() ?? 0.0,
      carbsGrams: (map['carbsGrams'] as num?)?.toDouble() ?? 0.0,
      fatsGrams: (map['fatsGrams'] as num?)?.toDouble() ?? 0.0,
      fibreGrams: (map['fibreGrams'] as num?)?.toDouble() ?? 0.0,
      ironMg: (map['ironMg'] as num?)?.toDouble() ?? 0.0,
      calciumMg: (map['calciumMg'] as num?)?.toDouble() ?? 0.0,
      vitaminCMg: (map['vitaminCMg'] as num?)?.toDouble() ?? 0.0,
      potassiumMg: (map['potassiumMg'] as num?)?.toDouble() ?? 0.0,
      folateMcg: (map['folateMcg'] as num?)?.toDouble() ?? 0.0,
      foodId: map['foodId'] as String?,
      imageUrl: map['imageUrl'] as String?,
    );
  }
}

class ComboNutrientTotal {
  final int totalCalories;
  final double totalProtein;
  final double totalCarbs;
  final double totalFats;
  final double totalFiber;
  final double totalIronMg;
  final double totalCalciumMg;
  final double totalVitaminCMg;
  final double totalPotassiumMg;
  final double totalFolateMcg;
  final int selectedCount;
  final int totalCount;

  const ComboNutrientTotal({
    required this.totalCalories,
    required this.totalProtein,
    this.totalCarbs = 0.0,
    this.totalFats = 0.0,
    this.totalFiber = 0.0,
    this.totalIronMg = 0.0,
    this.totalCalciumMg = 0.0,
    this.totalVitaminCMg = 0.0,
    this.totalPotassiumMg = 0.0,
    this.totalFolateMcg = 0.0,
    required this.selectedCount,
    required this.totalCount,
  });

  bool get isAllSelected => selectedCount == totalCount && totalCount > 0;
  bool get isNoneSelected => selectedCount == 0;
  bool get isPartialSelected => selectedCount > 0 && selectedCount < totalCount;
}

class FoodCombinationModel {
  final String id;
  final int comboNumber; // 1 to 5
  final String category; // 'breakfast', 'lunch', 'dinner', 'pre_workout', 'bed_time', 'others'
  final String title;
  final String portion;
  final int calories;
  final double proteinGrams;
  final double carbsGrams;
  final double fatsGrams;
  final double fibreGrams;
  final List<ComboFoodItem> itemDetails;
  final String clinicalTip;
  final String imageAsset;
  final List<String> tags;

  const FoodCombinationModel({
    required this.id,
    required this.comboNumber,
    required this.category,
    required this.title,
    required this.portion,
    required this.calories,
    required this.proteinGrams,
    required this.carbsGrams,
    required this.fatsGrams,
    required this.fibreGrams,
    required this.itemDetails,
    required this.clinicalTip,
    required this.imageAsset,
    required this.tags,
  });

  // Backwards compatibility accessor returning strings
  List<String> get items => itemDetails.map((i) => i.displayText).toList();

  /// Calculate real-time dynamic nutrients for checked items without inflating
  /// totals when an item has verified 0 kcal (e.g., water/herbal infusion).
  ComboNutrientTotal calculateNutrients({
    required Set<String> unselectedItemIds,
    List<ComboFoodItem> customItems = const [],
  }) {
    final allItems = [...itemDetails, ...customItems];
    int cal = 0;
    double pro = 0.0;
    double carbs = 0.0;
    double fats = 0.0;
    double fiber = 0.0;
    double ironMg = 0.0;
    double calciumMg = 0.0;
    double vitaminCMg = 0.0;
    double potassiumMg = 0.0;
    double folateMcg = 0.0;
    int selected = 0;

    final anyExplicitCal = itemDetails.any((i) => i.calories > 0);
    final anyExplicitPro = itemDetails.any((i) => i.proteinGrams > 0);
    final anyExplicitCarbs = itemDetails.any((i) => i.carbsGrams > 0);
    final anyExplicitFats = itemDetails.any((i) => i.fatsGrams > 0);
    final anyExplicitFiber = itemDetails.any((i) => i.fibreGrams > 0);
    final defaultItemCal = !anyExplicitCal && itemDetails.isNotEmpty
        ? (calories / itemDetails.length).round()
        : 0;
    final defaultItemPro = !anyExplicitPro && itemDetails.isNotEmpty
        ? (proteinGrams / itemDetails.length)
        : 0.0;
    final defaultItemCarbs = !anyExplicitCarbs && itemDetails.isNotEmpty
        ? (carbsGrams / itemDetails.length)
        : 0.0;
    final defaultItemFats = !anyExplicitFats && itemDetails.isNotEmpty
        ? (fatsGrams / itemDetails.length)
        : 0.0;
    final defaultItemFiber = !anyExplicitFiber && itemDetails.isNotEmpty
        ? (fibreGrams / itemDetails.length)
        : 0.0;

    for (final item in allItems) {
      if (!unselectedItemIds.contains(item.id)) {
        final useFallback = !item.isAddOn;
        cal += (item.calories > 0 || anyExplicitCal || !useFallback)
            ? item.calories
            : defaultItemCal;
        pro += (item.proteinGrams > 0 || anyExplicitPro || !useFallback)
            ? item.proteinGrams
            : defaultItemPro;
        carbs += (item.carbsGrams > 0 || anyExplicitCarbs || !useFallback)
            ? item.carbsGrams
            : defaultItemCarbs;
        fats += (item.fatsGrams > 0 || anyExplicitFats || !useFallback)
            ? item.fatsGrams
            : defaultItemFats;
        fiber += (item.fibreGrams > 0 || anyExplicitFiber || !useFallback)
            ? item.fibreGrams
            : defaultItemFiber;
        ironMg += item.ironMg;
        calciumMg += item.calciumMg;
        vitaminCMg += item.vitaminCMg;
        potassiumMg += item.potassiumMg;
        folateMcg += item.folateMcg;
        selected++;
      }
    }

    return ComboNutrientTotal(
      totalCalories: cal,
      totalProtein: pro,
      totalCarbs: carbs,
      totalFats: fats,
      totalFiber: fiber,
      totalIronMg: ironMg,
      totalCalciumMg: calciumMg,
      totalVitaminCMg: vitaminCMg,
      totalPotassiumMg: potassiumMg,
      totalFolateMcg: folateMcg,
      selectedCount: selected,
      totalCount: allItems.length,
    );
  }

  FoodCombinationModel copyWith({
    String? id,
    int? comboNumber,
    String? category,
    String? title,
    String? portion,
    int? calories,
    double? proteinGrams,
    double? carbsGrams,
    double? fatsGrams,
    double? fibreGrams,
    List<ComboFoodItem>? itemDetails,
    String? clinicalTip,
    String? imageAsset,
    List<String>? tags,
  }) {
    return FoodCombinationModel(
      id: id ?? this.id,
      comboNumber: comboNumber ?? this.comboNumber,
      category: category ?? this.category,
      title: title ?? this.title,
      portion: portion ?? this.portion,
      calories: calories ?? this.calories,
      proteinGrams: proteinGrams ?? this.proteinGrams,
      carbsGrams: carbsGrams ?? this.carbsGrams,
      fatsGrams: fatsGrams ?? this.fatsGrams,
      fibreGrams: fibreGrams ?? this.fibreGrams,
      itemDetails: itemDetails ?? this.itemDetails,
      clinicalTip: clinicalTip ?? this.clinicalTip,
      imageAsset: imageAsset ?? this.imageAsset,
      tags: tags ?? this.tags,
    );
  }

  factory FoodCombinationModel.fromMap(Map<String, dynamic> map) {
    List<ComboFoodItem> parsedItems = [];
    if (map['itemDetails'] is List) {
      parsedItems = (map['itemDetails'] as List)
          .map((e) => ComboFoodItem.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList();
    } else if (map['items'] is List) {
      parsedItems = (map['items'] as List)
          .map((e) => ComboFoodItem(
                id: e.toString().toLowerCase().replaceAll(' ', '_'),
                name: e.toString(),
                quantity: '',
                unit: '',
              ))
          .toList();
    }

    return FoodCombinationModel(
      id: map['id'] as String? ?? '',
      comboNumber: (map['comboNumber'] as num?)?.toInt() ?? 1,
      category: map['category'] as String? ?? 'breakfast',
      title: map['title'] as String? ?? '',
      portion: map['portion'] as String? ?? '',
      calories: (map['calories'] as num?)?.toInt() ?? 0,
      proteinGrams: (map['proteinGrams'] as num?)?.toDouble() ?? 0.0,
      carbsGrams: (map['carbsGrams'] as num?)?.toDouble() ?? 0.0,
      fatsGrams: (map['fatsGrams'] as num?)?.toDouble() ?? 0.0,
      fibreGrams: (map['fibreGrams'] as num?)?.toDouble() ?? 0.0,
      itemDetails: parsedItems,
      clinicalTip: map['clinicalTip'] as String? ?? '',
      imageAsset: map['imageAsset'] as String? ?? 'assets/images/rice_dal.jpg',
      tags: (map['tags'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'comboNumber': comboNumber,
      'category': category,
      'title': title,
      'portion': portion,
      'calories': calories,
      'proteinGrams': proteinGrams,
      'carbsGrams': carbsGrams,
      'fatsGrams': fatsGrams,
      'fibreGrams': fibreGrams,
      'itemDetails': itemDetails.map((i) => i.toMap()).toList(),
      'items': items,
      'clinicalTip': clinicalTip,
      'imageAsset': imageAsset,
      'tags': tags,
    };
  }
}
