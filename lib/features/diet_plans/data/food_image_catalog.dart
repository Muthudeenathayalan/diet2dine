/// Controlled, verified food image entry bundled inside the application.
class FoodLibraryImageOption {
  final String id;
  final String label;
  final String assetPath;

  const FoodLibraryImageOption({
    required this.id,
    required this.label,
    required this.assetPath,
  });
}

/// Centralized deterministic food-to-image catalog mapped by stable `foodId` first,
/// explicit `imageUrl` second, and controlled culinary match only when unmapped.
/// Never invents remote URLs.
class FoodImageCatalog {
  static const String idli = 'assets/images/idli.jpg';
  static const String sambar = 'assets/images/foods/sambar.jpg';
  static const String coconutChutney = 'assets/images/foods/coconut_chutney.jpg';
  static const String dosa = 'assets/images/foods/dosa.jpg';
  static const String riceDal = 'assets/images/rice_dal.jpg';
  static const String chapati = 'assets/images/chapati.jpg';
  static const String oatsPoha = 'assets/images/foods/oats_poha.jpg';
  static const String boiledEgg = 'assets/images/foods/boiled_egg.jpg';
  static const String milkCurd = 'assets/images/foods/milk_curd.jpg';
  static const String almondsNuts = 'assets/images/foods/almonds_nuts.jpg';
  static const String vegSalad = 'assets/images/foods/veg_salad.jpg';
  static const String khichdi = 'assets/images/foods/khichdi.jpg';

  static const List<FoodLibraryImageOption> libraryOptions = [
    FoodLibraryImageOption(id: 'idli', label: 'Steamed Idli', assetPath: idli),
    FoodLibraryImageOption(id: 'sambar', label: 'Sambar Bowl', assetPath: sambar),
    FoodLibraryImageOption(
        id: 'coconut_chutney', label: 'Coconut Chutney', assetPath: coconutChutney),
    FoodLibraryImageOption(id: 'dosa', label: 'Dosa / Pesarattu', assetPath: dosa),
    FoodLibraryImageOption(id: 'rice_dal', label: 'Rice & Dal', assetPath: riceDal),
    FoodLibraryImageOption(id: 'chapati', label: 'Chapati / Roti', assetPath: chapati),
    FoodLibraryImageOption(id: 'oats_poha', label: 'Oats / Poha', assetPath: oatsPoha),
    FoodLibraryImageOption(id: 'boiled_egg', label: 'Boiled Eggs', assetPath: boiledEgg),
    FoodLibraryImageOption(id: 'milk_curd', label: 'Milk / Curd', assetPath: milkCurd),
    FoodLibraryImageOption(
        id: 'almonds_nuts', label: 'Almonds & Seeds', assetPath: almondsNuts),
    FoodLibraryImageOption(
        id: 'veg_salad', label: 'Greens & Salad', assetPath: vegSalad),
    FoodLibraryImageOption(
        id: 'khichdi', label: 'Khichdi & Chaas', assetPath: khichdi),
  ];

  /// Deterministic mapping keyed by canonical `foodId`.
  static const Map<String, String> _byFoodId = {
    'std_idli': idli,
    'food_idli': idli,
    'std_sambar': sambar,
    'food_sambar': sambar,
    'sambar': sambar,
    'std_chutney': coconutChutney,
    'food_chutney': coconutChutney,
    'coconut_chutney': coconutChutney,
    'beetroot_chutney': coconutChutney,
    'carrot_chutney': coconutChutney,
    'cholesterol_cutting_chutney': coconutChutney,
    'coriander_pudina_chutney': coconutChutney,
    'mint_coriander_chutney': coconutChutney,
    'tomato_chutney': coconutChutney,
    'std_pesarattu': dosa,
    'std_dosa': dosa,
    'food_dosa': dosa,
    'std_oats': oatsPoha,
    'food_oats': oatsPoha,
    'std_poha': oatsPoha,
    'std_bread': chapati,
    'std_almonds': almondsNuts,
    'food_almonds': almondsNuts,
    'std_egg': boiledEgg,
    'food_egg': boiledEgg,
    'std_curd': milkCurd,
    'std_chaas': milkCurd,
    'std_milk': milkCurd,
    'food_milk': milkCurd,
    'std_brown_rice': riceDal,
    'std_red_rice': riceDal,
    'food_rice': riceDal,
    'std_dal': riceDal,
    'std_rasam': sambar,
    'std_poriyal': vegSalad,
    'std_salad': vegSalad,
    'std_greens': vegSalad,
    'std_sabzi': vegSalad,
    'std_vegetable_soup': vegSalad,
    'std_paneer': khichdi,
    'std_chicken': boiledEgg,
    'std_roti': chapati,
    'std_chapati': chapati,
    'food_chapati': chapati,
    'std_khichdi': khichdi,
    'std_quinoa': riceDal,
    'std_ragi_dosa': dosa,
    'std_ragi_roti': chapati,
    'std_sprouts': vegSalad,
    'std_upma': oatsPoha,
    'choco_nuts_banana_smoothie': milkCurd,
    'white_pumpkin_ash_gourd_smoothie': vegSalad,
    'detox_water': vegSalad,
    'ginger_ajwain_detox_water': vegSalad,
    'ginger_jeera_detox_water': vegSalad,
    'pumpkin_pasta': khichdi,
    'peas_paneer_pulao': khichdi,
    'soya_biriyani': khichdi,
    'paneer_salad_with_mint_sauce': vegSalad,
    'tofu_salad_with_capsicum_dressing': vegSalad,
    'white_chana_salad_with_mint_sauce': vegSalad,
  };

  /// Resolves an image path for a food item cleanly:
  /// 1) Explicit valid `imageUrl` when provided (`assets/...` or `http(s)://...`).
  /// 2) Exact stable `foodId` lookup in `_byFoodId`.
  /// 3) Category / food name culinary mapping when custom IDs exist (never random).
  /// Returns `null` when unavailable so UI renders a crisp food placeholder.
  static String? resolve({
    String? foodId,
    String? explicitImageUrl,
    String? foodName,
    String? category,
  }) {
    final trimmed = explicitImageUrl?.trim() ?? '';
    if (trimmed.isNotEmpty) {
      return trimmed;
    }

    final normId = (foodId ?? '').trim().toLowerCase();
    if (normId.isNotEmpty && _byFoodId.containsKey(normId)) {
      return _byFoodId[normId];
    }

    final text = '${normId}_$foodName'.toLowerCase();
    if (text.contains('idli')) return idli;
    if (text.contains('sambar') || text.contains('rasam')) return sambar;
    if (text.contains('chutney')) return coconutChutney;
    if (text.contains('dosa') ||
        text.contains('pesarattu') ||
        text.contains('adai') ||
        text.contains('uttapam') ||
        text.contains('appam')) {
      return dosa;
    }
    if (text.contains('chapati') ||
        text.contains('roti') ||
        text.contains('phulka') ||
        text.contains('paratha') ||
        text.contains('toast') ||
        text.contains('bread')) {
      return chapati;
    }
    if (text.contains('khichdi') ||
        text.contains('pulao') ||
        text.contains('biriyani') ||
        text.contains('biryani') ||
        text.contains('pongal') ||
        text.contains('paneer')) {
      return khichdi;
    }
    if (text.contains('rice') ||
        text.contains('dal') ||
        text.contains('quinoa') ||
        text.contains('lentil')) {
      return riceDal;
    }
    if (text.contains('oats') || text.contains('poha') || text.contains('upma')) {
      return oatsPoha;
    }
    if (text.contains('egg') ||
        text.contains('omelette') ||
        text.contains('chicken')) {
      return boiledEgg;
    }
    if (text.contains('milk') ||
        text.contains('curd') ||
        text.contains('yogurt') ||
        text.contains('buttermilk') ||
        text.contains('chaas') ||
        text.contains('smoothie')) {
      return milkCurd;
    }
    if (text.contains('almond') ||
        text.contains('walnut') ||
        text.contains('nut') ||
        text.contains('seed')) {
      return almondsNuts;
    }
    if (text.contains('salad') ||
        text.contains('spinach') ||
        text.contains('greens') ||
        text.contains('poriyal') ||
        text.contains('kootu') ||
        text.contains('sabzi') ||
        text.contains('soup') ||
        text.contains('sprout') ||
        text.contains('detox') ||
        text.contains('veg')) {
      return vegSalad;
    }

    final cat = (category ?? '').toLowerCase();
    if (cat.contains('tiffin')) return dosa;
    if (cat.contains('rice')) return riceDal;
    if (cat.contains('salad')) return vegSalad;
    if (cat.contains('chutney')) return coconutChutney;
    return null;
  }
}
