import 'dart:async';

import 'package:flutter/material.dart';

import 'history_page.dart';
import 'login.dart';
import 'models/models.dart';
import 'prediction_result.dart';
import 'profile.dart';
import 'review_analysis.dart';
import 'services/api_service.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const Color _teal = Color(0xFF087F75);

  int selectedFilter = 0;
  int selectedIndex = 0;
  int _refreshSignal = 0;

  final _searchController = TextEditingController();
  Timer? _debounce;

  UserModel? _user;
  DashboardStatsModel _stats = DashboardStatsModel.empty;
  List<ReviewAnalysisModel> _recentChecks = const [];
  List<ReviewAnalysisModel> _searchResults = const [];
  bool _isSearching = false;
  bool _isLoading = true;
  String? _errorMessage;

  static const _filterTypes = ['All', 'Genuine', 'Suspicious', 'Fake'];

  @override
  void initState() {
    super.initState();
    _user = ApiService.instance.currentUser;
    _loadDashboard();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadDashboard() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final dashboard = await ApiService.instance.getDashboard();
      if (!mounted) return;
      setState(() {
        _user = dashboard.user;
        _stats = dashboard.stats;
        _recentChecks = dashboard.recentChecks;
      });
      if (_searchController.text.trim().isNotEmpty || selectedFilter != 0) {
        await _runFilteredFetch();
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.statusCode == 401) {
        await ApiService.instance.logout();
        if (!mounted) return;
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const LoginPage()),
          (_) => false,
        );
        return;
      }
      setState(() => _errorMessage = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _errorMessage = 'Could not load dashboard.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _runFilteredFetch() async {
    final query = _searchController.text.trim();
    final filterType = _filterTypes[selectedFilter];

    if (query.isEmpty && filterType == 'All') {
      setState(() {
        _isSearching = false;
        _searchResults = const [];
      });
      return;
    }

    setState(() => _isSearching = true);
    try {
      final results = await ApiService.instance.getReviews(
        search: query,
        type: filterType,
      );
      if (!mounted) return;
      setState(() => _searchResults = results);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _isSearching = false);
    }
  }

  void _onSearchChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), _runFilteredFetch);
  }

  void _triggerRefreshAll() {
    setState(() => _refreshSignal++);
    _loadDashboard();
  }

  List<ReviewAnalysisModel> get _visibleReviews {
    final hasActiveFilter =
        _searchController.text.trim().isNotEmpty || selectedFilter != 0;
    return hasActiveFilter ? _searchResults : _recentChecks;
  }

  @override
  Widget build(BuildContext context) {
    final initials = _user?.initials ?? 'U';
    final filters = [
      'All (${_stats.scanned})',
      'Genuine',
      'Suspicious',
      'Fake',
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAF9),
      body: IndexedStack(
        index: selectedIndex,
        children: [
          // HOME PAGE
          SafeArea(
            child: Column(
              children: [
                // HEADER
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(
                      bottom: BorderSide(color: Color(0xFFE5E9E8)),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        height: 34,
                        width: 34,
                        decoration: const BoxDecoration(
                          color: _teal,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.shield_outlined,
                          color: Colors.white,
                          size: 21,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Revnexa',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            'Review Trust AI',
                            style: TextStyle(fontSize: 10, color: Colors.grey),
                          ),
                        ],
                      ),
                      const Spacer(),
                      GestureDetector(
                        onTap: () => setState(() => selectedIndex = 3),
                        child: CircleAvatar(
                          radius: 15,
                          backgroundColor: const Color(0xFFE4F2EF),
                          child: Text(
                            initials,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: _teal,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // HOME CONTENT
                Expanded(
                  child: RefreshIndicator(
                    color: _teal,
                    onRefresh: _loadDashboard,
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Check before you buy',
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'Georgia',
                            ),
                          ),
                          const SizedBox(height: 3),
                          const Text(
                            'Paste any product review to inspect AI\n'
                            'authenticity signals.',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 10),

                          // SEARCH BAR
                          TextField(
                            controller: _searchController,
                            onChanged: _onSearchChanged,
                            decoration: InputDecoration(
                              hintText: 'Search product or recent checks...',
                              hintStyle: const TextStyle(fontSize: 11.5),
                              prefixIcon: const Icon(Icons.search, size: 18),
                              suffixIcon: _searchController.text.isEmpty
                                  ? null
                                  : IconButton(
                                      icon: const Icon(Icons.clear, size: 16),
                                      onPressed: () {
                                        _searchController.clear();
                                        _runFilteredFetch();
                                      },
                                    ),
                              contentPadding:
                                  const EdgeInsets.symmetric(vertical: 8),
                              filled: true,
                              fillColor: Colors.white,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(25),
                                borderSide: const BorderSide(
                                  color: Color(0xFFD9E0DE),
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(25),
                                borderSide: const BorderSide(
                                  color: Color(0xFFD9E0DE),
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(height: 10),

                          // STATISTICS
                          Row(
                            children: [
                              statCard(
                                'Scanned',
                                '${_stats.scanned}',
                                Colors.black,
                              ),
                              const SizedBox(width: 6),
                              statCard(
                                'Genuine',
                                '${_stats.genuine}',
                                _teal,
                              ),
                              const SizedBox(width: 6),
                              statCard(
                                'Flagged',
                                '${_stats.flagged}',
                                Colors.red.shade700,
                              ),
                            ],
                          ),

                          const SizedBox(height: 12),

                          // RECENT CHECKS
                          Row(
                            children: [
                              const Text(
                                'Recent Checks',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  fontFamily: 'Georgia',
                                ),
                              ),
                              const Spacer(),
                              TextButton(
                                onPressed: () =>
                                    setState(() => selectedIndex = 2),
                                child: const Text(
                                  'View all',
                                  style: TextStyle(fontSize: 11, color: _teal),
                                ),
                              ),
                            ],
                          ),

                          // FILTER BUTTONS
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: List.generate(filters.length, (index) {
                                final isSelected = selectedFilter == index;
                                return Padding(
                                  padding: const EdgeInsets.only(right: 6),
                                  child: GestureDetector(
                                    onTap: () {
                                      setState(() => selectedFilter = index);
                                      _runFilteredFetch();
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isSelected
                                            ? _teal
                                            : const Color(0xFFF1F4F3),
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(
                                          color: isSelected
                                              ? _teal
                                              : const Color(0xFFD9E0DE),
                                        ),
                                      ),
                                      child: Text(
                                        filters[index],
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: isSelected
                                              ? Colors.white
                                              : Colors.black87,
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }),
                            ),
                          ),

                          const SizedBox(height: 10),

                          if (_isLoading || _isSearching)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 28),
                              child: Center(
                                child: CircularProgressIndicator(color: _teal),
                              ),
                            )
                          else if (_errorMessage != null)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 24),
                              child: Center(
                                child: Column(
                                  children: [
                                    Text(
                                      _errorMessage!,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: Colors.black87,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    OutlinedButton(
                                      onPressed: _loadDashboard,
                                      child: const Text('Retry'),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          else if (_visibleReviews.isEmpty)
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(15),
                                border:
                                    Border.all(color: const Color(0xFFDCE3E1)),
                              ),
                              child: Column(
                                children: [
                                  const Icon(
                                    Icons.document_scanner_outlined,
                                    size: 36,
                                    color: Colors.black26,
                                  ),
                                  const SizedBox(height: 8),
                                  const Text(
                                    'No review checks yet',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  const Text(
                                    'Analyze a product review to see authenticity signals here.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.black54,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          else
                            ..._visibleReviews.map(reviewCard),

                          const SizedBox(height: 10),

                          // ANALYZE BUTTON
                          Align(
                            alignment: Alignment.centerRight,
                            child: ElevatedButton.icon(
                              onPressed: () =>
                                  setState(() => selectedIndex = 1),
                              icon: const Icon(
                                Icons.document_scanner_outlined,
                                size: 16,
                              ),
                              label: const Text(
                                'Analyze Review',
                                style: TextStyle(fontSize: 12),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _teal,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 11,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(25),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ANALYZE PAGE
          ReviewAnalysisHomePage(
            onBack: () => setState(() => selectedIndex = 0),
            onAnalysisComplete: _triggerRefreshAll,
          ),

          // HISTORY PAGE
          HistoryPage(
            refreshSignal: _refreshSignal,
            onScanAnother: () => setState(() => selectedIndex = 1),
            onDataChanged: _loadDashboard,
          ),

          // PROFILE PAGE
          ProfilePage(
            initialNavIndex: 3,
            onNavigateTab: (idx) => setState(() => selectedIndex = idx),
            onUserUpdated: (user) => setState(() => _user = user),
          ),
        ],
      ),

      // BOTTOM NAVIGATION
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: selectedIndex,
        onTap: (index) {
          setState(() => selectedIndex = index);
          if (index == 0) _loadDashboard();
          if (index == 2) setState(() => _refreshSignal++);
        },
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.white,
        selectedItemColor: _teal,
        unselectedItemColor: Colors.black54,
        selectedFontSize: 10,
        unselectedFontSize: 10,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.document_scanner_outlined),
            label: 'Analyze',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.history),
            label: 'History',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  Widget statCard(String title, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: const Color(0xFFDCE3E1)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 10, color: Colors.black87),
            ),
            const SizedBox(height: 3),
            Text(
              value,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget reviewCard(ReviewAnalysisModel review) {
    final Color statusColor;
    final Color backgroundColor;

    if (review.type == 'Fake') {
      statusColor = Colors.red.shade900;
      backgroundColor = const Color(0xFFFCE5E3);
    } else if (review.type == 'Genuine') {
      statusColor = _teal;
      backgroundColor = const Color(0xFFDDF4EF);
    } else {
      statusColor = Colors.brown;
      backgroundColor = const Color(0xFFFFF0D8);
    }

    return InkWell(
      onTap: () async {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => PredictionResultPage(
              analysis: review,
              fetchLatest: true,
              onScanAnother: () => setState(() => selectedIndex = 1),
              onChanged: _triggerRefreshAll,
            ),
          ),
        );
      },
      borderRadius: BorderRadius.circular(15),
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: const Color(0xFFDCE3E1)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    review.productName,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Text(
                  '${review.confidencePercent}%',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: statusColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${review.category} • ${review.timestampLabel}',
              style: const TextStyle(fontSize: 10, color: Colors.black54),
            ),
            const SizedBox(height: 6),
            Text(
              '"${review.reviewText}"',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11,
                height: 1.4,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 7),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: backgroundColor,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.verified_user_outlined,
                        size: 10,
                        color: statusColor,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        review.statusLabel,
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w600,
                          color: statusColor,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                const Icon(
                  Icons.chevron_right,
                  size: 16,
                  color: Colors.black54,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
