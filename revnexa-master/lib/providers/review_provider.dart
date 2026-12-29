import 'package:flutter/foundation.dart';

import '../models/models.dart';
import '../services/api_service.dart';
import 'auth_provider.dart';

class ReviewProvider extends ChangeNotifier {
  ReviewProvider({ApiService? apiService})
      : _api = apiService ?? ApiService.instance;

  final ApiService _api;

  // Dashboard state
  DashboardStatsModel _stats = DashboardStatsModel.empty;
  List<ReviewAnalysisModel> _recentChecks = const [];
  List<ReviewAnalysisModel> _dashboardFiltered = const [];
  bool _isDashboardLoading = false;
  bool _isDashboardSearching = false;
  String? _dashboardError;
  String _dashboardSearchQuery = '';
  String _dashboardFilterType = 'All';

  // History state
  List<ReviewAnalysisModel> _historyReviews = const [];
  bool _isHistoryLoading = false;
  String? _historyError;
  String _historySearch = '';
  String _historyType = 'All';
  String _historyCategory = 'All';
  bool _historySavedOnly = false;

  // Samples state (fetched from API — no dummy data)
  List<ReviewSampleModel> _samples = const [];
  bool _isSamplesLoading = false;
  String? _samplesError;

  // Analysis state
  bool _isAnalyzing = false;

  // Getters
  DashboardStatsModel get stats => _stats;
  List<ReviewAnalysisModel> get recentChecks => _recentChecks;
  bool get isDashboardLoading => _isDashboardLoading;
  bool get isDashboardSearching => _isDashboardSearching;
  String? get dashboardError => _dashboardError;
  String get dashboardSearchQuery => _dashboardSearchQuery;
  String get dashboardFilterType => _dashboardFilterType;

  bool get hasActiveDashboardFilter =>
      _dashboardSearchQuery.trim().isNotEmpty || _dashboardFilterType != 'All';

  List<ReviewAnalysisModel> get visibleDashboardReviews =>
      hasActiveDashboardFilter ? _dashboardFiltered : _recentChecks;

  List<ReviewAnalysisModel> get historyReviews => _historyReviews;
  bool get isHistoryLoading => _isHistoryLoading;
  String? get historyError => _historyError;
  String get historySearch => _historySearch;
  String get historyType => _historyType;
  String get historyCategory => _historyCategory;
  bool get historySavedOnly => _historySavedOnly;

  List<ReviewSampleModel> get samples => _samples;
  bool get isSamplesLoading => _isSamplesLoading;
  String? get samplesError => _samplesError;

  bool get isAnalyzing => _isAnalyzing;

  /// Returns `false` if the server responded with HTTP 401 (unauthorized).
  Future<bool> loadDashboard({AuthProvider? authProvider}) async {
    _isDashboardLoading = true;
    _dashboardError = null;
    notifyListeners();

    try {
      final dashboard = await _api.getDashboard();
      _stats = dashboard.stats;
      _recentChecks = dashboard.recentChecks;
      authProvider?.syncUser(dashboard.user);

      if (hasActiveDashboardFilter) {
        await _fetchDashboardFiltered();
      }
      return true;
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        return false;
      }
      _dashboardError = e.message;
      return true;
    } catch (_) {
      _dashboardError = 'Could not load dashboard.';
      return true;
    } finally {
      _isDashboardLoading = false;
      notifyListeners();
    }
  }

  Future<String?> updateDashboardFilter({
    String? search,
    String? type,
  }) async {
    if (search != null) _dashboardSearchQuery = search.trim();
    if (type != null) _dashboardFilterType = type;

    if (!hasActiveDashboardFilter) {
      _isDashboardSearching = false;
      _dashboardFiltered = const [];
      notifyListeners();
      return null;
    }

    return _fetchDashboardFiltered();
  }

  Future<String?> _fetchDashboardFiltered() async {
    _isDashboardSearching = true;
    notifyListeners();

    try {
      _dashboardFiltered = await _api.getReviews(
        search: _dashboardSearchQuery,
        type: _dashboardFilterType,
      );
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Failed to filter reviews.';
    } finally {
      _isDashboardSearching = false;
      notifyListeners();
    }
  }

  Future<void> loadSamples({bool force = false}) async {
    if (_isSamplesLoading) return;
    if (!force && _samples.isNotEmpty) return;

    _isSamplesLoading = true;
    _samplesError = null;
    notifyListeners();

    try {
      _samples = await _api.getSamples();
    } on ApiException catch (e) {
      _samplesError = e.message;
    } catch (_) {
      _samplesError = 'Could not load sample reviews.';
    } finally {
      _isSamplesLoading = false;
      notifyListeners();
    }
  }

  Future<({ReviewAnalysisModel? analysis, String? error})> analyzeReview({
    required String productName,
    required String category,
    required String reviewText,
    AuthProvider? authProvider,
  }) async {
    _isAnalyzing = true;
    notifyListeners();

    try {
      final analysis = await _api.analyzeReview(
        productName: productName,
        category: category,
        reviewText: reviewText,
      );
      // Refresh dashboard and history so all tabs reflect the new analysis
      await Future.wait([
        loadDashboard(authProvider: authProvider),
        loadHistory(),
      ]);
      return (analysis: analysis, error: null);
    } on ApiException catch (e) {
      return (analysis: null, error: e.message);
    } catch (_) {
      return (analysis: null, error: 'Analysis failed. Please try again.');
    } finally {
      _isAnalyzing = false;
      notifyListeners();
    }
  }

  Future<void> loadHistory({
    String? search,
    String? type,
    String? category,
    bool? savedOnly,
  }) async {
    if (search != null) _historySearch = search;
    if (type != null) _historyType = type;
    if (category != null) _historyCategory = category;
    if (savedOnly != null) _historySavedOnly = savedOnly;

    _isHistoryLoading = true;
    _historyError = null;
    notifyListeners();

    try {
      _historyReviews = await _api.getReviews(
        search: _historySearch,
        type: _historyType,
        category: _historyCategory,
        savedOnly: _historySavedOnly,
      );
    } on ApiException catch (e) {
      _historyError = e.message;
    } catch (_) {
      _historyError = 'Failed to load review history.';
    } finally {
      _isHistoryLoading = false;
      notifyListeners();
    }
  }

  Future<ReviewAnalysisModel?> getReviewById(String id) async {
    try {
      final latest = await _api.getReviewById(id);
      _replaceReviewInLists(latest);
      notifyListeners();
      return latest;
    } catch (_) {
      return null;
    }
  }

  Future<({ReviewAnalysisModel? analysis, String? error})> toggleSaveReview(
    String id, {
    bool? isSaved,
  }) async {
    try {
      final updated = await _api.toggleSaveReview(id, isSaved: isSaved);
      _replaceReviewInLists(updated);
      if (_historySavedOnly && !updated.isSaved) {
        _historyReviews =
            _historyReviews.where((r) => r.id != updated.id).toList();
      }
      notifyListeners();
      return (analysis: updated, error: null);
    } on ApiException catch (e) {
      return (analysis: null, error: e.message);
    } catch (_) {
      return (analysis: null, error: 'Could not update saved state.');
    }
  }

  Future<String?> deleteReview(
    String id, {
    AuthProvider? authProvider,
  }) async {
    try {
      await _api.deleteReview(id);
      _recentChecks = _recentChecks.where((r) => r.id != id).toList();
      _dashboardFiltered =
          _dashboardFiltered.where((r) => r.id != id).toList();
      _historyReviews = _historyReviews.where((r) => r.id != id).toList();
      notifyListeners();
      await loadDashboard(authProvider: authProvider);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Could not delete review analysis.';
    }
  }

  void _replaceReviewInLists(ReviewAnalysisModel updated) {
    _recentChecks = _recentChecks
        .map((r) => r.id == updated.id ? updated : r)
        .toList();
    _dashboardFiltered = _dashboardFiltered
        .map((r) => r.id == updated.id ? updated : r)
        .toList();
    _historyReviews = _historyReviews
        .map((r) => r.id == updated.id ? updated : r)
        .toList();
  }

  void clear() {
    _stats = DashboardStatsModel.empty;
    _recentChecks = const [];
    _dashboardFiltered = const [];
    _dashboardSearchQuery = '';
    _dashboardFilterType = 'All';
    _dashboardError = null;
    _historyReviews = const [];
    _historySearch = '';
    _historyType = 'All';
    _historyCategory = 'All';
    _historySavedOnly = false;
    _historyError = null;
    notifyListeners();
  }
}
