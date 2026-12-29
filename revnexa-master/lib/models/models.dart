class UserModel {
  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.isEmailVerified,
    required this.suspiciousAlertsEnabled,
  });

  final String id;
  final String name;
  final String email;
  final bool isEmailVerified;
  final bool suspiciousAlertsEnabled;

  String get initials {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'U';
    if (parts.length == 1) {
      final word = parts.first;
      return word.substring(0, word.length < 2 ? word.length : 2).toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: (json['id'] ?? json['_id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      isEmailVerified: json['isEmailVerified'] == true,
      suspiciousAlertsEnabled: json['suspiciousAlertsEnabled'] != false,
    );
  }

  UserModel copyWith({
    String? name,
    String? email,
    bool? isEmailVerified,
    bool? suspiciousAlertsEnabled,
  }) {
    return UserModel(
      id: id,
      name: name ?? this.name,
      email: email ?? this.email,
      isEmailVerified: isEmailVerified ?? this.isEmailVerified,
      suspiciousAlertsEnabled:
          suspiciousAlertsEnabled ?? this.suspiciousAlertsEnabled,
    );
  }
}

class NlpSignalModel {
  const NlpSignalModel({
    required this.title,
    required this.subtitle,
    required this.severityLabel,
    required this.isHigh,
  });

  final String title;
  final String subtitle;
  final String severityLabel;
  final bool isHigh;

  factory NlpSignalModel.fromJson(Map<String, dynamic> json) {
    return NlpSignalModel(
      title: (json['title'] ?? '').toString(),
      subtitle: (json['subtitle'] ?? '').toString(),
      severityLabel: (json['severityLabel'] ?? 'Med').toString(),
      isHigh: json['isHigh'] == true,
    );
  }
}

class ReviewAnalysisModel {
  const ReviewAnalysisModel({
    required this.id,
    required this.productName,
    required this.category,
    required this.reviewText,
    required this.charCount,
    required this.type,
    required this.statusLabel,
    required this.confidencePercent,
    required this.alertTitle,
    required this.alertMessage,
    required this.explanation,
    required this.highlightedPhrases,
    required this.signals,
    required this.isSaved,
    this.createdAt,
  });

  final String id;
  final String productName;
  final String category;
  final String reviewText;
  final int charCount;
  final String type; // Genuine | Suspicious | Fake
  final String statusLabel;
  final int confidencePercent;
  final String alertTitle;
  final String alertMessage;
  final String explanation;
  final List<String> highlightedPhrases;
  final List<NlpSignalModel> signals;
  final bool isSaved;
  final DateTime? createdAt;

  String get timestampLabel {
    final dt = createdAt?.toLocal();
    if (dt == null) return 'Just now';

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(dt.year, dt.month, dt.day);
    final diffDays = today.difference(target).inDays;

    final hour12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final minute = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    final timeStr = '$hour12:$minute $period';

    if (diffDays == 0) return 'Today, $timeStr';
    if (diffDays == 1) return 'Yesterday, $timeStr';

    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[dt.month - 1]} ${dt.day}, $timeStr';
  }

  factory ReviewAnalysisModel.fromJson(Map<String, dynamic> json) {
    final rawHighlights = json['highlightedPhrases'];
    final rawSignals = json['signals'];
    final rawCreatedAt = json['createdAt'];

    return ReviewAnalysisModel(
      id: (json['id'] ?? json['_id'] ?? '').toString(),
      productName: (json['productName'] ?? 'Untitled Product').toString(),
      category: (json['category'] ?? 'Other').toString(),
      reviewText: (json['reviewText'] ?? '').toString(),
      charCount: (json['charCount'] as num?)?.toInt() ?? 0,
      type: (json['type'] ?? 'Suspicious').toString(),
      statusLabel: (json['statusLabel'] ?? 'Suspicious Review').toString(),
      confidencePercent: (json['confidencePercent'] as num?)?.toInt() ?? 0,
      alertTitle: (json['alertTitle'] ?? '').toString(),
      alertMessage: (json['alertMessage'] ?? '').toString(),
      explanation: (json['explanation'] ?? '').toString(),
      highlightedPhrases: rawHighlights is List
          ? rawHighlights.map((e) => e.toString()).toList()
          : const [],
      signals: rawSignals is List
          ? rawSignals
              .whereType<Map<String, dynamic>>()
              .map(NlpSignalModel.fromJson)
              .toList()
          : const [],
      isSaved: json['isSaved'] != false,
      createdAt:
          rawCreatedAt is String ? DateTime.tryParse(rawCreatedAt) : null,
    );
  }

  ReviewAnalysisModel copyWith({bool? isSaved}) {
    return ReviewAnalysisModel(
      id: id,
      productName: productName,
      category: category,
      reviewText: reviewText,
      charCount: charCount,
      type: type,
      statusLabel: statusLabel,
      confidencePercent: confidencePercent,
      alertTitle: alertTitle,
      alertMessage: alertMessage,
      explanation: explanation,
      highlightedPhrases: highlightedPhrases,
      signals: signals,
      isSaved: isSaved ?? this.isSaved,
      createdAt: createdAt,
    );
  }
}

class DashboardStatsModel {
  const DashboardStatsModel({
    required this.scanned,
    required this.genuine,
    required this.suspicious,
    required this.fake,
    required this.flagged,
  });

  final int scanned;
  final int genuine;
  final int suspicious;
  final int fake;
  final int flagged;

  static const empty = DashboardStatsModel(
    scanned: 0,
    genuine: 0,
    suspicious: 0,
    fake: 0,
    flagged: 0,
  );

  factory DashboardStatsModel.fromJson(Map<String, dynamic> json) {
    return DashboardStatsModel(
      scanned: (json['scanned'] as num?)?.toInt() ?? 0,
      genuine: (json['genuine'] as num?)?.toInt() ?? 0,
      suspicious: (json['suspicious'] as num?)?.toInt() ?? 0,
      fake: (json['fake'] as num?)?.toInt() ?? 0,
      flagged: (json['flagged'] as num?)?.toInt() ?? 0,
    );
  }
}

class DashboardDataModel {
  const DashboardDataModel({
    required this.user,
    required this.stats,
    required this.recentChecks,
  });

  final UserModel user;
  final DashboardStatsModel stats;
  final List<ReviewAnalysisModel> recentChecks;

  factory DashboardDataModel.fromJson(Map<String, dynamic> json) {
    final rawRecent = json['recentChecks'];
    return DashboardDataModel(
      user: UserModel.fromJson(
        (json['user'] as Map<String, dynamic>?) ?? const {},
      ),
      stats: DashboardStatsModel.fromJson(
        (json['stats'] as Map<String, dynamic>?) ?? const {},
      ),
      recentChecks: rawRecent is List
          ? rawRecent
              .whereType<Map<String, dynamic>>()
              .map(ReviewAnalysisModel.fromJson)
              .toList()
          : const [],
    );
  }
}

class ReviewSampleModel {
  const ReviewSampleModel({
    required this.label,
    required this.productName,
    required this.category,
    required this.reviewText,
  });

  final String label;
  final String productName;
  final String category;
  final String reviewText;

  factory ReviewSampleModel.fromJson(Map<String, dynamic> json) {
    return ReviewSampleModel(
      label: (json['label'] ?? '').toString(),
      productName: (json['productName'] ?? '').toString(),
      category: (json['category'] ?? 'Electronics').toString(),
      reviewText: (json['reviewText'] ?? '').toString(),
    );
  }
}

class OtpResponseModel {
  const OtpResponseModel({
    required this.message,
    this.verificationCode,
    this.expiresInSeconds = 300,
    this.user,
  });

  final String message;
  final String? verificationCode;
  final int expiresInSeconds;
  final UserModel? user;
}

class LoginResultModel {
  const LoginResultModel({
    required this.requiresVerification,
    required this.email,
    required this.message,
    this.expiresInSeconds = 300,
    this.user,
  });

  final bool requiresVerification;
  final String email;
  final String message;
  final int expiresInSeconds;
  final UserModel? user;
}
