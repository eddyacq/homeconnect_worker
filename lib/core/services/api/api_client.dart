import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

/// Same backend as the client app — one Express API serves both.
class ApiClient {
  static const String baseUrl = 'https://homecare-api-hyrl.onrender.com';

  ApiClient._();
  static final ApiClient instance = ApiClient._();

  Future<Map<String, String>> _headers({bool withAuth = true}) async {
    final headers = {'Content-Type': 'application/json'};
    if (withAuth) {
      // forceRefresh: true — make sure we never send a stale/expired token
      // right after a fresh sign-in.
      final token = await FirebaseAuth.instance.currentUser?.getIdToken(true);
      if (token != null) headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  Future<Map<String, dynamic>> get(String path, {String tag = ''}) async {
    final label = tag.isEmpty ? path : '$tag -> $path';
    print('[$label] GET $baseUrl$path');

    try {
      final token = await FirebaseAuth.instance.currentUser?.getIdToken(true);
      print('[$label] token exists: ${token != null}, length: ${token?.length}');

      final response = await http
          .get(
        Uri.parse('$baseUrl$path'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
      )
          .timeout(const Duration(seconds: 30));

      print('[$label] status: ${response.statusCode}');
      print('[$label] body: ${response.body}');

      return _parse(response);
    } catch (e, st) {
      print('[$label] EXCEPTION: $e');
      print('[$label] STACK: $st');
      rethrow;
    }
  }

  Future<Map<String, dynamic>> post(String path, {Map<String, dynamic>? body, String tag = ''}) async {
    final label = tag.isEmpty ? path : '$tag -> $path';
    print('[$label] POST $baseUrl$path body=$body');

    try {
      final response = await http
          .post(
        Uri.parse('$baseUrl$path'),
        headers: await _headers(),
        body: jsonEncode(body ?? {}),
      )
          .timeout(const Duration(seconds: 30));

      print('[$label] status: ${response.statusCode}');
      print('[$label] body: ${response.body}');

      return _parse(response);
    } catch (e, st) {
      print('[$label] EXCEPTION: $e');
      print('[$label] STACK: $st');
      rethrow;
    }
  }

  Future<Map<String, dynamic>> patch(String path, {Map<String, dynamic>? body, String tag = ''}) async {
    final label = tag.isEmpty ? path : '$tag -> $path';
    print('[$label] PATCH $baseUrl$path body=$body');

    try {
      final response = await http
          .patch(
        Uri.parse('$baseUrl$path'),
        headers: await _headers(),
        body: jsonEncode(body ?? {}),
      )
          .timeout(const Duration(seconds: 30));

      print('[$label] status: ${response.statusCode}');
      print('[$label] body: ${response.body}');

      return _parse(response);
    } catch (e, st) {
      print('[$label] EXCEPTION: $e');
      print('[$label] STACK: $st');
      rethrow;
    }
  }

  Map<String, dynamic> _parse(http.Response response) {
    final decoded = response.body.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(response.body) as Map<String, dynamic>;

    if (response.statusCode >= 400) {
      final message = decoded['error']?['message'] as String? ?? 'Request failed';
      throw ApiException(message, statusCode: response.statusCode);
    }
    return decoded;
  }
}

class ApiException implements Exception {
  final String message;
  final int statusCode;
  ApiException(this.message, {required this.statusCode});

  @override
  String toString() => 'ApiException($statusCode): $message';
}