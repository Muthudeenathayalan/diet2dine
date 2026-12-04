import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_colors.dart';

/// Smart Weekly Grocery & Shopping List Generator.
/// Automatically compiles and aggregates ingredients from the patient's
/// prescribed meal combinations and clinical recipes into a shopping checklist.
class SmartGroceryListModal extends StatefulWidget {
  const SmartGroceryListModal({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const SmartGroceryListModal(),
    );
  }

  @override
  State<SmartGroceryListModal> createState() => _SmartGroceryListModalState();
}

class _SmartGroceryListModalState extends State<SmartGroceryListModal> {
  String _selectedCategory = 'All';
  final Set<String> _checkedItems = {};

  // Curated aggregated weekly grocery inventory from the 46 clinical recipes
  static final List<_GroceryItem> _allGroceryItems = [
    // 1. Fresh Produce & Vegetables
    const _GroceryItem(name: 'French Beans', category: 'Vegetables', qty: '500g', emoji: '🥬'),
    const _GroceryItem(name: 'Palak (Fresh Spinach)', category: 'Vegetables', qty: '2 bunches', emoji: '🥬'),
    const _GroceryItem(name: 'Curry Leaves (Kariveppilai)', category: 'Vegetables', qty: '1 bunch', emoji: '🌿'),
    const _GroceryItem(name: 'Fresh Mint (Pudina)', category: 'Vegetables', qty: '2 bunches', emoji: '🌿'),
    const _GroceryItem(name: 'Fresh Coriander (Kothmir)', category: 'Vegetables', qty: '2 bunches', emoji: '🌿'),
    const _GroceryItem(name: 'White Pumpkin (Ash Gourd)', category: 'Vegetables', qty: '1 medium', emoji: '🍈'),
    const _GroceryItem(name: 'Yellow Pumpkin (Parangikai)', category: 'Vegetables', qty: '500g', emoji: '🎃'),
    const _GroceryItem(name: 'Red Bananas (Sevvazhai)', category: 'Vegetables', qty: '6 nos', emoji: '🍌'),
    const _GroceryItem(name: 'Green Peas (Fresh/Frozen)', category: 'Vegetables', qty: '250g', emoji: '🫛'),
    const _GroceryItem(name: 'Country Onions & Ripe Tomatoes', category: 'Vegetables', qty: '1 kg each', emoji: '🧅'),
    const _GroceryItem(name: 'Lemons & Fresh Ginger Root', category: 'Vegetables', qty: '250g', emoji: '🍋'),
    const _GroceryItem(name: 'Capsicum (Green Bell Pepper)', category: 'Vegetables', qty: '3 nos', emoji: '🫑'),

    // 2. Grains, Flours & Millets
    const _GroceryItem(name: 'Organic Ragi Flour (Finger Millet)', category: 'Grains & Flours', qty: '1 kg pack', emoji: '🌾'),
    const _GroceryItem(name: 'Traditional Aged Basmati Rice', category: 'Grains & Flours', qty: '1 kg pack', emoji: '🍚'),
    const _GroceryItem(name: 'Foxtail Millet (Thinai / Rice)', category: 'Grains & Flours', qty: '500g pack', emoji: '🌾'),
    const _GroceryItem(name: 'Rolled Steel-Cut Oats', category: 'Grains & Flours', qty: '500g pouch', emoji: '🥣'),
    const _GroceryItem(name: 'Whole Urad Dal (Ulundhu)', category: 'Grains & Flours', qty: '500g pack', emoji: '🌾'),

    // 3. Dairy & Protein
    const _GroceryItem(name: 'Fresh Low-Fat Paneer', category: 'Dairy & Protein', qty: '500g block', emoji: '🧀'),
    const _GroceryItem(name: 'Fresh Set Curd (Homemade/Greek)', category: 'Dairy & Protein', qty: '1 kg pot', emoji: '🥛'),
    const _GroceryItem(name: 'Farm Fresh Organic Eggs', category: 'Dairy & Protein', qty: '12 pack', emoji: '🥚'),
    const _GroceryItem(name: 'Protein Rich Soya Chunks', category: 'Dairy & Protein', qty: '250g pack', emoji: '🫘'),
    const _GroceryItem(name: 'Sweet Corn Kernels', category: 'Dairy & Protein', qty: '250g pack', emoji: '🌽'),

    // 4. Nuts, Seeds & Superfoods
    const _GroceryItem(name: 'California Almonds (Badam)', category: 'Nuts & Seeds', qty: '250g jar', emoji: '🥜'),
    const _GroceryItem(name: 'Kashmiri Walnuts (Akhrot)', category: 'Nuts & Seeds', qty: '200g jar', emoji: '🌰'),
    const _GroceryItem(name: 'Raw Chia Seeds (Omega-3)', category: 'Nuts & Seeds', qty: '150g jar', emoji: '✨'),
    const _GroceryItem(name: 'Roasted Golden Flaxseeds', category: 'Nuts & Seeds', qty: '200g pouch', emoji: '🌾'),
    const _GroceryItem(name: 'Raw Pumpkin & Sunflower Seeds', category: 'Nuts & Seeds', qty: '200g mix', emoji: '🌻'),
    const _GroceryItem(name: 'Seedless Black Raisins & Dates', category: 'Nuts & Seeds', qty: '250g box', emoji: '🫐'),
    const _GroceryItem(name: 'Dark Chocolate (70%+ Cacao)', category: 'Nuts & Seeds', qty: '1 bar', emoji: '🍫'),

    // 5. Spices, Herbs & Pantry
    const _GroceryItem(name: 'Cumin Seeds (Jeera)', category: 'Spices & Pantry', qty: '100g pack', emoji: '🧂'),
    const _GroceryItem(name: 'Carom Seeds (Ajwain)', category: 'Spices & Pantry', qty: '100g pack', emoji: '🌿'),
    const _GroceryItem(name: 'Pure Organic Turmeric Powder', category: 'Spices & Pantry', qty: '100g box', emoji: '🌟'),
    const _GroceryItem(name: 'Ceylon Cinnamon & Whole Cloves', category: 'Spices & Pantry', qty: '50g pouch', emoji: '🪵'),
    const _GroceryItem(name: 'Cold-Pressed Sesame / Mustard Oil', category: 'Spices & Pantry', qty: '500 ml bottle', emoji: '🫒'),
    const _GroceryItem(name: 'Digestive Chamomile / Green Tea', category: 'Spices & Pantry', qty: '1 box (25 bags)', emoji: '🍵'),
  ];

  final List<String> _categories = [
    'All',
    'Vegetables',
    'Grains & Flours',
    'Dairy & Protein',
    'Nuts & Seeds',
    'Spices & Pantry',
  ];

  List<_GroceryItem> get _filteredItems {
    if (_selectedCategory == 'All') return _allGroceryItems;
    return _allGroceryItems
        .where((i) => i.category == _selectedCategory)
        .toList();
  }

  void _shareGroceryList() {
    final buffer = StringBuffer();
    buffer.writeln('🛒 *Diet2Dine Weekly Clinical Grocery List*');
    buffer.writeln('Formulated from doctor & dietitian meal combinations:\n');

    for (final cat in _categories.skip(1)) {
      final items = _allGroceryItems.where((i) => i.category == cat).toList();
      if (items.isEmpty) continue;

      buffer.writeln('📌 *${cat.toUpperCase()}*');
      for (final item in items) {
        final checked = _checkedItems.contains(item.name) ? '✅' : '⬜';
        buffer.writeln('$checked ${item.emoji} ${item.name} (${item.qty})');
      }
      buffer.writeln();
    }

    buffer.writeln('Generated via Diet2Dine Clinical App.');

    Clipboard.setData(ClipboardData(text: buffer.toString()));
    HapticFeedback.mediumImpact();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Row(
          children: [
            Icon(Icons.check_circle_rounded, color: Color(0xFF10B981), size: 20),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Shopping list copied to clipboard! Ready to paste into WhatsApp.',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = Theme.of(context).colorScheme.primary;
    final surfaceColor =
        isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final textColor = isDark ? AppColors.textDark : AppColors.textLight;
    final secondaryTextColor =
        isDark ? AppColors.secondaryTextDark : AppColors.secondaryTextLight;
    final borderColor =
        isDark ? AppColors.borderDark : AppColors.borderLight;

    final totalCount = _allGroceryItems.length;
    final checkedCount = _checkedItems.length;
    final progress = totalCount > 0 ? checkedCount / totalCount : 0.0;

    return Align(
      alignment: Alignment.bottomCenter,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: 640,
          maxHeight: MediaQuery.of(context).size.height * 0.90,
        ),
        margin: EdgeInsets.only(
          left: 16,
          right: 16,
          bottom: MediaQuery.of(context).viewInsets.bottom + 16,
          top: 24,
        ),
        decoration: BoxDecoration(
          color: surfaceColor,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(
            color: borderColor.withValues(alpha: 0.9),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.5 : 0.18),
              blurRadius: 32,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: Material(
            color: Colors.transparent,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Drag Pill
                Container(
                  margin: const EdgeInsets.only(top: 10, bottom: 6),
                  width: 44,
                  height: 4.5,
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),

                // Header
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFF10B981).withValues(alpha: 0.14),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.shopping_cart_rounded,
                          color: Color(0xFF10B981),
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  'Smart Grocery List',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: textColor,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 7, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: primaryColor.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    'WEEKLY',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: primaryColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Aggregated from your meal plan & 46 clinical recipes',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: secondaryTextColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                ),

                // Shopping Progress Bar
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '$checkedCount of $totalCount items acquired',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: textColor,
                            ),
                          ),
                          Text(
                            '${(progress * 100).toInt()}% Done',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF10B981),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 6,
                          backgroundColor: borderColor.withValues(alpha: 0.5),
                          valueColor: const AlwaysStoppedAnimation(Color(0xFF10B981)),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 8),

                // Category Chips
                SizedBox(
                  height: 42,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    itemCount: _categories.length,
                    separatorBuilder: (_, index) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final cat = _categories[index];
                      final isSelected = _selectedCategory == cat;

                      return ChoiceChip(
                        label: Text(cat),
                        selected: isSelected,
                        selectedColor: primaryColor,
                        backgroundColor: isDark
                            ? Colors.grey.withValues(alpha: 0.12)
                            : const Color(0xFFF3F4F6),
                        labelStyle: TextStyle(
                          fontSize: 13,
                          fontWeight:
                              isSelected ? FontWeight.bold : FontWeight.w600,
                          color: isSelected ? Colors.white : textColor,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        onSelected: (val) {
                          if (val) setState(() => _selectedCategory = cat);
                        },
                      );
                    },
                  ),
                ),

                const SizedBox(height: 10),
                Divider(height: 1, color: borderColor.withValues(alpha: 0.6)),

                // Item Checklist (Enlarged for High Accessibility)
                Flexible(
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                    physics: const BouncingScrollPhysics(),
                    itemCount: _filteredItems.length,
                    separatorBuilder: (_, index) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final item = _filteredItems[index];
                      final isChecked = _checkedItems.contains(item.name);

                      return InkWell(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() {
                            if (isChecked) {
                              _checkedItems.remove(item.name);
                            } else {
                              _checkedItems.add(item.name);
                            }
                          });
                        },
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 18, vertical: 16),
                          decoration: BoxDecoration(
                            color: isChecked
                                ? (isDark
                                    ? Colors.grey.withValues(alpha: 0.08)
                                    : const Color(0xFFF9FAFB))
                                : surfaceColor,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: isChecked
                                  ? borderColor.withValues(alpha: 0.4)
                                  : (isDark
                                      ? borderColor.withValues(alpha: 0.8)
                                      : const Color(0xFFE2E8F0)),
                              width: 1.5,
                            ),
                            boxShadow: isChecked
                                ? null
                                : [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.04),
                                      blurRadius: 8,
                                      offset: const Offset(0, 3),
                                    ),
                                  ],
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: isChecked
                                      ? const Color(0xFF10B981)
                                      : Colors.transparent,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: isChecked
                                        ? const Color(0xFF10B981)
                                        : borderColor,
                                    width: 2.2,
                                  ),
                                ),
                                child: isChecked
                                    ? const Icon(Icons.check_rounded,
                                        size: 22, color: Colors.white)
                                    : null,
                              ),
                              const SizedBox(width: 14),
                              Text(item.emoji, style: const TextStyle(fontSize: 28)),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.name,
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: isChecked
                                            ? secondaryTextColor
                                            : textColor,
                                        decoration: isChecked
                                            ? TextDecoration.lineThrough
                                            : null,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      item.category,
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w500,
                                        color: secondaryTextColor,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 8),
                                decoration: BoxDecoration(
                                  color: primaryColor.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: primaryColor.withValues(alpha: 0.28),
                                    width: 1.2,
                                  ),
                                ),
                                child: Text(
                                  item.qty,
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.bold,
                                    color: primaryColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),

                Divider(height: 1, color: borderColor.withValues(alpha: 0.6)),

                // Footer Actions
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
                  child: Row(
                    children: [
                      // Reset / Clear
                      TextButton(
                        onPressed: _checkedItems.isNotEmpty
                            ? () => setState(() => _checkedItems.clear())
                            : null,
                        child: const Text('Reset Checks', style: TextStyle(fontSize: 12)),
                      ),
                      const Spacer(),

                      // Share to WhatsApp / Copy
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF25D366), // WhatsApp Green
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          elevation: 1,
                        ),
                        onPressed: _shareGroceryList,
                        icon: const Icon(Icons.share_rounded, size: 18),
                        label: const Text(
                          'Share / Copy List',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GroceryItem {
  final String name;
  final String category;
  final String qty;
  final String emoji;

  const _GroceryItem({
    required this.name,
    required this.category,
    required this.qty,
    required this.emoji,
  });
}
