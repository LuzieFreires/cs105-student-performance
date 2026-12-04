import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Address of the prediction API on Render. It can be changed in the app's Settings screen.
const String kDefaultApiUrl = 'https://cs105-student-performance-api.onrender.com';
const String _kPrefKey = 'api_base_url';

/// An error with a message that is safe to show to the user (never a stack trace).
class ApiException implements Exception {
  ApiException(this.message, {this.details = const []});
  final String message;
  final List<String> details;

  @override
  String toString() => message;
}

/// One reason behind a prediction, as returned by the API.
class Factor {
  Factor({required this.feature, required this.label, required this.value, required this.raises,
      required this.impact, required this.share});

  factory Factor.fromJson(Map<String, dynamic> j) => Factor(
        feature: j['feature'] as String,
        label: j['label'] as String,
        value: '${j['value']}',
        raises: j['effect'] == 'raises',
        impact: (j['impact'] as num).toDouble(),
        share: (j['share'] as num? ?? 0).toDouble(),
      );

  final String feature;
  final String label;
  final String value;
  final bool raises;
  final double impact;
  final double share; // this factor's share of the total explanation (0..1)
}

class PredictionResult {
  PredictionResult({required this.willFail, required this.probabilityFail, required this.threshold,
      required this.riskLevel, required this.message, required this.method, required this.factors,
      required this.disclaimer});

  factory PredictionResult.fromJson(Map<String, dynamic> j) => PredictionResult(
        willFail: j['prediction'] == 'Fail',
        probabilityFail: (j['probability_fail'] as num).toDouble(),
        threshold: (j['threshold'] as num).toDouble(),
        riskLevel: j['risk_level'] as String,
        message: j['message'] as String,
        method: j['explanation_method'] as String? ?? '',
        factors: (j['top_factors'] as List).map((f) => Factor.fromJson(f as Map<String, dynamic>)).toList(),
        disclaimer: j['disclaimer'] as String? ?? '',
      );

  final bool willFail;
  final double probabilityFail;
  final double threshold;
  final String riskLevel;
  final String message;
  final String method;
  final List<Factor> factors;
  final String disclaimer;
}

class ApiClient {
  String? _baseUrl;

  Future<String> baseUrl() async {
    if (_baseUrl != null) return _baseUrl!;
    final prefs = await SharedPreferences.getInstance();
    _baseUrl = prefs.getString(_kPrefKey) ?? kDefaultApiUrl;
    return _baseUrl!;
  }

  Future<void> setBaseUrl(String url) async {
    final clean = url.trim().replaceAll(RegExp(r'/+$'), '');
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kPrefKey, clean);
    _baseUrl = clean;
  }

  Future<void> resetBaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kPrefKey);
    _baseUrl = kDefaultApiUrl;
  }

  Future<Map<String, dynamic>> health() => _send('GET', '/health', timeout: const Duration(seconds: 75));

  Future<Map<String, dynamic>> modelInfo() => _send('GET', '/model-info', timeout: const Duration(seconds: 20));

  Future<PredictionResult> predict(Map<String, Object?> student) async {
    final data = await _send('POST', '/predict', body: student);
    try {
      return PredictionResult.fromJson(data);
    } catch (_) {
      throw ApiException('The server sent an unexpected answer. Please try again.');
    }
  }

  /// Sends a request and converts every kind of failure into a friendly ApiException.
  Future<Map<String, dynamic>> _send(String method, String path,
      {Map<String, Object?>? body, Duration timeout = const Duration(seconds: 90)}) async {
    try {
      final uri = Uri.parse('${await baseUrl()}$path');
      final response = method == 'POST'
          ? await http
              .post(uri, headers: {'Content-Type': 'application/json'}, body: jsonEncode(body))
              .timeout(timeout)
          : await http.get(uri).timeout(timeout);

      Map<String, dynamic> data = {};
      try {
        data = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      } catch (_) {
        // not JSON (e.g. an HTML error page) -> handled below by status code
      }

      if (response.statusCode == 200) return data;
      if (response.statusCode == 422) {
        final details = (data['details'] as List? ?? [])
            .map((d) => '${(d as Map)['label']}: ${d['message']}')
            .toList();
        throw ApiException(data['error'] as String? ?? 'Some inputs are invalid.', details: details);
      }
      if (response.statusCode == 502 || response.statusCode == 503) {
        throw ApiException('The prediction server is starting up. Please wait a few seconds and try again.');
      }
      throw ApiException(data['error'] as String? ??
          'The server returned an error (code ${response.statusCode}). Please try again.');
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw ApiException('The server took too long to respond. The free server may still be waking up, '
          'so please try again in a moment.');
    } on SocketException {
      throw ApiException('Cannot reach the prediction server. Check your internet connection.');
    } on http.ClientException {
      throw ApiException('Cannot reach the prediction server. Check your internet connection.');
    } on FormatException {
      throw ApiException('The server address in Settings is not valid.');
    } catch (_) {
      throw ApiException('Something went wrong. Please try again.');
    }
  }
}
