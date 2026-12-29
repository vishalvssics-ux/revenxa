const nodemailer = require('nodemailer');
const { AppError } = require('./helpers');

let cachedTransporter = null;

function isSmtpConfigured() {
  const user = String(process.env.SMTP_USER || '').trim();
  const pass = String(process.env.SMTP_PASS || '').trim();
  return Boolean(user && pass && !user.includes('your_email') && !pass.includes('your_app_password'));
}

function getTransporter() {
  if (cachedTransporter) return cachedTransporter;

  const host = String(process.env.SMTP_HOST || 'smtp.gmail.com').trim();
  const port = Number(process.env.SMTP_PORT) || 587;
  const secure =
    String(process.env.SMTP_SECURE || '').toLowerCase() === 'true' || port === 465;
  const user = String(process.env.SMTP_USER || '').trim();
  const pass = String(process.env.SMTP_PASS || '').trim();

  cachedTransporter = nodemailer.createTransport({
    host,
    port,
    secure,
    auth: { user, pass },
  });

  return cachedTransporter;
}

async function sendOtpEmail({ to, name, otp, purpose = 'verify', expiresMinutes = 5 }) {
  if (!isSmtpConfigured()) {
    throw new AppError(
      'Email service is not configured. Set SMTP_USER and SMTP_PASS in revenza-backend/.env to send OTP emails.',
      503
    );
  }

  const isReset = purpose === 'reset';
  const subject = isReset
    ? 'Revnexa - Your Password Reset OTP'
    : 'Revnexa - Verify Your Email Address';
  const heading = isReset ? 'Password Reset Verification' : 'Verify Your Email Address';
  const intro = isReset
    ? 'Use the 6-digit OTP below to reset your Revnexa account password.'
    : 'Welcome to Revnexa! Use the 6-digit OTP below to verify your email address.';
  const greetingName = name ? `Hi ${name},` : 'Hi,';
  const from =
    String(process.env.SMTP_FROM || '').trim() ||
    `Revnexa <${String(process.env.SMTP_USER).trim()}>`;

  const text = [
    greetingName,
    '',
    intro,
    '',
    `Your OTP Code: ${otp}`,
    '',
    `This code expires in ${expiresMinutes} minutes.`,
    'If you did not request this code, you can safely ignore this email.',
  ].join('\n');

  const html = `
    <div style="font-family: 'Segoe UI', Arial, sans-serif; max-width: 520px; margin: 0 auto; padding: 24px; background: #f7faf9; border-radius: 14px; border: 1px solid #dce3e1;">
      <div style="margin-bottom: 18px;">
        <span style="display: inline-block; background: #087F75; color: #ffffff; font-weight: 700; padding: 8px 14px; border-radius: 20px; font-size: 14px;">Revnexa</span>
      </div>
      <h2 style="margin: 0 0 8px 0; color: #131a1f; font-size: 20px;">${heading}</h2>
      <p style="margin: 0 0 16px 0; color: #4a5560; font-size: 14px; line-height: 1.5;">
        ${greetingName}<br/>${intro}
      </p>
      <div style="background: #ffffff; border: 1px solid #d5ddda; border-radius: 12px; padding: 18px; text-align: center; margin: 18px 0;">
        <div style="font-size: 12px; color: #5f6b73; text-transform: uppercase; letter-spacing: 1px; margin-bottom: 6px;">Your 6-Digit OTP</div>
        <div style="font-size: 32px; font-weight: 700; letter-spacing: 8px; color: #087F75;">${otp}</div>
      </div>
      <p style="margin: 0; color: #5f6b73; font-size: 13px; line-height: 1.5;">
        This code expires in <strong>${expiresMinutes} minutes</strong>. If you did not request this, you can safely ignore this email.
      </p>
    </div>
  `;

  try {
    const transporter = getTransporter();
    await transporter.sendMail({
      from,
      to,
      subject,
      text,
      html,
    });
  } catch (err) {
    cachedTransporter = null;
    console.error('Failed to send OTP email:', err.message);
    throw new AppError(
      'Unable to send OTP email. Please check your SMTP settings in revenza-backend/.env and try again.',
      502
    );
  }
}

module.exports = { isSmtpConfigured, sendOtpEmail };
