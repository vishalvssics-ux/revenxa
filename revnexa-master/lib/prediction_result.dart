import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'models/models.dart';
import 'providers/auth_provider.dart';
import 'providers/review_provider.dart';

class PredictionResultPage extends StatefulWidget {
  const PredictionResultPage({
    super.key,
    required this.analysis,
    this.fetchLatest = false,
    this.onScanAnother,
  });

  final ReviewAnalysisModel analysis;
  final bool fetchLatest;
  final VoidCallback? onScanAnother;

  @override
  State<PredictionResultPage> createState() => _PredictionResultPageState();
}

class _PredictionResultPageState extends State<PredictionResultPage> {
  late ReviewAnalysisModel _analysis;
  bool _isSaving = false;
  bool _isDeleting = false;
  bool _isRefreshing = false;

  @override
  void initState() {
    super.initState();
    _analysis = widget.analysis;
    if (widget.fetchLatest && _analysis.id.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _refreshDetails();
      });
    }
  }

  Future<void> _refreshDetails() async {
    setState(() => _isRefreshing = true);
    final latest =
        await context.read<ReviewProvider>().getReviewById(_analysis.id);
    if (!mounted) return;
    setState(() {
      if (latest != null) _analysis = latest;
      _isRefreshing = false;
    });
  }

  Future<void> _toggleSave() async {
    if (_analysis.id.isEmpty || _isSaving) return;
    setState(() => _isSaving = true);

    final result = await context.read<ReviewProvider>().toggleSaveReview(
          _analysis.id,
          isSaved: !_analysis.isSaved,
        );

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (result.error != null || result.analysis == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.error ?? 'Could not update saved state.'),
        ),
      );
      return;
    }

    setState(() => _analysis = result.analysis!);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result.analysis!.isSaved
              ? 'Saved analysis to history.'
              : 'Removed from saved history.',
        ),
      ),
    );
  }

  Future<void> _confirmDelete() async {
    if (_analysis.id.isEmpty || _isDeleting) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Analysis'),
        content: const Text(
          'Are you sure you want to permanently remove this review analysis?',
        ),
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

    setState(() => _isDeleting = true);
    final err = await context.read<ReviewProvider>().deleteReview(
          _analysis.id,
          authProvider: context.read<AuthProvider>(),
        );
    if (!mounted) return;
    setState(() => _isDeleting = false);

    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Review analysis deleted.')),
    );
    Navigator.pop(context, true);
  }

  void _handleScanAnother() {
    Navigator.pop(context);
    widget.onScanAnother?.call();
  }

  Future<void> _handleShare() async {
    final summary =
        'Revnexa Result\nProduct: ${_analysis.productName} (${_analysis.category})\n'
        'Verdict: ${_analysis.statusLabel} (${_analysis.confidencePercent}%)\n'
        'Alert: ${_analysis.alertMessage}\n'
        'Review: "${_analysis.reviewText}"';
    await Clipboard.setData(ClipboardData(text: summary));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Analysis summary copied to clipboard.')),
    );
  }

  ({Color accent, Color bg, Color highlightBg, Color highlightText, IconData icon})
      _themeForType(String type) {
    switch (type) {
      case 'Genuine':
        return (
          accent: const Color(0xFF087F75),
          bg: const Color(0xFFDDF4EF),
          highlightBg: const Color(0xFFDDF4EF),
          highlightText: const Color(0xFF085C54),
          icon: Icons.verified_user_outlined,
        );
      case 'Suspicious':
        return (
          accent: const Color(0xFFB7791F),
          bg: const Color(0xFFFFF3DC),
          highlightBg: const Color(0xFFFFECC4),
          highlightText: const Color(0xFF744210),
          icon: Icons.warning_amber_rounded,
        );
      default:
        return (
          accent: const Color(0xFFC62828),
          bg: const Color(0xFFFDECEB),
          highlightBg: const Color(0xFFFDE0DC),
          highlightText: const Color(0xFF7F1D1D),
          icon: Icons.error_outline,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    const primaryTeal = Color(0xFF0E635A);
    const headingText = Color(0xFF131A1F);
    const mutedText = Color(0xFF5F6B73);
    const cardBorder = Color(0xFFE4E8EC);

    final style = _themeForType(_analysis.type);
    final progressValue = (_analysis.confidencePercent.clamp(0, 100)) / 100.0;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: headingText),
          onPressed: () => Navigator.maybePop(context),
        ),
        titleSpacing: 0,
        title: const Text(
          'Prediction Result',
          style: TextStyle(
            color: headingText,
            fontSize: 19,
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: [
          if (_analysis.id.isNotEmpty)
            IconButton(
              icon: _isDeleting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.delete_outline, color: Color(0xFFC62828)),
              onPressed: _isDeleting ? null : _confirmDelete,
              tooltip: 'Delete analysis',
            ),
          Container(
            margin: const EdgeInsets.only(right: 14),
            decoration: const BoxDecoration(
              color: Color(0xFFF3F6F6),
              shape: BoxShape.circle,
            ),
            child: IconButton(
              icon: const Icon(Icons.share_outlined, size: 19, color: headingText),
              onPressed: _handleShare,
              tooltip: 'Copy summary',
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: _isRefreshing
              ? const LinearProgressIndicator(minHeight: 2)
              : const Divider(height: 1, thickness: 1, color: Color(0xFFECEFF1)),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Alert Banner
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: style.bg,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _analysis.alertTitle,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: headingText,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Icon(style.icon, size: 19, color: style.accent),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _analysis.alertMessage,
                            style: const TextStyle(
                              fontSize: 14.5,
                              color: Color(0xFF2A3136),
                              height: 1.45,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Confidence Score Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: cardBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: style.bg,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.shield_outlined,
                                  size: 15, color: style.accent),
                              const SizedBox(width: 5),
                              Text(
                                _analysis.statusLabel,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: style.accent,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          _analysis.timestampLabel,
                          style: const TextStyle(
                            fontSize: 13,
                            color: mutedText,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Confidence Score',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: headingText,
                          ),
                        ),
                        Text(
                          '${_analysis.confidencePercent}%',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: style.accent,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: progressValue,
                        minHeight: 8,
                        backgroundColor: const Color(0xFFECEFF1),
                        valueColor: AlwaysStoppedAnimation<Color>(style.accent),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      _analysis.explanation,
                      style: const TextStyle(
                        fontSize: 14.5,
                        color: mutedText,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Product & Highlighted Review Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: cardBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Product • ${_analysis.category}',
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: mutedText,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _analysis.productName,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: headingText,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF6F8F8),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: _HighlightedReviewText(
                        text: _analysis.reviewText,
                        highlights: _analysis.highlightedPhrases,
                        highlightBg: style.highlightBg,
                        highlightColor: style.highlightText,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              // Detected NLP Signals
              const Text(
                'Detected NLP Signals',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: headingText,
                ),
              ),
              const SizedBox(height: 12),
              if (_analysis.signals.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: cardBorder),
                  ),
                  child: const Text(
                    'No suspicious signals detected in this review.',
                    style: TextStyle(fontSize: 14.5, color: mutedText),
                  ),
                )
              else
                ..._analysis.signals.map(
                  (signal) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _SignalCard(signal: signal),
                  ),
                ),
              const SizedBox(height: 10),

              // Save / Remove Bookmark Button
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton.icon(
                  onPressed: _isSaving ? null : _toggleSave,
                  style: FilledButton.styleFrom(
                    backgroundColor: primaryTeal,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(26),
                    ),
                  ),
                  icon: _isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Icon(
                          _analysis.isSaved
                              ? Icons.bookmark
                              : Icons.bookmark_add_outlined,
                          size: 20,
                        ),
                  label: Text(
                    _analysis.isSaved
                        ? 'Saved to History (Tap to unsave)'
                        : 'Save to History',
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Scan Another Review Button
              SizedBox(
                width: double.infinity,
                height: 50,
                child: OutlinedButton(
                  onPressed: _handleScanAnother,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: headingText,
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: Color(0xFFD8DEE3)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(25),
                    ),
                  ),
                  child: const Text(
                    'Scan Another Review',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HighlightedReviewText extends StatelessWidget {
  const _HighlightedReviewText({
    required this.text,
    required this.highlights,
    required this.highlightBg,
    required this.highlightColor,
  });

  final String text;
  final List<String> highlights;
  final Color highlightBg;
  final Color highlightColor;

  @override
  Widget build(BuildContext context) {
    final baseStyle = DefaultTextStyle.of(context).style.copyWith(
          fontSize: 14.5,
          color: const Color(0xFF252D32),
          height: 1.5,
        );

    final lowerText = text.toLowerCase();
    final lowerHighlights =
        highlights.where((h) => h.isNotEmpty).map((h) => h.toLowerCase()).toList();

    final spans = <InlineSpan>[TextSpan(text: '"', style: baseStyle)];

    int index = 0;
    while (index < text.length) {
      int matchLength = 0;
      for (final phrase in lowerHighlights) {
        if (lowerText.startsWith(phrase, index) && phrase.length > matchLength) {
          matchLength = phrase.length;
        }
      }

      if (matchLength > 0) {
        spans.add(
          TextSpan(
            text: text.substring(index, index + matchLength),
            style: baseStyle.copyWith(
              backgroundColor: highlightBg,
              color: highlightColor,
              fontWeight: FontWeight.w500,
            ),
          ),
        );
        index += matchLength;
      } else {
        spans.add(TextSpan(text: text[index], style: baseStyle));
        index++;
      }
    }

    spans.add(TextSpan(text: '"', style: baseStyle));

    return RichText(text: TextSpan(children: spans));
  }
}

class _SignalCard extends StatelessWidget {
  const _SignalCard({required this.signal});

  final NlpSignalModel signal;

  @override
  Widget build(BuildContext context) {
    final Color severityColor;
    if (signal.isHigh || signal.severityLabel == 'High') {
      severityColor = const Color(0xFFC62828);
    } else if (signal.severityLabel == 'Low') {
      severityColor = const Color(0xFF087F75);
    } else {
      severityColor = const Color(0xFFB7791F);
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE4E8EC)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  signal.title,
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF131A1F),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  signal.subtitle,
                  style: const TextStyle(
                    fontSize: 14.5,
                    color: Color(0xFF5F6B73),
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(
            signal.severityLabel,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: severityColor,
            ),
          ),
        ],
      ),
    );
  }
}
