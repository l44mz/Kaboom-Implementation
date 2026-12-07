import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide FormData;
import 'package:kaboom_app/features/admin/controllers/admin_controller.dart';
import 'package:kaboom_app/features/admin/models/picked_image.dart';

import 'helpers/fake_backend.dart';

Map<String, dynamic> product(String id, {bool available = true}) => {
      'id': id,
      'name': 'Party hat',
      'category': 'hat',
      'price': 50,
      'available': available,
      'stock': 0,
    };

void main() {
  tearDown(Get.reset);

  test('the dashboard loads the stats and the products', () async {
    final backend = FakeBackend()
      ..on('GET', '/admin/dashboard/stats',
          {'totalUsers': 12, 'sessionsToday': 5, 'robotsOnline': 2, 'storeProducts': 3})
      ..on('GET', '/admin/products', [product('p-1'), product('p-2')]);
    final admin = AdminController(api: backend.client());

    await admin.loadAll();

    expect(admin.stats.value?.totalUsers, 12);
    expect(admin.stats.value?.robotsOnline, 2);
    expect(admin.products, hasLength(2));
    expect(admin.isLoading.value, isFalse);
  });

  test('a user who is not an admin sees "Only admins can do this."', () async {
    final backend = FakeBackend()
      ..on('GET', '/admin/dashboard/stats', null, status: 403)
      ..on('GET', '/admin/products', null, status: 403);
    final admin = AdminController(api: backend.client());

    await admin.loadAll();

    expect(admin.errorMessage.value, 'Only admins can do this.');
    expect(admin.stats.value, isNull);
  });

  test('adding a product sends the trimmed fields', () async {
    final backend = FakeBackend()..on('POST', '/admin/products', product('p-9'));
    final admin = AdminController(api: backend.client());

    final ok = await admin.saveProduct(
      name: '  Party hat ',
      category: 'hat',
      price: 50,
      description: '',
      available: true,
    );

    expect(ok, isTrue);
    final body = backend.sentTo('POST', '/admin/products').single.body as Map;
    expect(body['name'], 'Party hat');
    expect(body['price'], 50);
    expect(body['description'], isNull);
    // Already visible, so no extra availability call.
    expect(backend.sentTo('PATCH', '/admin/products/p-9/availability'), isEmpty);
  });

  test('adding a hidden product also hides it', () async {
    final backend = FakeBackend()
      ..on('POST', '/admin/products', product('p-9'))
      ..on('PATCH', '/admin/products/p-9/availability', product('p-9', available: false));
    final admin = AdminController(api: backend.client());

    final ok = await admin.saveProduct(
      name: 'Party hat',
      category: 'hat',
      price: 50,
      available: false,
    );

    expect(ok, isTrue);
    expect(backend.sentTo('PATCH', '/admin/products/p-9/availability').single.query,
        {'available': false});
  });

  test('Visible / Hidden switch updates that product in the list', () async {
    final backend = FakeBackend()
      ..on('GET', '/admin/dashboard/stats',
          {'totalUsers': 1, 'sessionsToday': 0, 'robotsOnline': 0, 'storeProducts': 1})
      ..on('GET', '/admin/products', [product('p-1')])
      ..on('PATCH', '/admin/products/p-1/availability', product('p-1', available: false));
    final admin = AdminController(api: backend.client());
    await admin.loadAll();

    final ok = await admin.toggleAvailability(admin.products.single);

    expect(ok, isTrue);
    expect(admin.products.single.available, isFalse);
  });

  test('a failed save returns false and shows the reason', () async {
    final backend = FakeBackend()
      ..on('POST', '/admin/products', {'message': 'Price must be more than 0'}, status: 400);
    final admin = AdminController(api: backend.client());

    final ok = await admin.saveProduct(
      name: 'Party hat',
      category: 'hat',
      price: 50,
      available: true,
    );

    expect(ok, isFalse);
    expect(admin.errorMessage.value, 'Price must be more than 0');
    expect(admin.isSaving.value, isFalse);
  });

  test('the product form checks the name and the price', () {
    expect(AdminController.validateName(''), isNotNull);
    expect(AdminController.validateName('a' * 101), isNotNull);
    expect(AdminController.validateName('Party hat'), isNull);

    expect(AdminController.validatePrice('abc'), isNotNull);
    expect(AdminController.validatePrice('0'), isNotNull);
    expect(AdminController.validatePrice('50'), isNull);
  });

  group('product picture', () {
    final png = PickedImage(
      bytes: Uint8List.fromList([137, 80, 78, 71]),
      fileName: 'Sparky.PNG',
    );

    test('is uploaded after the product is added, as image/png', () async {
      final backend = FakeBackend()
        ..on('POST', '/admin/products', product('p-9'))
        ..on('POST', '/admin/products/p-9/image', null, status: 204);
      final admin = AdminController(api: backend.client());

      final ok = await admin.saveProduct(
        name: 'Party hat',
        category: 'hat',
        price: 50,
        available: true,
        image: png,
      );

      expect(ok, isTrue);
      final form = backend.sentTo('POST', '/admin/products/p-9/image').single.body as FormData;
      final file = form.files.single;
      expect(file.key, 'image');
      expect(file.value.filename, 'Sparky.PNG');
      expect(file.value.contentType.toString(), 'image/png');
      expect(admin.savedWithoutImage.value, isNull);
    });

    test('no picture picked = no upload', () async {
      final backend = FakeBackend()..on('POST', '/admin/products', product('p-9'));
      final admin = AdminController(api: backend.client());

      await admin.saveProduct(name: 'Party hat', category: 'hat', price: 50, available: true);

      expect(backend.sentTo('POST', '/admin/products/p-9/image'), isEmpty);
    });

    test('if only the picture fails, the saved product is remembered', () async {
      final backend = FakeBackend()
        ..on('POST', '/admin/products', product('p-9'))
        ..on('POST', '/admin/products/p-9/image', {'message': 'Too big'}, status: 400);
      final admin = AdminController(api: backend.client());

      final ok = await admin.saveProduct(
        name: 'Party hat',
        category: 'hat',
        price: 50,
        available: true,
        image: png,
      );

      expect(ok, isFalse);
      expect(admin.savedWithoutImage.value?.id, 'p-9');
      expect(admin.errorMessage.value, contains("didn't upload"));
    });

    test('a wrong file type is refused before anything is sent', () async {
      final backend = FakeBackend();
      final admin = AdminController(api: backend.client());

      final ok = await admin.saveProduct(
        name: 'Party hat',
        category: 'hat',
        price: 50,
        available: true,
        image: PickedImage(bytes: Uint8List.fromList([1]), fileName: 'notes.gif'),
      );

      expect(ok, isFalse);
      expect(admin.errorMessage.value, 'Pick a PNG, JPG or WebP image.');
      expect(backend.requests, isEmpty);
    });

    test('content types and size limit', () {
      expect(PickedImage.contentTypeFor('a.jpeg'), 'image/jpeg');
      expect(PickedImage.contentTypeFor('a.JPG'), 'image/jpeg');
      expect(PickedImage.contentTypeFor('a.webp'), 'image/webp');
      expect(PickedImage.contentTypeFor('a'), isNull);
      final big = PickedImage(bytes: Uint8List(PickedImage.maxBytes + 1), fileName: 'big.png');
      expect(big.problem, 'The image must be 5 MB or less.');
    });
  });

  group('deleting a product', () {
    test('removes it from the list', () async {
      final backend = FakeBackend()
        ..on('GET', '/admin/dashboard/stats',
            {'totalUsers': 1, 'sessionsToday': 0, 'robotsOnline': 0, 'storeProducts': 2})
        ..on('GET', '/admin/products', [product('p-1'), product('p-2')])
        ..on('DELETE', '/admin/products/p-1', null, status: 204);
      final admin = AdminController(api: backend.client());
      await admin.loadAll();

      final ok = await admin.deleteProduct(admin.products.first);

      expect(ok, isTrue);
      expect(admin.products.map((p) => p.id), ['p-2']);
      expect(backend.requests.last.method, 'DELETE');
    });

    test('a product someone bought is kept, with a clear message', () async {
      final backend = FakeBackend()
        ..on('GET', '/admin/dashboard/stats',
            {'totalUsers': 1, 'sessionsToday': 0, 'robotsOnline': 0, 'storeProducts': 1})
        ..on('GET', '/admin/products', [product('p-1')])
        ..on('DELETE', '/admin/products/p-1',
            {'message': 'Product has been purchased; hide it instead of deleting it'},
            status: 409);
      final admin = AdminController(api: backend.client());
      await admin.loadAll();

      final ok = await admin.deleteProduct(admin.products.first);

      expect(ok, isFalse);
      expect(admin.products, hasLength(1));
      expect(admin.errorMessage.value,
          "Someone already bought this product, so it can't be deleted. Hide it instead.");
    });
  });
}
