import 'package:dio/dio.dart';
import '../../../../core/utils/cross_platform_upload.dart';
import '../models/product_model.dart';
import '../models/review_model.dart';
import '../models/shop_order_model.dart';

class ShopRemoteDatasource {
  final Dio _dio;

  ShopRemoteDatasource(this._dio);

  // GET /api/shop/all - Get all products with pagination
  Future<Map<String, dynamic>> getAllProducts({
    int page = 1,
    int limit = 30,
    String? category,
  }) async {
    try {
      final queryParams = <String, dynamic>{
        'page': page,
        'data': limit,
      };
      if (category != null) {
        queryParams['category'] = category;
      }

      final response = await _dio.get(
        '/shop/all',
        queryParameters: queryParams,
      );

      if (response.statusCode == 200 && response.data != null) {
        final data = response.data as Map<String, dynamic>;
        final products = (data['data'] as List?)
                ?.map((item) => ProductModel.fromJson(item as Map<String, dynamic>))
                .toList() ??
            [];

        return {
          'products': products,
          'current_page': data['current_page'] ?? 1,
          'last_page': data['last_page'] ?? 1,
          'total': data['total'] ?? 0,
          'per_page': data['per_page'] ?? limit,
        };
      }

      return {
        'products': <ProductModel>[],
        'current_page': 1,
        'last_page': 1,
        'total': 0,
        'per_page': limit,
      };
    } on DioException catch (e) {
      throw Exception(e.response?.data['message'] ?? 'Gagal mengambil produk');
    }
  }

  // GET /api/shop - Get my products
  Future<Map<String, dynamic>> getMyProducts({int page = 1, int limit = 30}) async {
    try {
      final response = await _dio.get(
        '/shop',
        queryParameters: {'page': page, 'data': limit},
      );

      if (response.statusCode == 200 && response.data != null) {
        final data = response.data as Map<String, dynamic>;
        final products = (data['data'] as List?)
                ?.map((item) => ProductModel.fromJson(item as Map<String, dynamic>))
                .toList() ??
            [];

        return {
          'products': products,
          'current_page': data['current_page'] ?? 1,
          'last_page': data['last_page'] ?? 1,
          'total': data['total'] ?? 0,
          'per_page': data['per_page'] ?? limit,
        };
      }

      return {
        'products': <ProductModel>[],
        'current_page': 1,
        'last_page': 1,
        'total': 0,
        'per_page': limit,
      };
    } on DioException catch (e) {
      throw Exception(e.response?.data['message'] ?? 'Gagal mengambil produk');
    }
  }

  // POST /api/shop/create - Create new product
  Future<ProductModel> createProduct({
    required Map<String, dynamic> data,
    required String photoPath,
  }) async {
    try {
      final formData = FormData.fromMap({
        'product_name': data['product_name'],
        'price': data['price'],
        'url': data['url'] ?? '',
        if (data['stock'] != null) 'stock': data['stock'],
        if (data['weight_gram'] != null) 'weight_gram': data['weight_gram'],
        if ((data['shipping_methods'] as String?)?.isNotEmpty ?? false)
          'shipping_methods': data['shipping_methods'],
        if ((data['origin_postal_code'] as String?)?.isNotEmpty ?? false)
          'origin_postal_code': data['origin_postal_code'],
        if ((data['description'] as String?)?.isNotEmpty ?? false)
          'description': data['description'],
        if ((data['category'] as String?)?.isNotEmpty ?? false)
          'category': data['category'],
        'photo': await createMultipartFileFromPath(photoPath),
      });

      final response = await _dio.post(
        '/shop/create',
        data: formData,
        options: Options(contentType: 'multipart/form-data'),
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        final responseData = response.data as Map<String, dynamic>;
        if (responseData.containsKey('product')) {
          return ProductModel.fromJson(responseData['product'] as Map<String, dynamic>);
        }
        return ProductModel.fromJson(responseData);
      }

      throw Exception('Gagal membuat produk');
    } on DioException catch (e) {
      final message = e.response?.data['message'] as String?;
      throw Exception(message ?? 'Gagal membuat produk');
    }
  }

  // POST /api/shop/update/{id} - Update product
  Future<ProductModel> updateProduct({
    required int productId,
    required Map<String, dynamic> data,
    String? photoPath,
  }) async {
    try {
      dynamic requestData;

      if (photoPath != null) {
        // With photo - use multipart
        final formFields = <String, dynamic>{};
        data.forEach((key, value) {
          formFields[key] = value.toString();
        });

        requestData = FormData.fromMap({
          ...formFields,
          'photo': await createMultipartFileFromPath(photoPath),
        });
      } else {
        // Without photo - use JSON
        requestData = data;
      }

      final response = await _dio.post(
        '/shop/update/$productId',
        data: requestData,
        options: Options(
          contentType: photoPath != null ? 'multipart/form-data' : 'application/json',
        ),
      );

      if (response.statusCode == 200) {
        final responseData = response.data as Map<String, dynamic>;
        if (responseData.containsKey('product')) {
          return ProductModel.fromJson(responseData['product'] as Map<String, dynamic>);
        }
        return ProductModel.fromJson(responseData);
      }

      throw Exception('Gagal mengupdate produk');
    } on DioException catch (e) {
      final message = e.response?.data['message'] as String?;
      throw Exception(message ?? 'Gagal mengupdate produk');
    }
  }

  // POST /api/shop/delete/{id} - Delete product
  Future<void> deleteProduct(int productId) async {
    try {
      final response = await _dio.post('/shop/delete/$productId');

      if (response.statusCode != 200) {
        throw Exception('Gagal menghapus produk');
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        throw Exception('Produk tidak ditemukan');
      } else if (e.response?.statusCode == 403) {
        throw Exception('Anda tidak punya izin untuk menghapus produk ini');
      }
      final message = e.response?.data['message'] as String?;
      throw Exception(message ?? 'Gagal menghapus produk');
    }
  }

  // GET /api/shop/{id}/reviews - Get product reviews
  Future<Map<String, dynamic>> getReviews({
    required int productId,
    int page = 1,
    int limit = 20,
  }) async {
    try {
      final response = await _dio.get(
        '/shop/$productId/reviews',
        queryParameters: {'page': page, 'data': limit},
      );

      if (response.statusCode == 200 && response.data != null) {
        final data = response.data as Map<String, dynamic>;
        dynamic rawData = data['data'];
        List<dynamic> reviewsList = [];
        
        if (rawData is Map<String, dynamic> && rawData.containsKey('data')) {
          reviewsList = rawData['data'] as List<dynamic>? ?? [];
        } else if (rawData is List) {
          reviewsList = rawData;
        }

        final reviews = reviewsList
                .map(
                  (item) => ShopReviewModel.fromJson(
                    item as Map<String, dynamic>,
                  ),
                )
                .toList();

        return {
          'reviews': reviews,
          'current_page': data['current_page'] ?? 1,
          'last_page': data['last_page'] ?? 1,
          'total': data['total'] ?? 0,
          'per_page': data['per_page'] ?? limit,
        };
      }

      return {
        'reviews': <ShopReviewModel>[],
        'current_page': 1,
        'last_page': 1,
        'total': 0,
        'per_page': limit,
      };
    } on DioException catch (e) {
      throw Exception(e.response?.data['message'] ?? 'Gagal mengambil review');
    }
  }

  // POST /api/shop/{id}/reviews - Create/update review
  Future<ShopReviewModel> upsertReview({
    required int productId,
    required int rating,
    String? comment,
  }) async {
    try {
      final response = await _dio.post(
        '/shop/$productId/reviews',
        data: {
          'rating': rating,
          if (comment != null && comment.isNotEmpty) 'comment': comment,
        },
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = response.data as Map<String, dynamic>;
        final reviewJson = (data['data'] as Map<String, dynamic>?) ?? data;
        return ShopReviewModel.fromJson(reviewJson);
      }

      throw Exception('Gagal menyimpan review');
    } on DioException catch (e) {
      throw Exception(e.response?.data['message'] ?? 'Gagal menyimpan review');
    }
  }

  // DELETE /api/shop/{productId}/reviews/{reviewId} - Delete review
  Future<void> deleteReview({
    required int productId,
    required int reviewId,
  }) async {
    try {
      final response =
          await _dio.delete('/shop/$productId/reviews/$reviewId');

      if (response.statusCode != 200 && response.statusCode != 204) {
        throw Exception('Gagal menghapus review');
      }
    } on DioException catch (e) {
      throw Exception(e.response?.data['message'] ?? 'Gagal menghapus review');
    }
  }

  // GET /api/v1/shipping/areas?q={keyword}
  Future<List<Map<String, dynamic>>> searchShippingAreas(String query) async {
    try {
      final response = await _dio.get(
        '/v1/shipping/areas',
        queryParameters: {'q': query},
      );
      if (response.statusCode == 200 && response.data != null) {
        final list = (response.data['data'] as List?) ?? [];
        return list.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
      }
      return [];
    } on DioException catch (e) {
      throw Exception(e.response?.data['message'] ?? 'Gagal mencari area pengiriman');
    }
  }

  // POST /api/v1/shipping/rates - Cek ongkos kirim nasional (Biteship)
  Future<List<Map<String, dynamic>>> getShippingRates({
    required int productId,
    required int quantity,
    required String destinationPostalCode,
    String? destinationAreaId,
  }) async {
    try {
      final response = await _dio.post(
        '/v1/shipping/rates',
        data: {
          'product_id': productId,
          'quantity': quantity,
          'destination_postal_code': destinationPostalCode,
          if (destinationAreaId != null && destinationAreaId.isNotEmpty)
            'destination_area_id': destinationAreaId,
        },
      );
      if (response.statusCode == 200 && response.data != null) {
        final list = (response.data['data'] as List?) ?? [];
        return list.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
      }
      return [];
    } on DioException catch (e) {
      throw Exception(e.response?.data['message'] ?? 'Gagal mengambil tarif ongkos kirim');
    }
  }

  // POST /api/v1/shop/orders/checkout - Checkout pesanan C2C (Hybrid: COD & Kurir Nasional)
  Future<Map<String, dynamic>> checkoutOrder({
    required int productId,
    int quantity = 1,
    String shippingMethod = 'COD_PMB',
    String? pickupLocation,
    String? courierCode,
    String? courierService,
    double? shippingCost,
    String? recipientName,
    String? recipientPhone,
    String? destinationAddress,
    String? destinationPostalCode,
    String? notes,
    String paymentMethod = 'SP',
  }) async {
    try {
      final response = await _dio.post(
        '/v1/shop/orders/checkout',
        data: {
          'product_id': productId,
          'quantity': quantity,
          'shipping_method': shippingMethod,
          if (pickupLocation != null) 'pickup_location': pickupLocation,
          if (courierCode != null) 'courier_code': courierCode,
          if (courierService != null) 'courier_service': courierService,
          if (shippingCost != null) 'shipping_cost': shippingCost,
          if (recipientName != null) 'recipient_name': recipientName,
          if (recipientPhone != null) 'recipient_phone': recipientPhone,
          if (destinationAddress != null) 'destination_address': destinationAddress,
          if (destinationPostalCode != null) 'destination_postal_code': destinationPostalCode,
          if (notes != null) 'notes': notes,
          'payment_method': paymentMethod,
        },
      );

      if (response.statusCode == 201 && response.data != null) {
        return response.data as Map<String, dynamic>;
      }
      throw Exception('Gagal membuat pesanan');
    } on DioException catch (e) {
      throw Exception(e.response?.data['message'] ?? 'Gagal membuat pesanan');
    }
  }

  // GET /api/v1/shop/orders/buyer - Pesanan yang dibeli
  Future<List<ShopOrderModel>> getBuyerOrders() async {
    try {
      final response = await _dio.get('/v1/shop/orders/buyer');
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data['data'];
        final list = (data is Map && data['data'] is List)
            ? data['data'] as List
            : (data is List ? data : []);
        return list.map((item) => ShopOrderModel.fromJson(item as Map<String, dynamic>)).toList();
      }
      return [];
    } on DioException catch (e) {
      throw Exception(e.response?.data['message'] ?? 'Gagal mengambil daftar pesanan pembeli');
    }
  }

  // GET /api/v1/shop/orders/seller - Pesanan yang dijual
  Future<List<ShopOrderModel>> getSellerOrders() async {
    try {
      final response = await _dio.get('/v1/shop/orders/seller');
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data['data'];
        final list = (data is Map && data['data'] is List)
            ? data['data'] as List
            : (data is List ? data : []);
        return list.map((item) => ShopOrderModel.fromJson(item as Map<String, dynamic>)).toList();
      }
      return [];
    } on DioException catch (e) {
      throw Exception(e.response?.data['message'] ?? 'Gagal mengambil daftar pesanan penjual');
    }
  }

  // POST /api/v1/shop/orders/{id}/verify-handshake - Verifikasi PIN 4 digit oleh penjual
  Future<Map<String, dynamic>> verifyHandshakePin(dynamic orderId, String pin) async {
    try {
      final response = await _dio.post(
        '/v1/shop/orders/$orderId/verify-handshake',
        data: {'pin': pin},
      );
      if (response.statusCode == 200 && response.data != null) {
        return response.data as Map<String, dynamic>;
      }
      throw Exception('Gagal memverifikasi PIN');
    } on DioException catch (e) {
      throw Exception(e.response?.data['message'] ?? 'PIN Serah Terima salah');
    }
  }

  // GET /api/v1/payment/active-gateway - Info gateway pembayaran aktif (Midtrans / Duitku)
  Future<Map<String, dynamic>> getActivePaymentGateway() async {
    try {
      final response = await _dio.get('/v1/payment/active-gateway');
      if (response.statusCode == 200 && response.data != null) {
        return (response.data['data'] as Map<String, dynamic>?) ?? {};
      }
      return {
        'provider': 'DUITKU',
        'display_name': 'Duitku',
        'environment': 'sandbox',
        'platform_fee': 1500.0,
      };
    } on DioException {
      return {
        'provider': 'DUITKU',
        'display_name': 'Duitku',
        'environment': 'sandbox',
        'platform_fee': 1500.0,
      };
    }
  }

  // GET /api/v1/payment/duitku/check-status/{orderNumber} - Cek status pembayaran (Midtrans / Duitku)
  Future<Map<String, dynamic>> checkDuitkuPaymentStatus(String orderNumber) async {
    try {
      final response = await _dio.get('/v1/payment/duitku/check-status/$orderNumber');
      if (response.statusCode == 200 && response.data != null) {
        return response.data as Map<String, dynamic>;
      }
      throw Exception('Gagal memeriksa status pembayaran');
    } on DioException catch (e) {
      throw Exception(e.response?.data['message'] ?? 'Gagal memeriksa status pembayaran');
    }
  }

  // POST /api/v1/payment/duitku/simulate-sandbox-pay/{orderNumber} - Pemicu simulasi pembayaran sandbox
  Future<Map<String, dynamic>> simulateSandboxPayment(String orderNumber) async {
    try {
      final response = await _dio.post('/v1/payment/duitku/simulate-sandbox-pay/$orderNumber');
      if (response.statusCode == 200 && response.data != null) {
        return response.data as Map<String, dynamic>;
      }
      throw Exception('Gagal memproses simulasi sandbox');
    } on DioException catch (e) {
      throw Exception(e.response?.data['message'] ?? 'Gagal memproses simulasi sandbox');
    }
  }

  // POST /api/v1/shop/orders/{id}/ship - Penjual memproses pengiriman kurir nasional
  Future<Map<String, dynamic>> shipOrder(dynamic orderId) async {
    try {
      final response = await _dio.post('/v1/shop/orders/$orderId/ship');
      if (response.statusCode == 200 && response.data != null) {
        return response.data as Map<String, dynamic>;
      }
      throw Exception('Gagal memproses pengiriman kurir');
    } on DioException catch (e) {
      throw Exception(e.response?.data['message'] ?? 'Gagal memproses pengiriman kurir');
    }
  }

  // GET /api/v1/shop/orders/{id}/tracking - Pelacakan status pengiriman
  Future<Map<String, dynamic>> getOrderTracking(
    dynamic orderId, {
    bool force = false,
  }) async {
    try {
      final response = await _dio.get(
        '/v1/shop/orders/$orderId/tracking',
        queryParameters: force ? {'force': 1} : null,
      );
      if (response.statusCode == 200 && response.data != null) {
        return (response.data['data'] as Map<String, dynamic>?) ?? {};
      }
      throw Exception('Gagal mengambil status pelacakan');
    } on DioException catch (e) {
      throw Exception(e.response?.data['message'] ?? 'Gagal mengambil status pelacakan');
    }
  }

  // POST /api/v1/shop/orders/{id}/confirm-delivery - Pembeli konfirmasi paket diterima
  Future<Map<String, dynamic>> confirmDelivery(dynamic orderId) async {
    try {
      final response = await _dio.post('/v1/shop/orders/$orderId/confirm-delivery');
      if (response.statusCode == 200 && response.data != null) {
        return response.data as Map<String, dynamic>;
      }
      throw Exception('Gagal mengonfirmasi penerimaan paket');
    } on DioException catch (e) {
      throw Exception(e.response?.data['message'] ?? 'Gagal mengonfirmasi penerimaan paket');
    }
  }

  // POST /api/v1/shop/orders/{id}/cancel - Batalkan pesanan
  Future<void> cancelOrder(dynamic orderId) async {
    try {
      final response = await _dio.post('/v1/shop/orders/$orderId/cancel');
      if (response.statusCode != 200) {
        throw Exception('Gagal membatalkan pesanan');
      }
    } on DioException catch (e) {
      throw Exception(e.response?.data['message'] ?? 'Gagal membatalkan pesanan');
    }
  }
}
