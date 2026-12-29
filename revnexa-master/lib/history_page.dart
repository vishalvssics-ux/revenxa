import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'models/models.dart';
import 'prediction_result.dart';
import 'providers/auth_provider.dart';
import 'providers/review_provider.dart';

class HistoryPage extends StatefulWidget {
  const HistoryPage({
    super.key,
    this.onScanAnother,
  });

  final VoidCallback? onScanAnother;

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  static const Color _teal = Color(0xFF087F75);

  final _searchController = TextEditingController();
  Timer? _debounce;

  static const _types = ['All', 'Genuine', 'Suspicious', 'Fake'];
  static const _categories = [
    'All',
    'Electronics',
    'Fashion',
    'Home',
    'Beauty',
    'Other',
  ];

  String _selectedType = 'All';
  String _selectedCategory = 'All';
  bool _savedOnly = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _loadReviews();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String _) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), _loadReviews);
  }

  Future<void> _loadReviews() async {
    await context.read<ReviewProvider>().loadHistory(
          search: _searchController.text,
          type: _selectedType,
          category: _selectedCategory,
          savedOnly: _savedOnly,
        );
  }

  Future<void> _toggleSave(ReviewAnalysisModel item) async {
    final result = await context.read<ReviewProvider>().toggleSaveReview(
          item.id,
          isSaved: !item.isSaved,
        );
    if (!mounted) return;
    if (result.error != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(result.error!)));
    }
  }

  Future<void> _deleteItem(ReviewAnalysisModel item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Analysis'),
        content: Text('Delete analysis for "${item.productName}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFC62828),
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final err = await context.read<ReviewProvider>().deleteReview(
          item.id,
          authProvider: context.read<AuthProvider>(),
        );
    if (!mounted) return;
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Analysis deleted.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reviewProvider = context.watch<ReviewProvider>();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAF9),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Analysis History',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w700,
            color: Color(0xFF131A1F),
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilterChip(
              label: const Text('Saved', style: TextStyle(fontSize: 13.5)),
              selected: _savedOnly,
              showCheckmark: false,
              avatar: Icon(
                _savedOnly ? Icons.bookmark : Icons.bookmark_border,
                size: 17,
                color: _savedOnly ? Colors.white : _teal,
              ),
              selectedColor: _teal,
              labelStyle: TextStyle(
                color: _savedOnly ? Colors.white : const Color(0xFF131A1F),
                fontWeight: FontWeight.w600,
              ),
              onSelected: (val) {
                setState(() => _savedOnly = val);
                _loadReviews();
              },
            ),
          ),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: Color(0xFFECEFF1)),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _searchController,
                    onChanged: _onSearchChanged,
                    style: const TextStyle(fontSize: 14),
                    decoration: InputDecoration(
                      hintText: 'Search product, review, or category...',
                      hintStyle: const TextStyle(fontSize: 13.5),
                      prefixIcon: const Icon(Icons.search, size: 20),
                      suffixIcon: _searchController.text.isEmpty
                          ? null
                          : IconButton(
                              icon: const Icon(Icons.clear, size: 19),
                              onPressed: () {
                                _searchController.clear();
                                setState(() {});
                                _loadReviews();
                              },
                            ),
                      contentPadding: const EdgeInsets.symmetric(vertical: 10),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(25),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _types.map((type) {
                        final selected = _selectedType == type;
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text(
                              type,
                              style: TextStyle(
                                fontSize: 13,
                                color: selected ? Colors.white : Colors.black87,
                              ),
                            ),
                            selected: selected,
                            showCheckmark: false,
                            selectedColor: _teal,
                            backgroundColor: const Color(0xFFF1F4F3),
                            onSelected: (_) {
                              setState(() => _selectedType = type);
                              _loadReviews();
                            },
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 4),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _categories.map((cat) {
                        final selected = _selectedCategory == cat;
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text(
                              cat,
                              style: TextStyle(
                                fontSize: 13,
                                color: selected ? _teal : Colors.black54,
                                fontWeight: selected
                                    ? FontWeight.w700
                                    : FontWeight.normal,
                              ),
                            ),
                            selected: selected,
                            showCheckmark: false,
                            selectedColor: const Color(0xFFDDF4EF),
                            backgroundColor: Colors.white,
                            onSelected: (_) {
                              setState(() => _selectedCategory = cat);
                              _loadReviews();
                            },
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                color: _teal,
                onRefresh: _loadReviews,
                child: _buildBody(reviewProvider),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(ReviewProvider provider) {
    if (provider.isHistoryLoading) {
      return const Center(child: CircularProgressIndicator(color: _teal));
    }

    if (provider.historyError != null) {
      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 40),
          const Icon(Icons.cloud_off_outlined, size: 42, color: Colors.black45),
          const SizedBox(height: 12),
          Text(
            provider.historyError!,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14.5, color: Colors.black87),
          ),
          const SizedBox(height: 12),
          Center(
            child: OutlinedButton(
              onPressed: _loadReviews,
              child: const Text('Retry'),
            ),
          ),
        ],
      );
    }

    final reviews = provider.historyReviews;
    if (reviews.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 48),
          const Icon(Icons.history, size: 48, color: Colors.black26),
          const SizedBox(height: 12),
          const Text(
            'No analyses found',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          const Text(
            'Try clearing your filters or analyze a new product review.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14.5, color: Colors.black54),
          ),
          if (widget.onScanAnother != null) ...[
            const SizedBox(height: 16),
            Center(
              child: FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: _teal),
                onPressed: widget.onScanAnother,
                icon: const Icon(Icons.document_scanner_outlined, size: 18),
                label: const Text(
                  'Analyze Review',
                  style: TextStyle(fontSize: 14.5),
                ),
              ),
            ),
          ],
        ],
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 16),
      itemCount: reviews.length,
      itemBuilder: (context, index) {
        final item = reviews[index];
        return _HistoryCard(
          item: item,
          onTap: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => PredictionResultPage(
                  analysis: item,
                  fetchLatest: true,
                  onScanAnother: widget.onScanAnother,
                ),
              ),
            );
          },
          onToggleSave: () => _toggleSave(item),
          onDelete: () => _deleteItem(item),
        );
      },
    );
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({
    required this.item,
    required this.onTap,
    required this.onToggleSave,
    required this.onDelete,
  });

  final ReviewAnalysisModel item;
  final VoidCallback onTap;
  final VoidCallback onToggleSave;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final Color statusColor;
    final Color bgColor;
    if (item.type == 'Fake') {
      statusColor = const Color(0xFFC62828);
      bgColor = const Color(0xFFFCE5E3);
    } else if (item.type == 'Genuine') {
      statusColor = const Color(0xFF087F75);
      bgColor = const Color(0xFFDDF4EF);
    } else {
      statusColor = const Color(0xFFB7791F);
      bgColor = const Color(0xFFFFF0D8);
    }

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(15),
      child: Container(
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
                    item.productName,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Text(
                  '${item.confidencePercent}%',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: statusColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              '${item.category} • ${item.timestampLabel}',
              style: const TextStyle(fontSize: 12.5, color: Colors.black54),
            ),
            const SizedBox(height: 6),
            Text(
              '"${item.reviewText}"',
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
                    color: bgColor,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.verified_user_outlined,
                        size: 13,
                        color: statusColor,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        item.statusLabel,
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
                IconButton(
                  icon: Icon(
                    item.isSaved ? Icons.bookmark : Icons.bookmark_border,
                    size: 20,
                    color: item.isSaved
                        ? const Color(0xFF087F75)
                        : Colors.black45,
                  ),
                  onPressed: onToggleSave,
                  visualDensity: VisualDensity.compact,
                  tooltip: item.isSaved ? 'Unsave' : 'Save',
                ),
                IconButton(
                  icon: const Icon(
                    Icons.delete_outline,
                    size: 20,
                    color: Color(0xFFC62828),
                  ),
                  onPressed: onDelete,
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Delete',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
