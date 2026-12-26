const crypto = require('crypto');
const jwt = require('jsonwebtoken');

class AppError extends Error {
  constructor(message, statusCode = 400) {
    super(message);
    this.statusCode = statusCode;
  }
}

const asyncHandler = (fn) => (req, res, next) =>
  Promise.resolve(fn(req, res, next)).catch(next);

const signToken = (userId) =>
  jwt.sign({ id: userId }, process.env.JWT_SECRET, {
    expiresIn: process.env.JWT_EXPIRES_IN || '7d',
  });

const isEmail = (v) => /^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(String(v || '').trim());

// 6-digit numeric OTP matching email_verification.dart (6 input boxes, 5-min timer)
const generateOtp = () => String(crypto.randomInt(100000, 1000000));

const hashValue = (v) => crypto.createHash('sha256').update(String(v)).digest('hex');

module.exports = { AppError, asyncHandler, signToken, isEmail, generateOtp, hashValue };
