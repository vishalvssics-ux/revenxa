import 'package:flutter/foundation.dart';

import '../models/models.dart';
import '../services/api_service.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider({ApiService? apiService})
      : _api = apiService ?? ApiService.instance;

  final ApiService _api;

  UserModel? _user;
  int _totalScans = 0;
  bool _isLoading = false;
  bool _isProfileLoading = false;
  bool _isSavingProfile = false;
  bool _isUpdatingPref = false;
  bool _isDeletingAccount = false;
  String? _errorMessage;

  UserModel? get user => _user;
  int get totalScans => _totalScans;
  bool get isAuthenticated => _api.isAuthenticated;
  bool get isLoading => _isLoading;
  bool get isProfileLoading => _isProfileLoading;
  bool get isSavingProfile => _isSavingProfile;
  bool get isUpdatingPref => _isUpdatingPref;
  bool get isDeletingAccount => _isDeletingAccount;
  String? get errorMessage => _errorMessage;
  String get initials => _user?.initials ?? 'U';

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  void syncUser(UserModel user) {
    _user = user;
    notifyListeners();
  }

  Future<bool> bootstrapSession() async {
    await _api.init();
    if (!_api.isAuthenticated) {
      _user = null;
      notifyListeners();
      return false;
    }

    try {
      _user = await _api.getMe();
      notifyListeners();
      return true;
    } catch (_) {
      await _api.logout();
      _user = null;
      _totalScans = 0;
      notifyListeners();
      return false;
    }
  }

  Future<LoginResultModel?> login({
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _api.login(email: email, password: password);
      if (!result.requiresVerification && result.user != null) {
        _user = result.user;
      }
      return result;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return null;
    } catch (_) {
      _errorMessage = 'Unable to sign in. Please try again.';
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<OtpResponseModel?> register({
    required String name,
    required String email,
    required String password,
    required String confirmPassword,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _api.register(
        name: name,
        email: email,
        password: password,
        confirmPassword: confirmPassword,
      );
      if (result.user != null) {
        _user = result.user;
      }
      return result;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return null;
    } catch (_) {
      _errorMessage = 'Registration failed. Please try again.';
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> verifyEmail({
    required String email,
    required String code,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _user = await _api.verifyEmail(email: email, code: code);
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (_) {
      _errorMessage = 'Verification failed. Please try again.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<OtpResponseModel?> resendCode({
    required String email,
    String purpose = 'verify',
  }) async {
    _errorMessage = null;
    notifyListeners();

    try {
      return await _api.resendCode(email: email, purpose: purpose);
    } on ApiException catch (e) {
      _errorMessage = e.message;
      notifyListeners();
      return null;
    } catch (_) {
      _errorMessage = 'Could not resend code. Please try again.';
      notifyListeners();
      return null;
    }
  }

  Future<OtpResponseModel?> forgotPassword({required String email}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      return await _api.forgotPassword(email: email);
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return null;
    } catch (_) {
      _errorMessage = 'Could not request reset code. Please try again.';
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> verifyResetCode({
    required String email,
    required String code,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _api.verifyResetCode(email: email, code: code);
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (_) {
      _errorMessage = 'Verification failed. Please try again.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<String?> resetPassword({
    required String email,
    required String code,
    required String newPassword,
    required String confirmPassword,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      return await _api.resetPassword(
        email: email,
        code: code,
        newPassword: newPassword,
        confirmPassword: confirmPassword,
      );
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return null;
    } catch (_) {
      _errorMessage = 'Password reset failed. Try again.';
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<String> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    return _api.changePassword(
      currentPassword: currentPassword,
      newPassword: newPassword,
    );
  }

  Future<String?> loadProfile() async {
    _isProfileLoading = true;
    notifyListeners();

    try {
      final result = await _api.getProfile();
      _user = result.user;
      _totalScans = result.totalScans;
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Failed to load profile.';
    } finally {
      _isProfileLoading = false;
      notifyListeners();
    }
  }

  Future<String?> updateProfile({
    required String name,
    required String email,
  }) async {
    _isSavingProfile = true;
    notifyListeners();

    try {
      _user = await _api.updateProfile(name: name, email: email);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Failed to update profile.';
    } finally {
      _isSavingProfile = false;
      notifyListeners();
    }
  }

  Future<String?> updatePreferences({
    required bool suspiciousAlertsEnabled,
  }) async {
    final previous = _user?.suspiciousAlertsEnabled ?? true;
    if (_user != null) {
      _user = _user!.copyWith(
        suspiciousAlertsEnabled: suspiciousAlertsEnabled,
      );
    }
    _isUpdatingPref = true;
    notifyListeners();

    try {
      _user = await _api.updatePreferences(
        suspiciousAlertsEnabled: suspiciousAlertsEnabled,
      );
      return null;
    } on ApiException catch (e) {
      if (_user != null) {
        _user = _user!.copyWith(suspiciousAlertsEnabled: previous);
      }
      return e.message;
    } catch (_) {
      if (_user != null) {
        _user = _user!.copyWith(suspiciousAlertsEnabled: previous);
      }
      return 'Failed to update preferences.';
    } finally {
      _isUpdatingPref = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    await _api.logout();
    _user = null;
    _totalScans = 0;
    _errorMessage = null;
    notifyListeners();
  }

  Future<String?> deleteAccount() async {
    _isDeletingAccount = true;
    notifyListeners();

    try {
      await _api.deleteAccount();
      _user = null;
      _totalScans = 0;
      _errorMessage = null;
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Failed to delete account.';
    } finally {
      _isDeletingAccount = false;
      notifyListeners();
    }
  }
}
