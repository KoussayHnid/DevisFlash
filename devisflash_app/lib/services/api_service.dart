import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../models/auth_user.dart';
import '../models/client.dart';
import '../models/quote.dart';
import '../models/quote_summary.dart';
import '../models/service_item.dart';
import 'api_config.dart';
import 'auth_service.dart';

class ApiService {
  ApiService({Dio? dio, AuthService? authService})
      : _dio = dio ??
            Dio(BaseOptions(
              baseUrl: apiBaseUrl,
              connectTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 15),
              headers: const {'Content-Type': 'application/json'},
            )),
        _authService = authService {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final token = _authService?.token;
          if (token != null) {
            options.headers['Authorization'] = 'Bearer $token';
          } else {
            options.headers.remove('Authorization');
          }
          handler.next(options);
        },
        onError: (error, handler) async {
          if (error.response?.statusCode == 401 &&
              _authService?.isAuthenticated == true) {
            await _authService!.logout();
          }
          handler.next(error);
        },
      ),
    );
  }

  final Dio _dio;
  final AuthService? _authService;

  Future<List<Client>> getClients() async {
    final response = await _dio.get<List<dynamic>>('/api/clients');
    return (response.data ?? [])
        .map((item) => Client.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<Client> createClient({
    required String fullName,
    required String phone,
    required String email,
    required String address,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/api/clients',
      data: {
        'fullName': fullName,
        'phone': phone,
        'email': email,
        'address': address,
      },
    );
    return Client.fromJson(response.data!);
  }

  Future<void> updateClient(
    int id, {
    required String fullName,
    required String phone,
    required String email,
    required String address,
  }) async {
    await _dio.put<void>(
      '/api/clients/$id',
      data: {
        'fullName': fullName,
        'phone': phone,
        'email': email,
        'address': address,
      },
    );
  }

  Future<void> deleteClient(int id) async {
    await _dio.delete<void>('/api/clients/$id');
  }

  Future<List<ServiceItem>> getServiceItems() async {
    final response = await _dio.get<List<dynamic>>('/api/serviceitems');
    return (response.data ?? [])
        .map((item) => ServiceItem.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<ServiceItem> createServiceItem({
    required String title,
    required String description,
    required double unitPriceHT,
    required double defaultVatRate,
    required String unit,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/api/serviceitems',
      data: {
        'title': title,
        'description': description,
        'unitPriceHT': unitPriceHT,
        'defaultVatRate': defaultVatRate,
        'unit': unit,
      },
    );
    return ServiceItem.fromJson(response.data!);
  }

  Future<void> deleteServiceItem(int id) async {
    await _dio.delete<void>('/api/serviceitems/$id');
  }

  Future<void> updateServiceItem(
    int id, {
    required String title,
    required String description,
    required double unitPriceHT,
    required double defaultVatRate,
    required String unit,
  }) async {
    await _dio.put<void>(
      '/api/serviceitems/$id',
      data: {
        'title': title,
        'description': description,
        'unitPriceHT': unitPriceHT,
        'defaultVatRate': defaultVatRate,
        'unit': unit,
      },
    );
  }

  Future<List<Quote>> getQuotes() async {
    final response = await _dio.get<List<dynamic>>('/api/quotes');
    return (response.data ?? [])
        .map((item) => Quote.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<Uint8List> downloadQuotePdf(int quoteId) async {
    final response = await _dio.get<List<int>>(
      '/api/quotes/$quoteId/pdf',
      options: Options(responseType: ResponseType.bytes),
    );
    final bytes = response.data;
    if (bytes == null || bytes.isEmpty) {
      throw StateError('Le PDF du devis est vide ou indisponible.');
    }
    return Uint8List.fromList(bytes);
  }

  Future<AuthUser> getProfile() async {
    final response = await _dio.get<Map<String, dynamic>>('/api/auth/profile');
    return AuthUser.fromJson(response.data!);
  }

  Future<AuthUser> updateProfile({
    required String fullName,
    required String companyName,
    required String address,
    required String phone,
    required String email,
    required String taxId,
    required String currency,
    required String paymentTerms,
  }) async {
    final response = await _dio.put<Map<String, dynamic>>(
      '/api/auth/profile',
      data: {
        'fullName': fullName,
        'companyName': companyName,
        'address': address,
        'phone': phone,
        'email': email,
        'taxId': taxId,
        'currency': currency,
        'paymentTerms': paymentTerms,
      },
    );
    return AuthUser.fromJson(response.data!);
  }

  Future<QuoteSummary> getSummary() async {
    final response =
        await _dio.get<Map<String, dynamic>>('/api/quotes/summary');
    return QuoteSummary.fromJson(response.data!);
  }

  Future<Quote> createQuote({
    required int clientId,
    required List<Map<String, dynamic>> lines,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/api/quotes',
      data: {'clientId': clientId, 'lines': lines},
    );
    return Quote.fromJson(response.data!);
  }

  String publicQuoteUrl(String token) {
    final baseUrl = _dio.options.baseUrl.replaceFirst(RegExp(r'/$'), '');
    return '$baseUrl/q/$token';
  }
}
