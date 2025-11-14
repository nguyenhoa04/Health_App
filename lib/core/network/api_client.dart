import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'api_config.dart';
import 'api_exception.dart';

class ApiClient {
  ApiClient({http.Client? httpClient})
    : _httpClient = httpClient ?? http.Client();

  final http.Client _httpClient;
  static const _defaultHeaders = {
    'Accept': 'application/json',
    'Content-Type': 'application/json',
  };
  static const _timeout = Duration(seconds: 15);

  Future<dynamic> get(String path, {Map<String, String>? headers}) {
    return _send(method: 'GET', path: path, headers: headers);
  }

  Future<dynamic> post(
    String path, {
    Map<String, dynamic>? data,
    Map<String, String>? headers,
  }) {
    return _send(method: 'POST', path: path, body: data, headers: headers);
  }

  Future<dynamic> put(
    String path, {
    Map<String, dynamic>? data,
    Map<String, String>? headers,
  }) {
    return _send(method: 'PUT', path: path, body: data, headers: headers);
  }

  Future<dynamic> delete(String path, {Map<String, String>? headers}) {
    return _send(method: 'DELETE', path: path, headers: headers);
  }

  Future<dynamic> _send({
    required String method,
    required String path,
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) async {
    final uri = Uri.parse('${ApiConfig.apiBaseUrl}$path');
    final requestHeaders = {
      ..._defaultHeaders,
      if (headers != null) ...headers,
    };
    final encodedBody = body != null ? jsonEncode(body) : null;

    http.Response response;

    try {
      switch (method) {
        case 'GET':
          response = await _httpClient
              .get(uri, headers: requestHeaders)
              .timeout(_timeout);
          break;
        case 'POST':
          response = await _httpClient
              .post(uri, headers: requestHeaders, body: encodedBody)
              .timeout(_timeout);
          break;
        case 'PUT':
          response = await _httpClient
              .put(uri, headers: requestHeaders, body: encodedBody)
              .timeout(_timeout);
          break;
        case 'DELETE':
          response = await _httpClient
              .delete(uri, headers: requestHeaders)
              .timeout(_timeout);
          break;
        default:
          throw ApiException(message: 'Unsupported HTTP method: $method');
      }
    } on TimeoutException {
      throw ApiException(message: 'Request to server timed out.');
    } catch (error) {
      throw ApiException(
        message: 'Unable to reach the server. Please try again.',
        details: error.toString(),
      );
    }

    return _handleResponse(response);
  }

  dynamic _handleResponse(http.Response response) {
    final statusCode = response.statusCode;
    final body = response.body;

    if (statusCode >= 200 && statusCode < 300) {
      if (body.isEmpty) return null;
      try {
        return jsonDecode(body);
      } catch (_) {
        return body;
      }
    }

    dynamic details;
    String message = 'Unexpected server error';

    if (body.isNotEmpty) {
      try {
        final decoded = jsonDecode(body);
        details = decoded;

        if (decoded is Map<String, dynamic>) {
          if (decoded['detail'] is String) {
            message = decoded['detail'] as String;
          } else if (decoded['message'] is String) {
            message = decoded['message'] as String;
          }
        } else {
          message = decoded.toString();
        }
      } catch (_) {
        message = body;
      }
    }

    throw ApiException(
      message: message,
      statusCode: statusCode,
      details: details,
    );
  }
}
