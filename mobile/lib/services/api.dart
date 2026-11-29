import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class Api {
  static const String baseUrl = 'https://backend.kompasdesa.site/api';

  static Future<String?> get token async =>
      (await SharedPreferences.getInstance()).getString('token');

  static Future<void> saveSession(String value, Map<String, dynamic> user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', value);
    await prefs.setString('user', jsonEncode(user));
  }

  static Future<Map<String, dynamic>?> get savedUser async {
    final raw = (await SharedPreferences.getInstance()).getString('user');
    if (raw == null) return null;
    return Map<String, dynamic>.from(jsonDecode(raw));
  }

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    await prefs.remove('user');
  }

  static Future<dynamic> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    bool auth = true,
  }) async {
    final uri = Uri.parse('$baseUrl$path');
    final headers = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    };
    if (auth) {
      final value = await token;
      if (value != null) headers['Authorization'] = 'Bearer $value';
    }

    late http.Response response;
    switch (method) {
      case 'GET':
        response = await http.get(uri, headers: headers);
        break;
      case 'POST':
        response = await http.post(uri, headers: headers, body: jsonEncode(body ?? {}));
        break;
      case 'PUT':
        response = await http.put(uri, headers: headers, body: jsonEncode(body ?? {}));
        break;
      case 'PATCH':
        response = await http.patch(uri, headers: headers, body: jsonEncode(body ?? {}));
        break;
      case 'DELETE':
        response = await http.delete(uri, headers: headers);
        break;
      default:
        throw Exception('HTTP method tidak didukung');
    }

    dynamic data;
    try {
      data = response.body.isEmpty ? {} : jsonDecode(response.body);
    } catch (_) {
      data = {'error': 'Response server tidak valid'};
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(data is Map ? data['error'] ?? 'Request gagal' : 'Request gagal');
    }
    return data;
  }

  // AUTH
  static Future<Map<String, dynamic>> login(String email, String password) async =>
      Map<String, dynamic>.from(await _request('POST', '/auth/login',
          auth: false, body: {'email': email, 'password': password}));

  static Future<Map<String, dynamic>> register(
    String nama, String email, String password, String role,
  ) async => Map<String, dynamic>.from(await _request('POST', '/auth/register',
      auth: false, body: {'nama': nama, 'email': email, 'password': password, 'role': role}));

  // USER
  static Future<Map<String, dynamic>> profile() async =>
      Map<String, dynamic>.from(await _request('GET', '/users/profile'));

  static Future<dynamic> updateProfile(Map<String, dynamic> data) =>
      _request('PUT', '/users/profile', body: data);

  static Future<dynamic> uploadProfilePhoto(String base64Image) =>
      _request('POST', '/users/profile/photo', body: {'image': base64Image});

  // PRODUCTS & CATEGORIES
  static Future<List<dynamic>> products() async =>
      (await _request('GET', '/products'))['products'] ?? [];

  static Future<Map<String, dynamic>> product(int id) async =>
      Map<String, dynamic>.from((await _request('GET', '/products/$id'))['product']);

  static Future<List<dynamic>> categories() async =>
      (await _request('GET', '/categories'))['categories'] ?? [];

  static Future<dynamic> createCategory(String name, {String? description}) =>
      _request('POST', '/categories', body: {
        'nama_kategori': name, if (description != null) 'deskripsi': description,
      });

  static Future<dynamic> updateCategory(int id, Map<String, dynamic> data) =>
      _request('PUT', '/categories/$id', body: data);

  static Future<dynamic> deleteCategory(int id) =>
      _request('DELETE', '/categories/$id');

  static Future<dynamic> uploadProductPhoto(String base64Image) =>
      _request('POST', '/products/upload-photo', body: {'image': base64Image});

  static Future<dynamic> createProduct(Map<String, dynamic> data) =>
      _request('POST', '/products', body: data);

  static Future<dynamic> updateProduct(int id, Map<String, dynamic> data) =>
      _request('PUT', '/products/$id', body: data);

  static Future<dynamic> deleteProduct(int id) =>
      _request('DELETE', '/products/$id');

  // CART
  static Future<Map<String, dynamic>> cart() async =>
      Map<String, dynamic>.from((await _request('GET', '/cart'))['cart']);

  static Future<dynamic> addToCart(int productId, num jumlah) =>
      _request('POST', '/cart/items', body: {'product_id': productId, 'jumlah': jumlah});

  static Future<dynamic> updateCartItem(int id, num jumlah) =>
      _request('PUT', '/cart/items/$id', body: {'jumlah': jumlah});

  static Future<dynamic> removeCartItem(int id) =>
      _request('DELETE', '/cart/items/$id');

  static Future<dynamic> clearCart() => _request('DELETE', '/cart');

  // ORDERS
  static Future<List<dynamic>> orders() async =>
      (await _request('GET', '/orders'))['orders'] ?? [];

  static Future<dynamic> checkout(String address) =>
      _request('POST', '/orders', body: {'alamat_pengiriman': address});

  static Future<Map<String, dynamic>> order(int id) async =>
      Map<String, dynamic>.from((await _request('GET', '/orders/$id'))['order']);

  static Future<dynamic> updateOrderStatus(int id, String status) =>
      _request('PATCH', '/orders/$id/status', body: {'status': status});

  static Future<dynamic> cancelOrder(int id) =>
      _request('PATCH', '/orders/$id/cancel');

  // NEGOTIATIONS
  static Future<List<dynamic>> negotiations() async =>
      (await _request('GET', '/negotiations'))['negotiations'] ?? [];

  static Future<dynamic> createNegotiation({
    required int productId, required num price, required num quantity, String? message,
  }) => _request('POST', '/negotiations', body: {
    'product_id': productId, 'price': price, 'quantity': quantity, 'message': message,
  });

  static Future<Map<String, dynamic>> negotiation(int id) async =>
      Map<String, dynamic>.from((await _request('GET', '/negotiations/$id'))['negotiation']);

  static Future<dynamic> counterNegotiation(
    int id, num price, num quantity, String? message,
  ) => _request('POST', '/negotiations/$id/counter', body: {
    'price': price, 'quantity': quantity, 'message': message,
  });

  static Future<dynamic> acceptNegotiation(int id) =>
      _request('PATCH', '/negotiations/$id/accept');

  static Future<dynamic> rejectNegotiation(int id) =>
      _request('PATCH', '/negotiations/$id/reject');

  static Future<dynamic> cancelNegotiation(int id) =>
      _request('PATCH', '/negotiations/$id/cancel');

  static Future<dynamic> negotiationToCart(int id) =>
      _request('POST', '/negotiations/$id/add-to-cart');

  // CHAT
  static Future<List<dynamic>> chats() async =>
      (await _request('GET', '/chats'))['chats'] ?? [];

  static Future<dynamic> createChat({int? farmerId, int? buyerId}) =>
      _request('POST', '/chats', body: {
        if (farmerId != null) 'farmer_id': farmerId,
        if (buyerId != null) 'buyer_id': buyerId,
      });

  static Future<List<dynamic>> messages(int roomId) async =>
      (await _request('GET', '/chats/$roomId/messages'))['messages'] ?? [];

  static Future<dynamic> sendMessage(int roomId, String message) =>
      _request('POST', '/chats/$roomId/messages', body: {'message': message});

  static Future<dynamic> markChatRead(int roomId) =>
      _request('PATCH', '/chats/$roomId/read');

  // PAYMENT & FARMER DASHBOARD
  static Future<dynamic> createPayment(int orderId) =>
      _request('POST', '/payments', body: {'order_id': orderId});

  static Future<dynamic> payment(int id) => _request('GET', '/payments/$id');

  static Future<Map<String, dynamic>> farmerDashboard() async =>
      Map<String, dynamic>.from((await _request('GET', '/dashboard'))['dashboard']);
}
