# Revnexa Backend (`revenza-backend`)

Node.js + Express + MongoDB (Mongoose) REST API for the **Revnexa (Review Trust AI)** Flutter app (`revnexa-master`).

## Run
```bash
cd revenza-backend
npm install
node server.js      # or: npm run dev (auto-reload)
```
Configure `MONGO_URI` and `JWT_SECRET` in `.env` (see `.env.example`).
Base URL: `http://localhost:5000/api` (Android emulator: `http://10.0.2.2:5000/api`).
Protected endpoints require `Authorization: Bearer <token>`.

## Structure
- `server.js` — main entry point
- `config/db.js` — MongoDB connection
- `models/` — `User.js`, `ReviewAnalysis.js`
- `controllers/` — `authController.js`, `reviewController.js`, `profileController.js`
- `routes/rout.js` — all API routes
- `middleware/` — `auth.js`, `error.js`
- `utils/` — `helpers.js`, `nlpAnalyzer.js`

## Endpoints (`/api/...`)
| Area | Method & Path | Frontend Screen |
|---|---|---|
| Health | `GET /health` | — |
| Auth | `POST /auth/register` `{name, email, password, confirmPassword}` | Register |
| | `POST /auth/verify-email` `{email, code}` | Email Verification |
| | `POST /auth/resend-code` `{email}` | Email Verification |
| | `POST /auth/login` `{email, password}` | Login |
| | `POST /auth/forgot-password` `{email}` | Forgot Password |
| | `POST /auth/verify-reset-code` `{email, code}` | Email Verification (reset flow) |
| | `POST /auth/reset-password` `{email, code, newPassword, confirmPassword}` | Password Reset |
| | `PUT /auth/change-password` `{currentPassword, newPassword}` | Profile |
| | `GET /auth/me` | Session |
| Dashboard | `GET /dashboard` (Scanned / Genuine / Flagged counts + recent checks) | Home |
| Reviews | `GET /reviews/samples` | Review Analysis |
| | `POST /reviews/analyze` `{productName, category, reviewText, isSaved?}` | Review Analysis → Prediction Result |
| | `GET /reviews?search=&type=&category=&savedOnly=` | Home / History |
| | `GET /reviews/:id` | Prediction Result |
| | `PATCH /reviews/:id/save` `{isSaved?}` | Prediction Result |
| | `DELETE /reviews/:id` | History |
| Profile | `GET /profile` · `PUT /profile` `{name, email}` | Profile |
| | `PUT /profile/preferences` `{suspiciousAlertsEnabled}` | Profile |
| | `DELETE /profile` | Profile |
