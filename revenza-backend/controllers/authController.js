const User = require('../models/User');
const {
  AppError,
  asyncHandler,
  signToken,
  isEmail,
  generateOtp,
  hashValue,
} = require('../utils/helpers');
const { sendOtpEmail } = require('../utils/mailer');

const otpExpiresMinutes = () => Number(process.env.OTP_EXPIRES_MINUTES) || 5;
const otpTtlMs = () => otpExpiresMinutes() * 60 * 1000;

// POST /api/auth/register
// Creates the account and emails a genuine 6-digit verification OTP.
exports.register = asyncHandler(async (req, res) => {
  const { name, email, password, confirmPassword } = req.body;

  if (!name || !String(name).trim()) throw new AppError('Please enter your name');
  if (!isEmail(email)) throw new AppError('Enter a valid email');
  if (!password || String(password).length < 8)
    throw new AppError('Password must contain at least 8 characters');
  if (confirmPassword !== undefined && confirmPassword !== password)
    throw new AppError('Passwords do not match');

  const normalizedEmail = String(email).trim().toLowerCase();
  if (await User.exists({ email: normalizedEmail }))
    throw new AppError('An account with this email already exists', 409);

  const otp = generateOtp();
  const user = await User.create({
    name: String(name).trim(),
    email: normalizedEmail,
    password,
    isEmailVerified: false,
    verificationCode: hashValue(otp),
    verificationCodeExpires: new Date(Date.now() + otpTtlMs()),
  });

  try {
    await sendOtpEmail({
      to: normalizedEmail,
      name: user.name,
      otp,
      purpose: 'verify',
      expiresMinutes: otpExpiresMinutes(),
    });
  } catch (err) {
    // Roll back unverified user creation if sending the verification email fails
    await User.deleteOne({ _id: user._id });
    throw err;
  }

  res.status(201).json({
    success: true,
    emailSent: true,
    message: 'Account created. A 6-digit OTP has been sent to your email address.',
    user,
    expiresInSeconds: Math.round(otpTtlMs() / 1000),
  });
});

// POST /api/auth/verify-email   { email, code }
exports.verifyEmail = asyncHandler(async (req, res) => {
  const { email, code } = req.body;
  if (!isEmail(email)) throw new AppError('Enter a valid email');
  if (!code || String(code).trim().length !== 6)
    throw new AppError('Please enter the 6-digit verification code');

  const user = await User.findOne({ email: String(email).trim().toLowerCase() }).select(
    '+verificationCode +verificationCodeExpires'
  );
  if (!user) throw new AppError('Account not found', 404);
  if (user.isEmailVerified) {
    return res.json({
      success: true,
      message: 'Email already verified',
      token: signToken(user._id),
      user,
    });
  }

  if (!user.verificationCode || !user.verificationCodeExpires || user.verificationCodeExpires < new Date())
    throw new AppError('Verification code expired. Resend code.', 400);

  if (hashValue(String(code).trim()) !== user.verificationCode)
    throw new AppError('Incorrect verification code', 400);

  user.isEmailVerified = true;
  user.verificationCode = undefined;
  user.verificationCodeExpires = undefined;
  await user.save({ validateBeforeSave: false });

  res.json({
    success: true,
    message: 'Email verified successfully!',
    token: signToken(user._id),
    user,
  });
});

// POST /api/auth/resend-code   { email, purpose? }
// purpose: 'verify' (default) | 'reset'
exports.resendCode = asyncHandler(async (req, res) => {
  const { email, purpose = 'verify' } = req.body;
  if (!isEmail(email)) throw new AppError('Enter a valid email');

  const user = await User.findOne({ email: String(email).trim().toLowerCase() });
  if (!user) throw new AppError('Account not found', 404);

  const otp = generateOtp();
  if (purpose === 'reset') {
    user.resetCode = hashValue(otp);
    user.resetCodeExpires = new Date(Date.now() + otpTtlMs());
  } else {
    user.verificationCode = hashValue(otp);
    user.verificationCodeExpires = new Date(Date.now() + otpTtlMs());
  }
  await user.save({ validateBeforeSave: false });

  await sendOtpEmail({
    to: user.email,
    name: user.name,
    otp,
    purpose: purpose === 'reset' ? 'reset' : 'verify',
    expiresMinutes: otpExpiresMinutes(),
  });

  res.json({
    success: true,
    emailSent: true,
    message:
      purpose === 'reset'
        ? 'A new 6-digit password reset OTP has been sent to your email.'
        : 'A new 6-digit verification OTP has been sent to your email.',
    expiresInSeconds: Math.round(otpTtlMs() / 1000),
  });
});

// POST /api/auth/login   { email, password }
exports.login = asyncHandler(async (req, res) => {
  const { email, password } = req.body;
  if (!isEmail(email)) throw new AppError('Please enter a valid email');
  if (!password) throw new AppError('Please enter your password');

  const user = await User.findOne({ email: String(email).trim().toLowerCase() }).select('+password');
  if (!user || !(await user.matchPassword(password)))
    throw new AppError('Invalid email or password', 401);

  if (!user.isEmailVerified) {
    const otp = generateOtp();
    user.verificationCode = hashValue(otp);
    user.verificationCodeExpires = new Date(Date.now() + otpTtlMs());
    await user.save({ validateBeforeSave: false });

    await sendOtpEmail({
      to: user.email,
      name: user.name,
      otp,
      purpose: 'verify',
      expiresMinutes: otpExpiresMinutes(),
    });

    return res.json({
      success: true,
      requiresVerification: true,
      emailSent: true,
      email: user.email,
      expiresInSeconds: Math.round(otpTtlMs() / 1000),
      message: 'Please verify your email. A 6-digit OTP has been sent to your email address.',
    });
  }

  res.json({
    success: true,
    requiresVerification: false,
    message: 'Signed in successfully',
    token: signToken(user._id),
    user,
  });
});

// POST /api/auth/forgot-password   { email }
exports.forgotPassword = asyncHandler(async (req, res) => {
  const { email } = req.body;
  if (!isEmail(email)) throw new AppError('Enter a valid email');

  const user = await User.findOne({ email: String(email).trim().toLowerCase() });
  if (!user) throw new AppError('No account found with this email', 404);

  const otp = generateOtp();
  user.resetCode = hashValue(otp);
  user.resetCodeExpires = new Date(Date.now() + otpTtlMs());
  await user.save({ validateBeforeSave: false });

  await sendOtpEmail({
    to: user.email,
    name: user.name,
    otp,
    purpose: 'reset',
    expiresMinutes: otpExpiresMinutes(),
  });

  res.json({
    success: true,
    emailSent: true,
    message: 'A 6-digit password reset OTP has been sent to your email.',
    expiresInSeconds: Math.round(otpTtlMs() / 1000),
  });
});

// POST /api/auth/verify-reset-code   { email, code }
// Validates the 6-digit password reset OTP before showing the new-password form.
exports.verifyResetCode = asyncHandler(async (req, res) => {
  const { email, code } = req.body;
  if (!isEmail(email)) throw new AppError('Enter a valid email');
  if (!code || String(code).trim().length !== 6)
    throw new AppError('Please enter the 6-digit verification code');

  const user = await User.findOne({ email: String(email).trim().toLowerCase() }).select(
    '+resetCode +resetCodeExpires'
  );
  if (!user) throw new AppError('Account not found', 404);
  if (!user.resetCode || !user.resetCodeExpires || user.resetCodeExpires < new Date())
    throw new AppError('Reset code expired. Request a new code.', 400);
  if (hashValue(String(code).trim()) !== user.resetCode)
    throw new AppError('Incorrect verification code', 400);

  res.json({
    success: true,
    message: 'Reset code verified. Enter your new password.',
  });
});

// POST /api/auth/reset-password   { email, code, newPassword, confirmPassword }
exports.resetPassword = asyncHandler(async (req, res) => {
  const { email, code, newPassword, confirmPassword } = req.body;
  if (!isEmail(email)) throw new AppError('Enter a valid email');
  if (!code || String(code).trim().length !== 6)
    throw new AppError('Please enter the 6-digit verification code');
  if (!newPassword || String(newPassword).length < 8)
    throw new AppError('Password must contain at least 8 characters');
  if (confirmPassword !== undefined && confirmPassword !== newPassword)
    throw new AppError('Passwords do not match');

  const user = await User.findOne({ email: String(email).trim().toLowerCase() }).select(
    '+resetCode +resetCodeExpires'
  );
  if (!user) throw new AppError('Account not found', 404);
  if (!user.resetCode || !user.resetCodeExpires || user.resetCodeExpires < new Date())
    throw new AppError('Reset code expired. Request a new code.', 400);
  if (hashValue(String(code).trim()) !== user.resetCode)
    throw new AppError('Incorrect verification code', 400);

  user.password = newPassword;
  user.resetCode = undefined;
  user.resetCodeExpires = undefined;
  await user.save();

  res.json({ success: true, message: 'Password reset successfully!' });
});

// PUT /api/auth/change-password   { currentPassword, newPassword }
exports.changePassword = asyncHandler(async (req, res) => {
  const { currentPassword, newPassword } = req.body;
  if (!currentPassword) throw new AppError('Current password is required');
  if (!newPassword || String(newPassword).length < 8)
    throw new AppError('New password must contain at least 8 characters');

  const user = await User.findById(req.user._id).select('+password');
  if (!(await user.matchPassword(currentPassword)))
    throw new AppError('Current password is incorrect', 401);

  user.password = newPassword;
  await user.save();

  res.json({
    success: true,
    message: 'Password updated.',
    token: signToken(user._id),
  });
});

// GET /api/auth/me
exports.getMe = asyncHandler(async (req, res) => {
  res.json({ success: true, user: req.user });
});
