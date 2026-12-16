import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/firebase/firebase_config.dart';
import '../data/clinical_recipes_data.dart';
import '../models/clinical_recipe_model.dart';

class RecipeRepository {
  final FirebaseFirestore _firestore;

  RecipeRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseConfig.firestore;

  Stream<List<ClinicalRecipeModel>> streamCloudRecipes({int limit = 300}) {
    return _firestore
        .collection('master_recipes')
        .orderBy('name')
        .limit(limit)
        .snapshots()
        .map((snap) {
      return snap.docs
          .map((d) => ClinicalRecipeModel.fromMap(d.data(), d.id))
          .toList();
    });
  }

  Future<void> saveRecipe(ClinicalRecipeModel recipe, {String? updatedBy}) async {
    final docId = recipe.id.isNotEmpty
        ? recipe.id
        : 'recipe_${DateTime.now().millisecondsSinceEpoch}';
    final toSave = ClinicalRecipeModel(
      id: docId,
      name: recipe.name,
      category: recipe.category,
      subCategory: recipe.subCategory,
      dietType: recipe.dietType,
      calories: recipe.calories,
      protein: recipe.protein,
      fat: recipe.fat,
      carbs: recipe.carbs,
      fiber: recipe.fiber,
      portion: recipe.portion,
      referenceQuantity: recipe.referenceQuantity,
      referenceUnit: recipe.referenceUnit,
      unitConversions: recipe.unitConversions,
      isNutritionVerified: recipe.isNutritionVerified,
      mealSlots: recipe.mealSlots,
      ingredients: recipe.ingredients,
      preparationSteps: recipe.preparationSteps,
      tags: recipe.tags,
      imageUrl: recipe.imageUrl,
      micronutrients: recipe.micronutrients,
      showMicronutrients: recipe.showMicronutrients,
    );
    await _firestore.collection('master_recipes').doc(docId).set({
      ...toSave.toMap(),
      'updatedBy': ?updatedBy,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> deleteRecipe(String recipeId) async {
    await _firestore.collection('master_recipes').doc(recipeId).delete();
  }
}

final recipeRepositoryProvider = Provider<RecipeRepository>((ref) {
  return RecipeRepository();
});

/// Streams ONLY Admin-created foods from Firestore `master_recipes` (starts empty
/// in Plan Builder so clinicians author foods from scratch without preset bloat).
final cloudCustomRecipesProvider =
    StreamProvider<List<ClinicalRecipeModel>>((ref) {
  return ref.watch(recipeRepositoryProvider).streamCloudRecipes();
});

/// Merges cloud `master_recipes` overrides/additions with curated `ClinicalRecipesData`.
final clinicalRecipesProvider = StreamProvider<List<ClinicalRecipeModel>>((ref) {
  return ref.watch(recipeRepositoryProvider).streamCloudRecipes().map((cloud) {
    final byId = <String, ClinicalRecipeModel>{};
    // Cloud custom/edited recipes first
    for (final r in cloud) {
      byId[r.id] = r;
    }
    // Preserve curated library entries unless overridden by same ID
    final merged = <ClinicalRecipeModel>[...cloud];
    final seenIds = cloud.map((e) => e.id).toSet();
    for (final base in ClinicalRecipesData.recipes) {
      if (!seenIds.contains(base.id)) {
        merged.add(base);
      }
    }
    return merged;
  });
});
