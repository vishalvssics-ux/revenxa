const ReviewAnalysis = require('../models/ReviewAnalysis');
const { AppError, asyncHandler } = require('../utils/helpers');
const { analyzeReviewText } = require('../utils/nlpAnalyzer');

const CATEGORIES = ['Electronics', 'Fashion', 'Home', 'Beauty', 'Other'];

const SAMPLE_REVIEWS = [
  {
    label: 'Over-hyped praise',
    productName: 'Boat Airdopes 141 TWS Earbuds',
    category: 'Electronics',
    reviewText:
      'Best product in the entire universe!! 100% must buy right now amazing quality wow!!! Seller is number one best in market forever.',
  },
  {
    label: 'Balanced feedback',
    productName: 'Sony WH-1000XM5 Headphones',
    category: 'Electronics',
    reviewText:
      'Battery backup easily lasts around a day of moderate calls and music. Bass is punchy for the price, though touch controls feel slightly sensitive.',
  },
];

// GET /api/reviews/samples
exports.getSamples = (_req, res) => {
  res.json({ success: true, samples: SAMPLE_REVIEWS });
};

// POST /api/reviews/analyze   { productName, category, reviewText, isSaved? }
exports.analyzeReview = asyncHandler(async (req, res) => {
  const { productName, category = 'Electronics', reviewText, isSaved = true } = req.body;

  if (!reviewText || !String(reviewText).trim())
    throw new AppError('Please enter review text to analyze.');

  const safeCategory = CATEGORIES.includes(category) ? category : 'Other';
  const result = analyzeReviewText(reviewText);

  const analysis = await ReviewAnalysis.create({
    user: req.user._id,
    productName: String(productName || 'Untitled Product').trim() || 'Untitled Product',
    category: safeCategory,
    reviewText: String(reviewText).trim(),
    isSaved: Boolean(isSaved),
    ...result,
  });

  res.status(201).json({
    success: true,
    analysis,
  });
});

// GET /api/dashboard   – stats (Scanned, Genuine, Flagged) + recent checks
exports.getDashboard = asyncHandler(async (req, res) => {
  const userId = req.user._id;
  const [counts, recent] = await Promise.all([
    ReviewAnalysis.aggregate([
      { $match: { user: userId } },
      { $group: { _id: '$type', count: { $sum: 1 } } },
    ]),
    ReviewAnalysis.find({ user: userId }).sort({ createdAt: -1 }).limit(10),
  ]);

  const byType = { Genuine: 0, Suspicious: 0, Fake: 0 };
  for (const row of counts) {
    if (byType[row._id] !== undefined) byType[row._id] = row.count;
  }
  const scanned = byType.Genuine + byType.Suspicious + byType.Fake;
  const flagged = byType.Fake + byType.Suspicious;

  res.json({
    success: true,
    dashboard: {
      user: req.user,
      stats: {
        scanned,
        genuine: byType.Genuine,
        suspicious: byType.Suspicious,
        fake: byType.Fake,
        flagged,
      },
      recentChecks: recent,
    },
  });
});

// GET /api/reviews?search=&type=&category=&savedOnly=
exports.getReviews = asyncHandler(async (req, res) => {
  const filter = { user: req.user._id };

  if (req.query.type && ['Genuine', 'Suspicious', 'Fake'].includes(req.query.type)) {
    filter.type = req.query.type;
  }
  if (req.query.category && CATEGORIES.includes(req.query.category)) {
    filter.category = req.query.category;
  }
  if (req.query.savedOnly === 'true') {
    filter.isSaved = true;
  }

  const q = String(req.query.search || '').trim();
  if (q) {
    const escaped = q.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
    const regex = new RegExp(escaped, 'i');
    filter.$or = [
      { productName: regex },
      { reviewText: regex },
      { statusLabel: regex },
      { category: regex },
    ];
  }

  const reviews = await ReviewAnalysis.find(filter).sort({ createdAt: -1 }).limit(100);

  res.json({ success: true, count: reviews.length, reviews });
});

// GET /api/reviews/:id
exports.getReviewById = asyncHandler(async (req, res) => {
  const analysis = await ReviewAnalysis.findOne({ _id: req.params.id, user: req.user._id });
  if (!analysis) throw new AppError('Review analysis not found', 404);
  res.json({ success: true, analysis });
});

// PATCH /api/reviews/:id/save   { isSaved? }
exports.toggleSaveReview = asyncHandler(async (req, res) => {
  const analysis = await ReviewAnalysis.findOne({ _id: req.params.id, user: req.user._id });
  if (!analysis) throw new AppError('Review analysis not found', 404);

  analysis.isSaved =
    typeof req.body.isSaved === 'boolean' ? req.body.isSaved : !analysis.isSaved;
  await analysis.save();

  res.json({
    success: true,
    message: analysis.isSaved ? 'Saved analysis to history.' : 'Removed from saved history.',
    analysis,
  });
});

// DELETE /api/reviews/:id
exports.deleteReview = asyncHandler(async (req, res) => {
  const analysis = await ReviewAnalysis.findOneAndDelete({
    _id: req.params.id,
    user: req.user._id,
  });
  if (!analysis) throw new AppError('Review analysis not found', 404);
  res.json({ success: true, message: 'Review analysis deleted' });
});
