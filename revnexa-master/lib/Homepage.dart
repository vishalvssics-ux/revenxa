import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'history_page.dart';
import 'login.dart';
import 'models/models.dart';
import 'prediction_result.dart';
import 'profile.dart';
import 'providers/auth_provider.dart';
import 'providers/review_provider.dart';
import 'review_analysis.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const Color _teal = Color(0xFF087F75);

  int selectedFilter = 0;
  int selectedIndex = 0;

  final _searchController = TextEditingController();
  Timer? _debounce;

  static const _filterTypes = ['All', 'Genuine', 'Suspicious', 'Fake'];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _loadDashboard();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadDashboard() async {
    if (!mounted) return;
    final auth = context.read<AuthProvider>();
    final reviews = context.read<ReviewProvider>();
    final authorized = await reviews.loadDashboard(authProvider: auth);
    if (!mounted) return;
    if (!authorized) {
      await auth.logout();
      reviews.clear();
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginPage()),
        (_) => false,
      );
    }
  }

  Future<void> _runFilteredFetch() async {
    final reviews = context.read<ReviewProvider>();
    final err = await reviews.updateDashboardFilter(
      search: _searchController.text,
      type: _filterTypes[selectedFilter],
    );
    if (!mounted || err == null) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
  }

  void _onSearchChanged(String _) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), _runFilteredFetch);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final reviews = context.watch<ReviewProvider>();

    final initials = auth.initials;
    final stats = reviews.stats;
    final visibleReviews = reviews.visibleDashboardReviews;
    final filters = [
      'All (${stats.scanned})',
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
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(
                      bottom: BorderSide(color: Color(0xFFE5E9E8)),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        height: 36,
                        width: 36,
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
                      const SizedBox(width: 10),
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Revnexa',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            'Review Trust AI',
                            style: TextStyle(fontSize: 12.5, color: Colors.grey),
                          ),
                        ],
                      ),
                      const Spacer(),
                      GestureDetector(
                        onTap: () => setState(() => selectedIndex = 3),
                        child: CircleAvatar(
                          radius: 17,
                          backgroundColor: const Color(0xFFE4F2EF),
                          child: Text(
                            initials,
                            style: const TextStyle(
                              fontSize: 12.5,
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
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Check before you buy',
                            style: TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Paste any product review to inspect AI\n'
                            'authenticity signals.',
                            style: TextStyle(
                              fontSize: 13.5,
                              color: Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 12),

                          // SEARCH BAR
                          TextField(
                            controller: _searchController,
                            onChanged: _onSearchChanged,
                            style: const TextStyle(fontSize: 14),
                            decoration: InputDecoration(
                              hintText: 'Search product or recent checks...',
                              hintStyle: const TextStyle(fontSize: 13.5),
                              prefixIcon: const Icon(Icons.search, size: 20),
                              suffixIcon: _searchController.text.isEmpty
                                  ? null
                                  : IconButton(
                                      icon: const Icon(Icons.clear, size: 18),
                                      onPressed: () {
                                        _searchController.clear();
                                        setState(() {});
                                        _runFilteredFetch();
                                      },
                                    ),
                              contentPadding:
                                  const EdgeInsets.symmetric(vertical: 10),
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

                          const SizedBox(height: 12),

                          // STATISTICS
                          Row(
                            children: [
                              statCard(
                                'Scanned',
                                '${stats.scanned}',
                                Colors.black,
                              ),
                              const SizedBox(width: 8),
                              statCard(
                                'Genuine',
                                '${stats.genuine}',
                                _teal,
                              ),
                              const SizedBox(width: 8),
                              statCard(
                                'Flagged',
                                '${stats.flagged}',
                                Colors.red.shade700,
                              ),
                            ],
                          ),

                          const SizedBox(height: 14),

                          // RECENT CHECKS
                          Row(
                            children: [
                              const Text(
                                'Recent Checks',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const Spacer(),
                              TextButton(
                                onPressed: () {
                                  setState(() => selectedIndex = 2);
                                  context.read<ReviewProvider>().loadHistory();
                                },
                                child: const Text(
                                  'View all',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    color: _teal,
                                    fontWeight: FontWeight.w600,
                                  ),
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
                                  padding: const EdgeInsets.only(right: 8),
                                  child: GestureDetector(
                                    onTap: () {
                                      setState(() => selectedFilter = index);
                                      _runFilteredFetch();
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 7,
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
                                          fontSize: 13,
                                          fontWeight: FontWeight.w500,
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

                          const SizedBox(height: 12),

                          if (reviews.isDashboardLoading ||
                              reviews.isDashboardSearching)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 28),
                              child: Center(
                                child: CircularProgressIndicator(color: _teal),
                              ),
                            )
                          else if (reviews.dashboardError != null)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 24),
                              child: Center(
                                child: Column(
                                  children: [
                                    Text(
                                      reviews.dashboardError!,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        fontSize: 14,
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
                          else if (visibleReviews.isEmpty)
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(15),
                                border:
                                    Border.all(color: const Color(0xFFDCE3E1)),
                              ),
                              child: const Column(
                                children: [
                                  Icon(
                                    Icons.document_scanner_outlined,
                                    size: 38,
                                    color: Colors.black26,
                                  ),
                                  SizedBox(height: 8),
                                  Text(
                                    'No review checks yet',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 15.5,
                                    ),
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    'Analyze a product review to see authenticity signals here.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      color: Colors.black54,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          else
                            ...visibleReviews.map(reviewCard),

                          const SizedBox(height: 12),

                          // ANALYZE BUTTON
                          Align(
                            alignment: Alignment.centerRight,
                            child: ElevatedButton.icon(
                              onPressed: () =>
                                  setState(() => selectedIndex = 1),
                              icon: const Icon(
                                Icons.document_scanner_outlined,
                                size: 18,
                              ),
                              label: const Text(
                                'Analyze Review',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _teal,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                  vertical: 12,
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
          ),

          // HISTORY PAGE
          HistoryPage(
            onScanAnother: () => setState(() => selectedIndex = 1),
          ),

          // PROFILE PAGE
          ProfilePage(
            initialNavIndex: 3,
            onNavigateTab: (idx) => setState(() => selectedIndex = idx),
          ),
        ],
      ),

      // BOTTOM NAVIGATION
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: selectedIndex,
        onTap: (index) {
          setState(() => selectedIndex = index);
          if (index == 0) _loadDashboard();
          if (index == 2) context.read<ReviewProvider>().loadHistory();
          if (index == 3) context.read<AuthProvider>().loadProfile();
        },
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.white,
        selectedItemColor: _teal,
        unselectedItemColor: Colors.black54,
        selectedFontSize: 12,
        unselectedFontSize: 12,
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
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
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
              style: const TextStyle(fontSize: 12.5, color: Colors.black87),
            ),
            const SizedBox(height: 3),
            Text(
              value,
              style: TextStyle(
                fontSize: 20,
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
            ),
          ),
        );
      },
      borderRadius: BorderRadius.circular(15),
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(13),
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
                      fontSize: 14.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Text(
                  '${review.confidencePercent}%',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: statusColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${review.category} • ${review.timestampLabel}',
              style: const TextStyle(fontSize: 12.5, color: Colors.black54),
            ),
            const SizedBox(height: 6),
            Text(
              '"${review.reviewText}"',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13.5,
                height: 1.4,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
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
                        size: 13,
                        color: statusColor,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        review.statusLabel,
                        style: TextStyle(
                          fontSize: 12,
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
                  size: 18,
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
