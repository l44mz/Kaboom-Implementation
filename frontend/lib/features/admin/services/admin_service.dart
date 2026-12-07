import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../models/admin_stats.dart';
import '../models/picked_image.dart';
import '../models/product.dart';

/// HTTP calls for the admin screens. No UI and no state here.
class AdminService {
  AdminService(this._api);

  final ApiClient _api;

  /// GET /api/v1/admin/dashboard/stats
  Future<AdminStats> getStats() async {
    final response = await _api.dio.get('/admin/dashboard/stats');
    return AdminStats.fromJson(response.data as Map<String, dynamic>);
  }

  /// GET /api/v1/admin/products
  Future<List<Product>> getProducts() async {
    final response = await _api.dio.get('/admin/products');
    final list = response.data as List<dynamic>;
    return list
        .map((item) => Product.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  /// POST /api/v1/admin/products
  /// The backend requires every field, including stock (new products start at 0).
  Future<Product> addProduct({
    required String name,
    required String category,
    required int price,
    String? description,
    int stock = 0,
  }) async {
    final response = await _api.dio.post('/admin/products', data: {
      'name': name,
      'category': category,
      'price': price,
      'description': (description == null || description.isEmpty) ? null : description,
      'stock': stock,
    });
    return Product.fromJson(response.data as Map<String, dynamic>);
  }

  /// PUT /api/v1/admin/products/{id}
  Future<Product> updateProduct(
    String id, {
    required String name,
    required String category,
    required int price,
    String? description,
    required int stock,
  }) async {
    final response = await _api.dio.put('/admin/products/$id', data: {
      'name': name,
      'category': category,
      'price': price,
      'description': (description == null || description.isEmpty) ? null : description,
      'stock': stock,
    });
    return Product.fromJson(response.data as Map<String, dynamic>);
  }

  /// PATCH /api/v1/admin/products/{id}/availability?available=true|false
  Future<Product> setAvailability(String id, bool available) async {
    final response = await _api.dio.patch(
      '/admin/products/$id/availability',
      queryParameters: {'available': available},
    );
    return Product.fromJson(response.data as Map<String, dynamic>);
  }

  /// DELETE /api/v1/admin/products/{id}
  /// The server refuses (409) when someone already bought the product.
  Future<void> deleteProduct(String id) async {
    await _api.dio.delete('/admin/products/$id');
  }

  /// POST /api/v1/admin/products/{id}/image (multipart, field "image").
  /// Adds the product's picture, or replaces the old one.
  Future<void> uploadImage(String id, PickedImage image) async {
    final type = image.contentType!.split('/');
    final form = FormData.fromMap({
      'image': MultipartFile.fromBytes(
        image.bytes,
        filename: image.fileName,
        // The server checks this type, so it must be set (not octet-stream).
        contentType: DioMediaType(type[0], type[1]),
      ),
    });
    await _api.dio.post('/admin/products/$id/image', data: form);
  }

  /// GET /api/v1/products/{id}/image: the current picture, or null if none.
  Future<Uint8List?> getImage(String id) async {
    try {
      final response = await _api.dio.get<List<int>>(
        '/products/$id/image',
        options: Options(responseType: ResponseType.bytes),
      );
      final bytes = response.data;
      return bytes == null || bytes.isEmpty ? null : Uint8List.fromList(bytes);
    } on DioException {
      return null; // 404 = no picture yet
    }
  }
}
