const User = require('../models/User');
const ReviewAnalysis = require('../models/ReviewAnalysis');
const { AppError, asyncHandler, isEmail } = require('../utils/helpers');

// GET /api/profile
exports.getProfile = asyncHandler(async (req, res) => {
  const totalScans = await ReviewAnalysis.countDocuments({ user: req.user._id });
  res.json({
    success: true,
    user: req.user,
    totalScans,
  });
});

// PUT /api/profile   { name, email }
exports.updateProfile = asyncHandler(async (req, res) => {
  const { name, email } = req.body;
  const user = req.user;

  if (name !== undefined) {
    if (!String(name).trim()) throw new AppError('Name cannot be empty');
    user.name = String(name).trim();
  }

  if (email !== undefined) {
    if (!isEmail(email)) throw new AppError('Enter a valid email');
    const normalized = String(email).trim().toLowerCase();
    if (normalized !== user.email) {
      if (await User.exists({ email: normalized }))
        throw new AppError('Email already in use', 409);
      user.email = normalized;
    }
  }

  await user.save();
  res.json({ success: true, message: 'Profile changes saved.', user });
});

// PUT /api/profile/preferences   { suspiciousAlertsEnabled }
exports.updatePreferences = asyncHandler(async (req, res) => {
  const { suspiciousAlertsEnabled } = req.body;
  if (typeof suspiciousAlertsEnabled !== 'boolean')
    throw new AppError('suspiciousAlertsEnabled must be a boolean');

  req.user.suspiciousAlertsEnabled = suspiciousAlertsEnabled;
  await req.user.save();

  res.json({
    success: true,
    suspiciousAlertsEnabled: req.user.suspiciousAlertsEnabled,
    user: req.user,
  });
});

// DELETE /api/profile
exports.deleteAccount = asyncHandler(async (req, res) => {
  await Promise.all([
    ReviewAnalysis.deleteMany({ user: req.user._id }),
    User.findByIdAndDelete(req.user._id),
  ]);
  res.json({ success: true, message: 'Account deleted' });
});
