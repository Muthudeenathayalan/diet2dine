import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Cached food item thumbnail widget supporting bundled `assets/...` images,
/// network URLs with `cacheWidth` memory efficiency, and a clean placeholder fallback.
class FoodImageAvatar extends StatelessWidget {
  static final Map<String, Uint8List> _base64Cache = <String, Uint8List>{};

  static Uint8List? _decodeCachedBase64(String dataUri) {
    final key = '${dataUri.length}_${dataUri.hashCode}';
    final cached = _base64Cache[key];
    if (cached != null) return cached;
    try {
      final bytes = base64Decode(dataUri.split('base64,').last);
      if (_base64Cache.length >= 64) {
        _base64Cache.remove(_base64Cache.keys.first);
      }
      _base64Cache[key] = bytes;
      return bytes;
    } catch (_) {
      return null;
    }
  }

  final String? imageUrl;
  final String foodName;
  final double size;
  final double borderRadius;

  const FoodImageAvatar({
    super.key,
    required this.imageUrl,
    required this.foodName,
    this.size = 44,
    this.borderRadius = 10,
  });

  @override
  Widget build(BuildContext context) {
    final trimmed = imageUrl?.trim() ?? '';
    Widget child;
    final cachePx = (size * 2).round().clamp(48, 400);

    if (trimmed.isEmpty) {
      child = _placeholder();
    } else if (trimmed.startsWith('assets/')) {
      child = Image.asset(
        trimmed,
        width: size,
        height: size,
        fit: BoxFit.cover,
        cacheWidth: cachePx,
        errorBuilder: (_, _, _) => _placeholder(),
      );
    } else if (trimmed.startsWith('data:image/') && trimmed.contains('base64,')) {
      final bytes = _decodeCachedBase64(trimmed);
      if (bytes != null) {
        child = Image.memory(
          bytes,
          width: size,
          height: size,
          fit: BoxFit.cover,
          cacheWidth: cachePx,
          errorBuilder: (_, _, _) => _placeholder(),
        );
      } else {
        child = _placeholder();
      }
    } else {
      child = Image.network(
        trimmed,
        width: size,
        height: size,
        fit: BoxFit.cover,
        cacheWidth: cachePx,
        loadingBuilder: (ctx, w, progress) =>
            progress == null ? w : _loadingBox(),
        errorBuilder: (_, _, _) => _placeholder(),
      );
    }

    return Semantics(
      label: '$foodName image',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: SizedBox(
          width: size,
          height: size,
          child: child,
        ),
      ),
    );
  }

  Widget _loadingBox() {
    return Container(
      width: size,
      height: size,
      color: AppColors.borderLight.withValues(alpha: 0.4),
      alignment: Alignment.center,
      child: SizedBox(
        width: size * 0.35,
        height: size * 0.35,
        child: const CircularProgressIndicator(strokeWidth: 1.8),
      ),
    );
  }

  Widget _placeholder() {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.selectedSurfaceLight,
        border: Border.all(color: AppColors.borderLight),
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      alignment: Alignment.center,
      child: Icon(
        Icons.restaurant_menu_rounded,
        size: size * 0.45,
        color: AppColors.primaryLight,
      ),
    );
  }
}
