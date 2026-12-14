import 'package:dio/dio.dart';

String apiErrorMessage(Object error) {
  if (error is DioException) {
    final data = error.response?.data;
    if (data is Map<String, dynamic> && data['message'] is String) {
      return data['message'] as String;
    }
    if (error.response?.statusCode == 401) {
      return 'Adresse e-mail ou mot de passe invalide.';
    }
    if (error.message != null) return error.message!;
  }
  return error.toString();
}
