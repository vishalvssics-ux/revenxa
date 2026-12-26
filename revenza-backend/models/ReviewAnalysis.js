const mongoose = require('mongoose');

const signalSchema = new mongoose.Schema(
  {
    title: { type: String, required: true },
    subtitle: { type: String, required: true },
    severityLabel: { type: String, enum: ['High', 'Med', 'Low'], default: 'Med' },
    isHigh: { type: Boolean, default: false },
  },
  { _id: false }
);

const reviewAnalysisSchema = new mongoose.Schema(
  {
    user: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true, index: true },
    productName: { type: String, required: true, trim: true, maxlength: 160 },
    category: {
      type: String,
      enum: ['Electronics', 'Fashion', 'Home', 'Beauty', 'Other'],
      default: 'Electronics',
    },
    reviewText: { type: String, required: true, trim: true, maxlength: 5000 },
    charCount: { type: Number, default: 0 },
    type: { type: String, enum: ['Genuine', 'Suspicious', 'Fake'], required: true },
    statusLabel: { type: String, required: true },
    confidencePercent: { type: Number, required: true, min: 0, max: 100 },
    alertTitle: { type: String, required: true },
    alertMessage: { type: String, required: true },
    explanation: { type: String, required: true },
    highlightedPhrases: { type: [String], default: [] },
    signals: { type: [signalSchema], default: [] },
    isSaved: { type: Boolean, default: true },
  },
  { timestamps: true }
);

reviewAnalysisSchema.index({ user: 1, createdAt: -1 });
reviewAnalysisSchema.index({ user: 1, type: 1 });

reviewAnalysisSchema.set('toJSON', {
  transform: (_doc, ret) => {
    ret.id = ret._id;
    delete ret._id;
    delete ret.__v;
    return ret;
  },
});

module.exports = mongoose.model('ReviewAnalysis', reviewAnalysisSchema);
