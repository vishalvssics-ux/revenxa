import 'package:flutter_test/flutter_test.dart';
import 'package:revnexa_flutter_app/services/api_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

const bool _runLiveApi = bool.fromEnvironment('RUN_LIVE_API');

void main() {
  test(
    'Full Flutter ApiService integration against live revenza-backend',
    () async {
      SharedPreferences.setMockInitialValues({});
      final api = ApiService.instance;
      await api.init();

      // 1. Health & samples
      expect(await api.checkHealth(), isTrue);
      final samples = await api.getSamples();
      expect(samples.length, greaterThanOrEqualTo(2));

      // 2. Register & email verification
      final email =
          'flutter_${DateTime.now().millisecondsSinceEpoch}@revnexa.dev';
      final reg = await api.register(
        name: 'Flutter Tester',
        email: email,
        password: 'Password123',
        confirmPassword: 'Password123',
      );
      expect(reg.verificationCode, isNotNull);
      expect(reg.verificationCode!.length, 6);

      final resent = await api.resendCode(email: email, purpose: 'verify');
      expect(resent.verificationCode, isNotNull);

      final verifiedUser = await api.verifyEmail(
        email: email,
        code: resent.verificationCode!,
      );
      expect(verifiedUser.isEmailVerified, isTrue);

      // 3. Login & session check
      await api.logout();
      expect(api.isAuthenticated, isFalse);
      final loggedIn = await api.login(email: email, password: 'Password123');
      expect(loggedIn.requiresVerification, isFalse);
      expect(loggedIn.email, email);
      final me = await api.getMe();
      expect(me.id, loggedIn.user?.id);

      // 4. Analyze Fake / Genuine / Suspicious
      final fake = await api.analyzeReview(
        productName: 'Boat Airdopes 141',
        category: 'Electronics',
        reviewText:
            'Best product in the entire universe!! 100% must buy right now amazing quality wow!!!',
      );
      expect(fake.type, 'Fake');

      final genuine = await api.analyzeReview(
        productName: 'Sony WH-1000XM5',
        category: 'Electronics',
        reviewText:
            'Battery lasts a day of calls and music. Bass is good, though touch controls feel slightly sensitive.',
      );
      expect(genuine.type, 'Genuine');

      final suspicious = await api.analyzeReview(
        productName: 'Philips Air Fryer',
        category: 'Home',
        reviewText:
            'Received free sample for honest feedback. Works fast and looks sleek.',
      );
      expect(suspicious.type, 'Suspicious');

      // 5. Dashboard
      final dashboard = await api.getDashboard();
      expect(dashboard.stats.scanned, 3);
      expect(dashboard.stats.genuine, 1);
      expect(dashboard.stats.suspicious, 1);
      expect(dashboard.stats.fake, 1);
      expect(dashboard.stats.flagged, 2);
      expect(dashboard.recentChecks.length, 3);

      // 6. Search / filter / fetch by id / toggle save / delete
      final filtered = await api.getReviews(
        search: 'Sony',
        type: 'Genuine',
        category: 'Electronics',
      );
      expect(filtered.length, 1);
      expect(filtered.first.id, genuine.id);

      final detail = await api.getReviewById(fake.id);
      expect(detail.id, fake.id);

      final unsaved = await api.toggleSaveReview(fake.id, isSaved: false);
      expect(unsaved.isSaved, isFalse);

      final savedOnly = await api.getReviews(savedOnly: true);
      expect(savedOnly.length, 2);

      await api.deleteReview(suspicious.id);

      // 7. Profile & preferences
      final profile = await api.getProfile();
      expect(profile.totalScans, 2);

      final updatedUser = await api.updateProfile(
        name: 'Flutter Tester Updated',
        email: email,
      );
      expect(updatedUser.name, 'Flutter Tester Updated');

      final prefUser = await api.updatePreferences(
        suspiciousAlertsEnabled: false,
      );
      expect(prefUser.suspiciousAlertsEnabled, isFalse);

      // 8. Forgot password -> verify reset code -> reset password -> change password
      final forgot = await api.forgotPassword(email: email);
      expect(forgot.verificationCode, isNotNull);
      final resetResend = await api.resendCode(email: email, purpose: 'reset');
      await api.verifyResetCode(
        email: email,
        code: resetResend.verificationCode!,
      );
      await api.resetPassword(
        email: email,
        code: resetResend.verificationCode!,
        newPassword: 'NewPassword456',
        confirmPassword: 'NewPassword456',
      );

      await api.login(email: email, password: 'NewPassword456');
      await api.changePassword(
        currentPassword: 'NewPassword456',
        newPassword: 'FinalPassword789',
      );

      // 9. Delete account cleanup
      await api.deleteAccount();
      expect(api.isAuthenticated, isFalse);
    },
    skip: _runLiveApi
        ? false
        : 'Pass --dart-define=RUN_LIVE_API=true while revenza-backend is running.',
  );
}
