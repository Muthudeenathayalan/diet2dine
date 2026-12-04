import json
import re

json_path = r"c:\Users\Disa V\Desktop\diet2dine\assets\data\d2d_recipes.json"
dart_path = r"c:\Users\Disa V\Desktop\diet2dine\lib\features\diet_plans\data\clinical_recipes_data.dart"

with open(json_path, "r", encoding="utf-8") as f:
    data = json.load(f)

recipes = data["recipes"]

def escape_dart_str(s):
    if not s:
        return '""'
    s = s.replace('\\', '\\\\').replace('$', '\\$').replace("'", "\\'").replace('\n', ' ')
    return f"'{s}'"

def escape_list(l):
    return "[" + ", ".join(escape_dart_str(x) for x in l) + "]"

out = []
out.append("import '../models/clinical_recipe_model.dart';\n")
out.append("/// Comprehensive Clinical Recipe Repository extracted from D2D - Recipes\n")
out.append("class ClinicalRecipesData {\n")
out.append("  static const List<ClinicalRecipeModel> recipes = [\n")

for r in recipes:
    out.append("    ClinicalRecipeModel(\n")
    out.append(f"      id: {escape_dart_str(r['id'])},\n")
    out.append(f"      name: {escape_dart_str(r['name'])},\n")
    out.append(f"      category: {escape_dart_str(r['category'])},\n")
    out.append(f"      subCategory: {escape_dart_str(r['subCategory'])},\n")
    out.append(f"      dietType: {escape_dart_str(r['dietType'])},\n")
    out.append(f"      calories: {r['calories']},\n")
    out.append(f"      protein: {r['protein']},\n")
    out.append(f"      fat: {r['fat']},\n")
    out.append(f"      carbs: {r['carbs']},\n")
    out.append(f"      fiber: {r['fiber']},\n")
    out.append(f"      portion: {escape_dart_str(r['portion'])},\n")
    out.append(f"      mealSlots: {escape_list(r['mealSlots'])},\n")
    out.append(f"      ingredients: {escape_list(r['ingredients'])},\n")
    out.append(f"      preparationSteps: {escape_list(r['preparationSteps'])},\n")
    out.append(f"      tags: {escape_list(r['tags'])},\n")
    out.append("    ),\n")

out.append("  ];\n\n")

# Helpers
out.append("""  /// Filter recipes by meal slot (breakfast, lunch, dinner, pre_workout, bed_time, others)
  static List<ClinicalRecipeModel> getByMealSlot(String slotId) {
    final lower = slotId.toLowerCase();
    return recipes.where((r) => r.mealSlots.contains(lower)).toList();
  }

  /// Get all chutneys and sides
  static List<ClinicalRecipeModel> getSidesAndChutneys() {
    return recipes.where((r) => r.category.toLowerCase().contains('side')).toList();
  }

  /// Search recipes by name, ingredients, or tags
  static List<ClinicalRecipeModel> search(String query) {
    if (query.trim().isEmpty) return recipes;
    final q = query.toLowerCase().trim();
    return recipes.where((r) {
      if (r.name.toLowerCase().contains(q)) return true;
      if (r.category.toLowerCase().contains(q)) return true;
      if (r.subCategory.toLowerCase().contains(q)) return true;
      if (r.tags.any((t) => t.toLowerCase().contains(q))) return true;
      if (r.ingredients.any((i) => i.toLowerCase().contains(q))) return true;
      return false;
    }).toList();
  }

  /// Find recipe by unique ID
  static ClinicalRecipeModel? findById(String id) {
    try {
      return recipes.firstWhere((r) => r.id == id);
    } catch (_) {
      return null;
    }
  }
}
""")

import os
os.makedirs(os.path.dirname(dart_path), exist_ok=True)
with open(dart_path, "w", encoding="utf-8") as f:
    f.write("".join(out))

print(f"Generated {dart_path} with {len(recipes)} recipes!")
