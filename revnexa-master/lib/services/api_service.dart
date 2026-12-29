import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config/api_config.dart';
import '../models/models.dart';

class ApiException implements Exception {
  ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class ApiService {
  ApiService._();

  static final ApiService instance = ApiService._();

  static const String _tokenKey = 'revnexa_auth_token';
  static const Duration _timeout = Duration(seconds: 15);

  String? _token;
  UserModel? _currentUser;
  bool _initialized = false;

  String? get token => _token;
  UserModel? get currentUser => _currentUser;
  bool get isAuthenticated => _token != null && _token!.isNotEmpty;

  Future<void> init() async {
    if (_initialized) return;
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString(_tokenKey);
    _initialized = true;
  }

  Future<void> _saveToken(String token) async {
    _token = token;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
  }

  Future<void> logout() async {
    _token = null;
    _currentUser = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
  }

  Map<String, String> _headers({bool auth = true}) {
    final headers = <String, String>{
      'Content-Type': 'application/json; charset=UTF-8',
      'Accept': 'application/json',
    };
    if (auth && _token != null && _token!.isNotEmpty) {
      headers['Authorization'] = 'Bearer $_token';
    }
    return headers;
  }

  Uri _uri(String path, [Map<String, String>? queryParameters]) {
    final base = Uri.parse('${ApiConfig.baseUrl}$path');
    if (queryParameters == null || queryParameters.isEmpty) return base;
    return base.replace(queryParameters: queryParameters);
  }

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? queryParameters,
    bool auth = true,
  }) async {
    await init();
    final uri = _uri(path, queryParameters);
    final headers = _headers(auth: auth);

    late http.Response response;
    try {
      switch (method) {
        case 'GET':
          response = await http.get(uri, headers: headers).timeout(_timeout);
        case 'POST':
          response = await http
              .post(uri, headers: headers, body: jsonEncode(body ?? const {}))
              .timeout(_timeout);
        case 'PUT':
          response = await http
              .put(uri, headers: headers, body: jsonEncode(body ?? const {}))
              .timeout(_timeout);
        case 'PATCH':
          response = await http
              .patch(uri, headers: headers, body: jsonEncode(body ?? const {}))
              .timeout(_timeout);
        case 'DELETE':
          response =
              await http.delete(uri, headers: headers).timeout(_timeout);
        default:
          throw ApiException('Unsupported HTTP method: $method');
      }
    } on TimeoutException {
      throw ApiException(
        'Request timed out. Check that revenza-backend is running at ${ApiConfig.baseUrl}.',
      );
    } on SocketException {
      throw ApiException(
        'Cannot reach server at ${ApiConfig.baseUrl}. Make sure revenza-backend is running.',
      );
    } on http.ClientException {
      throw ApiException(
        'Network error while connecting to ${ApiConfig.baseUrl}.',
      );
    }

    Map<String, dynamic> decoded;
    try {
      final raw = jsonDecode(response.body);
      decoded = raw is Map<String, dynamic> ? raw : <String, dynamic>{};
    } catch (_) {
      decoded = <String, dynamic>{};
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded;
    }

    final message = (decoded['message'] ??
            'Request failed (status ${response.statusCode})')
        .toString();
    throw ApiException(message, statusCode: response.statusCode);
  }

  // ---------------------------------------------------------------------------
  // Health
  // ---------------------------------------------------------------------------

  Future<bool> checkHealth() async {
    try {
      final data = await _request('GET', '/health', auth: false);
      return data['success'] == true;
    } catch (_) {
      return false;
    }
  }

  // ---------------------------------------------------------------------------
  // Auth & Email Verification
  // ---------------------------------------------------------------------------

  Future<OtpResponseModel> register({
    required String name,
    required String email,
    required String password,
    required String confirmPassword,
  }) async {
    final data = await _request(
      'POST',
      '/auth/register',
      auth: false,
      body: {
        'name': name.trim(),
        'email': email.trim(),
        'password': password,
        'confirmPassword': confirmPassword,
      },
    );

    final token = data['token']?.toString();
    if (token != null && token.isNotEmpty) {
      await _saveToken(token);
    }

    UserModel? user;
    if (data['user'] is Map<String, dynamic>) {
      user = UserModel.fromJson(data['user'] as Map<String, dynamic>);
      _currentUser = user;
    }

    return OtpResponseModel(
      message: (data['message'] ?? 'Account created.').toString(),
      verificationCode: data['verificationCode']?.toString(),
      expiresInSeconds: (data['expiresInSeconds'] as num?)?.toInt() ?? 300,
      user: user,
    );
  }

  Future<UserModel> verifyEmail({
    required String email,
    required String code,
  }) async {
    final data = await _request(
      'POST',
      '/auth/verify-email',
      auth: false,
      body: {
        'email': email.trim(),
        'code': code.trim(),
      },
    );

    final token = data['token']?.toString();
    if (token != null && token.isNotEmpty) {
      await _saveToken(token);
    }

    final user = UserModel.fromJson(
      (data['user'] as Map<String, dynamic>?) ?? const {},
    );
    _currentUser = user;
    return user;
  }

  Future<OtpResponseModel> resendCode({
    required String email,
    String purpose = 'verify',
  }) async {
    final data = await _request(
      'POST',
      '/auth/resend-code',
      auth: false,
      body: {
        'email': email.trim(),
        'purpose': purpose,
      },
    );

    return OtpResponseModel(
      message: (data['message'] ?? 'A new verification code has been generated.')
          .toString(),
      verificationCode: data['verificationCode']?.toString(),
      expiresInSeconds: (data['expiresInSeconds'] as num?)?.toInt() ?? 300,
    );
  }

  Future<LoginResultModel> login({
    required String email,
    required String password,
  }) async {
    final data = await _request(
      'POST',
      '/auth/login',
      auth: false,
      body: {
        'email': email.trim(),
        'password': password,
      },
    );

    if (data['requiresVerification'] == true) {
      return LoginResultModel(
        requiresVerification: true,
        email: (data['email'] ?? email.trim()).toString(),
        message: (data['message'] ??
                'Please verify your email. A 6-digit OTP has been sent.')
            .toString(),
        expiresInSeconds: (data['expiresInSeconds'] as num?)?.toInt() ?? 300,
      );
    }

    final token = data['token']?.toString();
    if (token != null && token.isNotEmpty) {
      await _saveToken(token);
    }

    final user = UserModel.fromJson(
      (data['user'] as Map<String, dynamic>?) ?? const {},
    );
    _currentUser = user;
    return LoginResultModel(
      requiresVerification: false,
      email: user.email,
      message: (data['message'] ?? 'Signed in successfully').toString(),
      user: user,
    );
  }

  Future<OtpResponseModel> forgotPassword({required String email}) async {
    final data = await _request(
      'POST',
      '/auth/forgot-password',
      auth: false,
      body: {'email': email.trim()},
    );

    return OtpResponseModel(
      message: (data['message'] ?? 'Password reset code generated.').toString(),
      verificationCode: data['verificationCode']?.toString(),
      expiresInSeconds: (data['expiresInSeconds'] as num?)?.toInt() ?? 300,
    );
  }

  Future<void> verifyResetCode({
    required String email,
    required String code,
  }) async {
    await _request(
      'POST',
      '/auth/verify-reset-code',
      auth: false,
      body: {
        'email': email.trim(),
        'code': code.trim(),
      },
    );
  }

  Future<String> resetPassword({
    required String email,
    required String code,
    required String newPassword,
    required String confirmPassword,
  }) async {
    final data = await _request(
      'POST',
      '/auth/reset-password',
      auth: false,
      body: {
        'email': email.trim(),
        'code': code.trim(),
        'newPassword': newPassword,
        'confirmPassword': confirmPassword,
      },
    );
    return (data['message'] ?? 'Password reset successfully!').toString();
  }

  Future<String> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final data = await _request(
      'PUT',
      '/auth/change-password',
      body: {
        'currentPassword': currentPassword,
        'newPassword': newPassword,
      },
    );

    final token = data['token']?.toString();
    if (token != null && token.isNotEmpty) {
      await _saveToken(token);
    }

    return (data['message'] ?? 'Password updated.').toString();
  }

  Future<UserModel> getMe() async {
    final data = await _request('GET', '/auth/me');
    final user = UserModel.fromJson(
      (data['user'] as Map<String, dynamic>?) ?? const {},
    );
    _currentUser = user;
    return user;
  }

  // ---------------------------------------------------------------------------
  // Dashboard
  // ---------------------------------------------------------------------------

  Future<DashboardDataModel> getDashboard() async {
    final data = await _request('GET', '/dashboard');
    final dashboard = DashboardDataModel.fromJson(
      (data['dashboard'] as Map<String, dynamic>?) ?? const {},
    );
    _currentUser = dashboard.user;
    return dashboard;
  }

  // ---------------------------------------------------------------------------
  // Reviews
  // ---------------------------------------------------------------------------

  Future<List<ReviewSampleModel>> getSamples() async {
    final data = await _request('GET', '/reviews/samples', auth: false);
    final raw = data['samples'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(ReviewSampleModel.fromJson)
        .toList();
  }

  Future<ReviewAnalysisModel> analyzeReview({
    required String productName,
    required String category,
    required String reviewText,
    bool isSaved = true,
  }) async {
    final data = await _request(
      'POST',
      '/reviews/analyze',
      body: {
        'productName': productName.trim().isEmpty
            ? 'Untitled Product'
            : productName.trim(),
        'category': category,
        'reviewText': reviewText.trim(),
        'isSaved': isSaved,
      },
    );

    return ReviewAnalysisModel.fromJson(
      (data['analysis'] as Map<String, dynamic>?) ?? const {},
    );
  }

  Future<List<ReviewAnalysisModel>> getReviews({
    String? search,
    String? type,
    String? category,
    bool savedOnly = false,
  }) async {
    final params = <String, String>{};
    if (search != null && search.trim().isNotEmpty) {
      params['search'] = search.trim();
    }
    if (type != null && type.isNotEmpty && type != 'All') {
      params['type'] = type;
    }
    if (category != null && category.isNotEmpty && category != 'All') {
      params['category'] = category;
    }
    if (savedOnly) {
      params['savedOnly'] = 'true';
    }

    final data = await _request('GET', '/reviews', queryParameters: params);
    final raw = data['reviews'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(ReviewAnalysisModel.fromJson)
        .toList();
  }

  Future<ReviewAnalysisModel> getReviewById(String id) async {
    final data = await _request('GET', '/reviews/$id');
    return ReviewAnalysisModel.fromJson(
      (data['analysis'] as Map<String, dynamic>?) ?? const {},
    );
  }

  Future<ReviewAnalysisModel> toggleSaveReview(
    String id, {
    bool? isSaved,
  }) async {
    final data = await _request(
      'PATCH',
      '/reviews/$id/save',
      body: isSaved == null ? const {} : {'isSaved': isSaved},
    );
    return ReviewAnalysisModel.fromJson(
      (data['analysis'] as Map<String, dynamic>?) ?? const {},
    );
  }

  Future<void> deleteReview(String id) async {
    await _request('DELETE', '/reviews/$id');
  }

  // ---------------------------------------------------------------------------
  // Profile & Preferences
  // ---------------------------------------------------------------------------

  Future<({UserModel user, int totalScans})> getProfile() async {
    final data = await _request('GET', '/profile');
    final user = UserModel.fromJson(
      (data['user'] as Map<String, dynamic>?) ?? const {},
    );
    _currentUser = user;
    final totalScans = (data['totalScans'] as num?)?.toInt() ?? 0;
    return (user: user, totalScans: totalScans);
  }

  Future<UserModel> updateProfile({
    required String name,
    required String email,
  }) async {
    final data = await _request(
      'PUT',
      '/profile',
      body: {
        'name': name.trim(),
        'email': email.trim(),
      },
    );
    final user = UserModel.fromJson(
      (data['user'] as Map<String, dynamic>?) ?? const {},
    );
    _currentUser = user;
    return user;
  }

  Future<UserModel> updatePreferences({
    required bool suspiciousAlertsEnabled,
  }) async {
    final data = await _request(
      'PUT',
      '/profile/preferences',
      body: {'suspiciousAlertsEnabled': suspiciousAlertsEnabled},
    );
    final user = UserModel.fromJson(
      (data['user'] as Map<String, dynamic>?) ?? const {},
    );
    _currentUser = user;
    return user;
  }

  Future<void> deleteAccount() async {
    await _request('DELETE', '/profile');
    await logout();
  }
}
