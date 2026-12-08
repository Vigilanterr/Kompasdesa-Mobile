import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../widgets/shared/common.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  const ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class Api {
  static const String baseUrl = 'https://backend.kompasdesa.site/api';
  static const Duration timeout = Duration(seconds: 15);

  static Future<String?> get token async =>
      (await SharedPreferences.getInstance()).getString('token');

  static Future<void> saveSession(
    String value,
    Map<String, dynamic> user,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', value);
    await prefs.setString('user', jsonEncode(user));
  }

  static Future<Map<String, dynamic>?> get savedUser async {
    final raw = (await SharedPreferences.getInstance()).getString('user');
    if (raw == null) return null;
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map ? Map<String, dynamic>.from(decoded) : null;
    } catch (_) {
      return null;
    }
  }

  static Future<String?> get role async =>
      (await savedUser)?['role']?.toString();

  static Future<bool> get hasSession async {
    final value = await token;
    return value != null && value.isNotEmpty && (await role) != null;
  }

  static Future<void> clearLocalSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    await prefs.remove('user');
  }

  static Future<void> logout() => clearLocalSession();

  static Future<dynamic> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? query,
    bool auth = true,
    String? bearerToken,
    bool clearSessionOn401 = true,
    Duration timeout = const Duration(seconds: 15),
  }) async {
    Map<String, String>? params;
    if (query != null && query.isNotEmpty) {
      params = Map<String, String>.from(query)
        ..removeWhere((key, value) => value.isEmpty);
      if (params.isEmpty) params = null;
    }
    final uri = Uri.parse('$baseUrl$path').replace(queryParameters: params);
    final headers = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    };
    final bearer = bearerToken ?? (auth ? await token : null);
    if (bearer != null && bearer.isNotEmpty) {
      headers['Authorization'] = 'Bearer $bearer';
    }

    late http.Response response;
    try {
      final client = http.Client();
      try {
        final payload = body == null ? null : jsonEncode(body);
        switch (method) {
          case 'GET':
            response = await client.get(uri, headers: headers).timeout(timeout);
            break;
          case 'POST':
            response = await client
                .post(uri, headers: headers, body: payload)
                .timeout(timeout);
            break;
          case 'PUT':
            response = await client
                .put(uri, headers: headers, body: payload)
                .timeout(timeout);
            break;
          case 'PATCH':
            response = await client
                .patch(uri, headers: headers, body: payload)
                .timeout(timeout);
            break;
          case 'DELETE':
            response = await client
                .delete(uri, headers: headers)
                .timeout(timeout);
            break;
          default:
            throw ApiException('Metode HTTP tidak didukung');
        }
      } finally {
        client.close();
      }
    } on ApiException {
      rethrow;
    } on http.ClientException {
      throw const ApiException(
        'Koneksi ke server gagal. Periksa jaringan Anda.',
      );
    } on TimeoutException catch (_) {
      throw const ApiException('Server tidak merespons. Coba lagi nanti.');
    } on Object {
      throw const ApiException('Permintaan gagal. Silakan coba lagi.');
    }

    dynamic data;
    if (response.body.isNotEmpty) {
      try {
        data = jsonDecode(response.body);
      } catch (_) {
        if (response.statusCode >= 200 && response.statusCode < 300) {
          return <String, dynamic>{};
        }
        throw const ApiException('Respons server tidak valid.');
      }
    } else {
      data = <String, dynamic>{};
    }

    if (response.statusCode == 401) {
      if (clearSessionOn401 && auth && bearerToken == null) {
        await logout();
      }
      throw const ApiException('Session berakhir. Silakan masuk kembali.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = data is Map
          ? (data['error'] ?? data['message'])?.toString()
          : null;
      throw ApiException(
        message ?? 'Permintaan gagal (${response.statusCode}).',
        statusCode: response.statusCode,
      );
    }
    return data;
  }

  static Map<String, dynamic> _map(dynamic value) =>
      value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

  static List<dynamic> _list(dynamic value) =>
      value is List ? List<dynamic>.from(value) : <dynamic>[];

  // AUTH
  static Future<Map<String, dynamic>> login(String email, String password) =>
      _request(
        'POST',
        '/auth/login',
        auth: false,
        body: {'email': email, 'password': password},
      ).then(_map);

  static Future<Map<String, dynamic>> exchangeClerkSession(String clerkToken) =>
      _request(
        'POST',
        '/auth/clerk/exchange',
        auth: false,
        bearerToken: clerkToken,
        clearSessionOn401: false,
      ).then(_map);

  static Future<Map<String, dynamic>> completeClerkRegistration({
    required String clerkToken,
    required String role,
    String? nama,
  }) => _request(
    'POST',
    '/auth/clerk/complete-registration',
    auth: false,
    bearerToken: clerkToken,
    clearSessionOn401: false,
    body: {
      'role': role,
      if (nama != null && nama.trim().isNotEmpty) 'nama': nama.trim(),
    },
  ).then(_map);

  static Future<Map<String, dynamic>> register(
    String displayName,
    String email,
    String password,
    String role,
  ) => _request(
    'POST',
    '/auth/register',
    auth: false,
    body: {
      'nama': displayName,
      'email': email,
      'password': password,
      'role': role,
    },
  ).then(_map);

  // USER / PROFILE
  static Future<Map<String, dynamic>> profile() async {
    final raw = await _request('GET', '/users/profile');
    final mapped = _map(raw);
    final user = mapped['user'];
    if (user == null) {
      throw const ApiException('User not found in response');
    }
    return _map(user);
  }

  static Future<Map<String, dynamic>> updateProfile(
    Map<String, dynamic> data,
  ) async {
    final raw = await _request('PUT', '/users/profile', body: data);
    return _map(raw);
  }

  // ponytail: upload langsung ke preset unsigned Cloudinary, add when backend env bisa di-set di Vercel.
  static const _cloudName = 'jtrzdjst';
  static const _uploadPreset = 'kompasdesa_mobile';

  static Future<String> _uploadPhoto(String dataUri, String folder) async {
    if (!dataUri.startsWith('data:image/') || !dataUri.contains(';base64,')) {
      throw const ApiException('Format foto tidak valid.');
    }
    late http.Response response;
    try {
      response = await http
          .post(
            Uri.https('api.cloudinary.com', '/v1_1/$_cloudName/image/upload'),
            body: {
              'file': dataUri,
              'upload_preset': _uploadPreset,
              'folder': 'kompasdesa/$folder',
            },
          )
          .timeout(const Duration(seconds: 60));
    } on TimeoutException {
      throw const ApiException('Upload foto timeout. Coba lagi.');
    } on Object {
      throw const ApiException('Upload foto gagal. Periksa jaringan Anda.');
    }
    late Map<String, dynamic> body;
    try {
      body = jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      throw ApiException(
        'Respon Cloudinary tidak valid',
        statusCode: response.statusCode,
      );
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message =
          body['error']?['message']?.toString() ??
          'Gagal mengupload foto ke Cloudinary';
      throw ApiException(message, statusCode: response.statusCode);
    }
    final url = body['secure_url']?.toString();
    if (url == null || url.isEmpty) {
      throw const ApiException('URL foto tidak diterima Cloudinary.');
    }
    return url;
  }

  static Future<dynamic> uploadProfilePhoto(String base64Image) async {
    final url = await _uploadPhoto(base64Image, 'users');
    return updateProfile({'profile_image': url});
  }

  static Future<String> uploadGenericPhoto(
    String base64Image, {
    String folder = 'general',
  }) => _uploadPhoto(base64Image, folder);

  // PRODUCTS & CATEGORIES
  static Future<Map<String, dynamic>> productPage({
    String? search,
    int? categoryId,
    int? farmerId,
    String? location,
    num? minPrice,
    num? maxPrice,
    num? minRating,
    String? status,
    String sort = 'newest',
    int page = 1,
    int limit = 50,
  }) => _request(
    'GET',
    '/products',
    auth: false,
    query: {
      if (search != null) 'search': search,
      if (categoryId != null) 'category_id': '$categoryId',
      if (farmerId != null) 'farmer_id': '$farmerId',
      if (location != null && location.isNotEmpty) 'location': location,
      if (minPrice != null) 'min_price': '$minPrice',
      if (maxPrice != null) 'max_price': '$maxPrice',
      if (minRating != null) 'min_rating': '$minRating',
      if (status != null) 'status': status,
      'sort': sort,
      'page': '$page',
      'limit': '$limit',
    },
  ).then(_map);

  static Future<List<dynamic>> products() async =>
      _list((await productPage())['products']);

  static Future<Map<String, dynamic>> product(int id) => _request(
    'GET',
    '/products/$id',
    auth: false,
  ).then((r) => _map(_map(r)['product']));

  static Future<List<dynamic>> categories() async => _list(
    _map(await _request('GET', '/categories', auth: false))['categories'],
  );

  static Future<dynamic> createCategory(String name, {String? description}) =>
      _request(
        'POST',
        '/categories',
        body: {
          'nama_kategori': name,
          if (description != null) 'deskripsi': description,
        },
      );

  static Future<dynamic> updateCategory(int id, Map<String, dynamic> data) =>
      _request('PUT', '/categories/$id', body: data);

  static Future<dynamic> deleteCategory(int id) =>
      _request('DELETE', '/categories/$id');

  static Future<String> uploadProductPhoto(String base64Image) =>
      _uploadPhoto(base64Image, 'products');

  static Future<List<dynamic>> farmers({String? search}) async => _list(
    _map(
      await _request(
        'GET',
        '/users/farmers',
        auth: false,
        query: {if (search != null && search.isNotEmpty) 'search': search},
      ),
    )['farmers'],
  );

  static Future<dynamic> createProduct(Map<String, dynamic> data) =>
      _request('POST', '/products', body: data);

  static Future<dynamic> updateProduct(int id, Map<String, dynamic> data) =>
      _request('PUT', '/products/$id', body: data);

  static Future<dynamic> deleteProduct(int id) =>
      _request('DELETE', '/products/$id');

  // FARMER STORE
  static Future<Map<String, dynamic>> farmerProfile(int id) async {
    final data = _map(
      await _request('GET', '/farmers/profile/$id', auth: false),
    );
    return {
      'farmer': _map(data['farmer']),
      'farmerProfile': data['farmerProfile'] is Map
          ? Map<String, dynamic>.from(data['farmerProfile'])
          : <String, dynamic>{},
    };
  }

  static Future<dynamic> updateFarmerProfile(
    int id,
    Map<String, dynamic> data,
  ) => _request('PUT', '/farmers/profile/$id', body: data);

  static Future<List<dynamic>> farmerProducts(int id) async => _list(
    _map(
      await _request('GET', '/farmers/products', query: {'farmer_id': '$id'}),
    )['products'],
  );

  // HARVEST
  static Future<List<dynamic>> harvestSchedules(int farmerId) async => _list(
    _map(
      await _request(
        'GET',
        '/harvests',
        auth: false,
        query: {'farmer_id': '$farmerId'},
      ),
    )['harvestSchedules'],
  );

  static Future<dynamic> createHarvest(Map<String, dynamic> data) =>
      _request('POST', '/harvests', body: data);

  static Future<dynamic> updateHarvest(int id, Map<String, dynamic> data) =>
      _request('PUT', '/harvests/$id', body: data);

  static Future<dynamic> deleteHarvest(int id) =>
      _request('DELETE', '/harvests/$id');

  // CART
  static Future<Map<String, dynamic>> cart() async =>
      _map(_map(await _request('GET', '/cart'))['cart']);

  static Future<dynamic> addToCart(int productId, num jumlah) async {
    final result = await _request(
      'POST',
      '/cart/items',
      body: {'product_id': productId, 'jumlah': jumlah},
    );
    await CartCount.refresh();
    return result;
  }

  static Future<dynamic> updateCartItem(int id, num jumlah) async {
    final result = await _request(
      'PUT',
      '/cart/items/$id',
      body: {'jumlah': jumlah},
    );
    await CartCount.refresh();
    return result;
  }

  static Future<dynamic> removeCartItem(int id) async {
    final result = await _request('DELETE', '/cart/items/$id');
    await CartCount.refresh();
    return result;
  }

  static Future<dynamic> clearCart() async {
    final result = await _request('DELETE', '/cart');
    await CartCount.refresh();
    return result;
  }

  // ORDERS
  static Future<List<dynamic>> orders() async =>
      _list(_map(await _request('GET', '/orders'))['orders']);

  static Future<List<dynamic>> checkout(
    String address, {
    List<int>? selectedCartItems,
    List<Map<String, dynamic>>? shipping,
  }) async {
    final orders = _list(
      _map(
        await _request(
          'POST',
          '/orders',
          body: {
            'alamat_pengiriman': address,
            if (selectedCartItems != null) 'item_ids': selectedCartItems,
            if (shipping != null) 'shipping': shipping,
          },
        ),
      )['orders'],
    );
    await CartCount.refresh();
    return orders;
  }

  static Future<Map<String, dynamic>> order(int id) async =>
      _map(_map(await _request('GET', '/orders/$id'))['order']);

  static Future<dynamic> updateOrderStatus(int id, String status) =>
      _request('PATCH', '/orders/$id/status', body: {'status': status});

  static Future<dynamic> cancelOrder(int id) =>
      _request('PATCH', '/orders/$id/cancel');

  // NEGOTIATIONS
  static Future<List<dynamic>> negotiations() async =>
      _list(_map(await _request('GET', '/negotiations'))['negotiations']);

  static Future<dynamic> createNegotiation({
    required int productId,
    required num price,
    required num quantity,
    String? message,
  }) => _request(
    'POST',
    '/negotiations',
    body: {
      'product_id': productId,
      'price': price,
      'quantity': quantity,
      'message': message,
    },
  );

  static Future<Map<String, dynamic>> negotiation(int id) async =>
      _map(_map(await _request('GET', '/negotiations/$id'))['negotiation']);

  static Future<dynamic> counterNegotiation(
    int id,
    num price,
    num quantity,
    String? message,
  ) => _request(
    'POST',
    '/negotiations/$id/counter',
    body: {'price': price, 'quantity': quantity, 'message': message},
  );

  static Future<dynamic> acceptNegotiation(int id) =>
      _request('PATCH', '/negotiations/$id/accept');

  static Future<dynamic> rejectNegotiation(int id) =>
      _request('PATCH', '/negotiations/$id/reject');

  static Future<dynamic> cancelNegotiation(int id) =>
      _request('PATCH', '/negotiations/$id/cancel');

  static Future<dynamic> negotiationToCart(int id) async {
    final result = await _request('POST', '/negotiations/$id/add-to-cart');
    await CartCount.refresh();
    return result;
  }

  // CHAT
  static Future<List<dynamic>> chats() async =>
      _list(_map(await _request('GET', '/chats'))['chats']);

  static Future<dynamic> createChat({int? farmerId, int? buyerId}) => _request(
    'POST',
    '/chats',
    body: {
      if (farmerId != null) 'farmer_id': farmerId,
      if (buyerId != null) 'buyer_id': buyerId,
    },
  );

  static Future<Map<String, dynamic>> startChatWithFarmer(int farmerId) async =>
      _map(_map(await createChat(farmerId: farmerId))['chat']);

  static Future<Map<String, dynamic>> chatRoom(int id) async =>
      _map(_map(await _request('GET', '/chats/$id'))['chat']);

  static Future<Map<String, dynamic>> messages(
    int roomId, {
    int? beforeId,
  }) async {
    final data = _map(
      await _request(
        'GET',
        '/chats/$roomId/messages',
        query: {if (beforeId != null) 'before_id': '$beforeId'},
      ),
    );
    return {
      'messages': _list(data['messages']),
      'has_more': data['has_more'] == true,
    };
  }

  static Future<dynamic> sendMessage(int roomId, String message) =>
      _request('POST', '/chats/$roomId/messages', body: {'message': message});

  static Future<dynamic> markChatRead(int roomId) =>
      _request('PATCH', '/chats/$roomId/read');

  // PAYMENT & DASHBOARD
  static Future<dynamic> createPayment(int orderId) =>
      _request('POST', '/payments', body: {'order_id': orderId});

  static Future<Map<String, dynamic>> payment(int id) async =>
      _map(_map(await _request('GET', '/payments/$id')));

  static Future<Map<String, dynamic>> paymentByOrder(int orderId) async =>
      _map(await _request('GET', '/payments/order/$orderId'));

  // SHIPPING
  static Future<Map<String, dynamic>> shippingStatus() async =>
      _map(await _request('GET', '/shipping/status'));

  static Future<List<dynamic>> shippingCities(String query) async {
    final data = _map(
      await _request('GET', '/shipping/cities', query: {'q': query}),
    );
    return _list(data['cities']);
  }

  static Future<Map<String, dynamic>> shippingQuote({
    required List<int> itemIds,
    required int destinationCityId,
    String? courier,
  }) async => _map(
    await _request(
      'POST',
      '/shipping/quote',
      body: {
        'item_ids': itemIds,
        'destination_city_id': destinationCityId,
        if (courier != null) 'courier': courier,
      },
    ),
  );

  static Future<Map<String, dynamic>> pickupAddress() async =>
      _map(await _request('GET', '/shipping/pickup-address'));

  static Future<dynamic> savePickupAddress(Map<String, dynamic> body) =>
      _request('PUT', '/shipping/pickup-address', body: body);

  static Future<Map<String, dynamic>> farmerDashboard() async =>
      _map(_map(await _request('GET', '/dashboard'))['dashboard']);

  // REVIEWS
  static Future<dynamic> createReview({
    required int orderId,
    required int rating,
    String? comment,
    List<String> photoUrls = const [],
  }) => _request(
    'POST',
    '/reviews',
    body: {
      'order_id': orderId,
      'rating': rating,
      'komentar': comment,
      'foto_urls': photoUrls,
    },
  );

  static Future<Map<String, dynamic>> reviews({
    int? farmerId,
    int? productId,
  }) async {
    final data = _map(
      await _request(
        'GET',
        '/reviews',
        auth: false,
        query: {
          if (farmerId != null) 'farmer_id': '$farmerId',
          if (productId != null) 'product_id': '$productId',
        },
      ),
    );
    return {
      'reviews': _list(data['reviews']),
      'summary': _map(data['summary']),
    };
  }

  // NOTIFICATIONS
  static Future<List<dynamic>> notifications({
    String? type,
    int limit = 50,
  }) async => _list(
    _map(
      await _request(
        'GET',
        '/notifications',
        query: {if (type != null) 'type': type, 'limit': '$limit'},
      ),
    )['notifications'],
  );

  static Future<int> unreadCount() async =>
      int.tryParse(
        _map(
              await _request('GET', '/notifications/unread-count'),
            )['unread']?.toString() ??
            '',
      ) ??
      0;

  static Future<dynamic> markNotificationRead(int id) =>
      _request('PATCH', '/notifications/$id/read');

  static Future<dynamic> markAllNotificationsRead() =>
      _request('PATCH', '/notifications/read-all');

  // FARMER FEATURES
  static Future<Map<String, dynamic>> farmerAnalytics({int months = 6}) async =>
      _map(
        _map(
          await _request(
            'GET',
            '/farmers/analytics',
            query: {'months': '$months'},
          ),
        )['analytics'],
      );

  static Future<List<dynamic>> farmerSales({
    String? status,
    String? search,
    String? from,
    String? to,
  }) async => _list(
    _map(
      await _request(
        'GET',
        '/farmers/sales',
        query: {
          if (status != null && status.isNotEmpty) 'status': status,
          if (search != null && search.isNotEmpty) 'search': search,
          if (from != null && from.isNotEmpty) 'from': from,
          if (to != null && to.isNotEmpty) 'to': to,
        },
      ),
    )['sales'],
  );

  static Future<List<dynamic>> farmerBuyers({String? search}) async => _list(
    _map(
      await _request(
        'GET',
        '/farmers/buyers',
        query: {if (search != null && search.isNotEmpty) 'search': search},
      ),
    )['buyers'],
  );

  static Future<List<dynamic>> farmerPriceCommodities() async => _list(
    _map(await _request('GET', '/farmers/price-history'))['commodities'],
  );

  static Future<Map<String, dynamic>> farmerPriceHistory(int productId) async {
    final data = _map(
      await _request('GET', '/farmers/price-history/$productId'),
    );
    return {
      'product': _map(data['product']),
      'history': _list(data['history']),
    };
  }

  static Future<Map<String, dynamic>> farmerAchievements() async {
    final data = _map(await _request('GET', '/farmers/achievements'));
    return {
      'achievements': _list(data['achievements']),
      'summary': _map(data['summary']),
    };
  }

  static Future<Map<String, dynamic>?> farmerSalesTarget() async {
    final data = _map(await _request('GET', '/farmers/sales-target'));
    final target = data['target'];
    return target is Map ? Map<String, dynamic>.from(target) : null;
  }

  static Future<Map<String, dynamic>> saveSalesTarget({
    required num amount,
    required String periode,
  }) async => _map(
    await _request(
      'PUT',
      '/farmers/sales-target',
      body: {'target_amount': amount, 'periode': periode},
    ),
  );

  static Future<List<dynamic>> farmerNotes({
    String? search,
    String? tipe,
  }) async => _list(
    _map(
      await _request(
        'GET',
        '/farmers/notes',
        query: {
          if (search != null && search.isNotEmpty) 'search': search,
          if (tipe != null && tipe.isNotEmpty) 'tipe': tipe,
        },
      ),
    )['notes'],
  );

  static Future<dynamic> createFarmerNote(Map<String, dynamic> body) =>
      _request('POST', '/farmers/notes', body: body);

  static Future<dynamic> updateFarmerNote(int id, Map<String, dynamic> body) =>
      _request('PUT', '/farmers/notes/$id', body: body);

  static Future<dynamic> deleteFarmerNote(int id) =>
      _request('DELETE', '/farmers/notes/$id');
}
