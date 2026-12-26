const express = require('express');
const rateLimit = require('express-rate-limit');

const authController = require('../controllers/authController');
const reviewController = require('../controllers/reviewController');
const profileController = require('../controllers/profileController');
const { protect } = require('../middleware/auth');

const router = express.Router();

const authLimiter = rateLimit({
  windowMs: 15 * 60 * 1000,
  max: 50,
  standardHeaders: true,
  legacyHeaders: false,
  message: { success: false, message: 'Too many requests. Please try again later.' },
});

// Health
router.get('/health', (_req, res) =>
  res.json({ success: true, service: 'revenza-backend', status: 'ok' })
);

// Auth & Email Verification
router.post('/auth/register', authLimiter, authController.register);
router.post('/auth/verify-email', authLimiter, authController.verifyEmail);
router.post('/auth/resend-code', authLimiter, authController.resendCode);
router.post('/auth/login', authLimiter, authController.login);
router.post('/auth/forgot-password', authLimiter, authController.forgotPassword);
router.post('/auth/verify-reset-code', authLimiter, authController.verifyResetCode);
router.post('/auth/reset-password', authLimiter, authController.resetPassword);
router.put('/auth/change-password', protect, authController.changePassword);
router.get('/auth/me', protect, authController.getMe);

// Home Dashboard
router.get('/dashboard', protect, reviewController.getDashboard);

// Review Analysis & History
router.get('/reviews/samples', reviewController.getSamples);
router.post('/reviews/analyze', protect, reviewController.analyzeReview);
router.get('/reviews', protect, reviewController.getReviews);
router.get('/reviews/:id', protect, reviewController.getReviewById);
router.patch('/reviews/:id/save', protect, reviewController.toggleSaveReview);
router.delete('/reviews/:id', protect, reviewController.deleteReview);

// Profile & Preferences
router.get('/profile', protect, profileController.getProfile);
router.put('/profile', protect, profileController.updateProfile);
router.put('/profile/preferences', protect, profileController.updatePreferences);
router.delete('/profile', protect, profileController.deleteAccount);

module.exports = router;
