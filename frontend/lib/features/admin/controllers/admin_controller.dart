import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:get/get.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_error.dart';
import '../../../core/storage/token_storage.dart';
import '../models/admin_stats.dart';
import '../models/picked_image.dart';
import '../models/product.dart';
import '../services/admin_service.dart';

/// Logic and state for the admin screens.
/// Used by two screens at the same time (the dashboard, and the form on top of it),
/// so each screen registers its own copy with a tag.
class AdminController extends GetxController {
  /// [api] is for tests (a fake backend); the app leaves it empty.
  AdminController({TokenStorage? tokens, ApiClient? api})
      : _tokens = tokens ?? TokenStorage() {
    _service = AdminService(api ?? ApiClient(_tokens));
  }

  final TokenStorage _tokens;
  late final AdminService _service;

  // ---------- state (observable) ----------

  final stats = Rxn<AdminStats>();
  final products = <Product>[].obs; // RxList
  final isLoading = false.obs;
  final isSaving = false.obs;
  final errorMessage = RxnString();

  /// Set when the product was saved but its picture didn't upload.
  /// The form then edits this product on the next try, so no copy is made.
  final savedWithoutImage = Rxn<Product>();

  // No onInit() here: only the dashboard needs loadAll(), not the form.
  // So the dashboard calls it itself, in initState.

  /// Loads the stats and the product list at the same time.
  Future<void> loadAll() async {
    isLoading.value = true;
    errorMessage.value = null;
    try {
      final results = await Future.wait([
        _service.getStats(),
        _service.getProducts(),
      ]);
      stats.value = results[0] as AdminStats;
      products.assignAll(results[1] as List<Product>);
    } on DioException catch (e) {
      errorMessage.value = _message(e);
    } finally {
      isLoading.value = false;
    }
  }

  /// Creates a product, or updates [existing], then uploads [image] if one
  /// was picked. Returns true when everything worked.
  Future<bool> saveProduct({
    Product? existing,
    required String name,
    required String category,
    required int price,
    String? description,
    required bool available,
    PickedImage? image,
  }) async {
    final problem = image?.problem;
    if (problem != null) {
      errorMessage.value = problem;
      return false;
    }
    isSaving.value = true;
    errorMessage.value = null;
    savedWithoutImage.value = null;
    Product? saved;
    try {
      saved = existing == null
          ? await _service.addProduct(
              name: name.trim(),
              category: category,
              price: price,
              description: description?.trim(),
            )
          : await _service.updateProduct(
              existing.id,
              name: name.trim(),
              category: category,
              price: price,
              description: description?.trim(),
              stock: existing.stock,
            );
      // Create and update don't change visibility, so set it separately.
      if (saved.available != available) {
        await _service.setAvailability(saved.id, available);
      }
      if (image != null) await _service.uploadImage(saved.id, image);
      return true;
    } on DioException catch (e) {
      if (saved != null && image != null) {
        // The product exists now; only the picture is missing.
        savedWithoutImage.value = saved;
        errorMessage.value =
            "Product saved, but the image didn't upload: @error Tap Save to try again."
                .trParams({'error': _message(e)});
      } else {
        errorMessage.value = _message(e);
      }
      return false;
    } finally {
      isSaving.value = false;
    }
  }

  /// Visible ⇄ Hidden. Returns true on success.
  Future<bool> toggleAvailability(Product product) async {
    try {
      final updated =
          await _service.setAvailability(product.id, !product.available);
      products.assignAll([
        for (final p in products) p.id == product.id ? updated : p,
      ]);
      return true;
    } on DioException catch (e) {
      errorMessage.value = _message(e);
      return false;
    }
  }

  /// Deletes [product] for good. Returns true on success.
  /// Products someone already bought can't be deleted (hide them instead).
  Future<bool> deleteProduct(Product product) async {
    try {
      await _service.deleteProduct(product.id);
      products.removeWhere((p) => p.id == product.id);
      return true;
    } on DioException catch (e) {
      errorMessage.value = e.response?.statusCode == 409
          ? "Someone already bought this product, so it can't be deleted. Hide it instead."
              .tr
          : _message(e);
      return false;
    }
  }

  /// The product's current picture (for the edit form), or null.
  Future<Uint8List?> loadImage(String productId) => _service.getImage(productId);

  Future<void> logout() => _tokens.clear();

  String _message(DioException e) => e.response?.statusCode == 403
      ? 'Only admins can do this.'.tr
      : apiErrorMessage(e);

  // ---------- validation ----------

  static String? validateName(String? value) {
    final name = value?.trim() ?? '';
    if (name.isEmpty) return 'Please enter a name'.tr;
    if (name.length > 100) return 'Name must be 100 characters or less'.tr;
    return null;
  }

  /// The backend requires a price above 0.
  static String? validatePrice(String? value) {
    final price = int.tryParse(value?.trim() ?? '');
    if (price == null) return 'Enter a whole number'.tr;
    if (price <= 0) return 'Price must be more than 0'.tr;
    return null;
  }
}