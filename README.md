# ClaimBack

Track warranties, returns and EMIs for everything you buy, online or offline.

**[Download the Android APK](PASTE_APK_LINK_HERE)**

## Screenshots

![alt text](<Screenshot 2026-12-27 224446.png>)

| Dashboard | Products |
|---|---|
| ![Dashboard](docs/screenshots/dashboard.png) | ![Products](docs/screenshots/products.png) |

| Add product | Claims |
|---|---|
| ![Add product](docs/screenshots/add-product.png) | ![Claims](docs/screenshots/claims.png) |

## Features

- **Purchases:** record online and offline products, with search and filters, and attach bills.
- **Returns and warranties:** save return policies and warranty periods for each product.
- **Claims:** raise claims and follow their status.
- **EMI tracking:** set up instalment plans and mark payments as paid.
- **Dashboard:** total spend, active warranties and claims, return eligibility and outstanding EMI.
- **Reminders:** in-app notifications, a daily check at 9:00 AM and optional email alerts.
- **Accounts:** register and log in with JWT authentication.

Return and warranty suggestions are based on details you enter. They are not a seller's approval or a guarantee.

## Tech stack

| Layer | Tools |
|---|---|
| App | Flutter |
| API | Node.js, Express |
| Database | MongoDB with Mongoose |
| Auth and validation | JWT, bcryptjs, Zod |
| Files, jobs, email | Multer, node-cron, Nodemailer |

## Project structure

```
backend/   Express API (config, controllers, middleware, models, routes, utils, validators)
mobile/    Flutter app (screens, services, theme)
```

## Getting started

You need Node.js, MongoDB (local or Atlas) and the Flutter SDK (Dart 3.14.4 or later).

```bash
git clone https://github.com/NityashreeSP/ClaimBack.git
cd ClaimBack/backend
npm install
```

Create `backend/.env`:

```env
PORT=5000
MONGO_URI=your_mongodb_connection_string
JWT_SECRET=a_long_random_string
JWT_EXPIRES_IN=7d
# Optional, for email reminders (use a Gmail App Password)
EMAIL_USER=
EMAIL_PASS=
```

Start the API:

```bash
npm run dev
```

In a second terminal, from the repository root:

```bash
cd mobile
flutter pub get
flutter run
```

The app calls `http://localhost:5000/api` by default. For an emulator or phone, pass your own address:

```bash
# Android emulator
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:5000/api

# Release APK, using your deployed HTTPS backend
flutter build apk --release --dart-define=API_BASE_URL=https://your-backend-url/api
```

## API overview

All routes start with `/api`. Everything except register and login needs `Authorization: Bearer <token>`.

| Route | Purpose |
|---|---|
| `/auth` | Register, log in, current user |
| `/users` | Profile and password |
| `/products` | Product records |
| `/documents` | Invoices and product images (up to 5 MB) |
| `/return-policies` | Return policy per product |
| `/warranties` | Warranty per product |
| `/claims` | Claims |
| `/payments` | EMI plans and instalments |
| `/dashboard` | Summary data |
| `/notifications` | Reminders |

## Roadmap

- OCR to read invoice details automatically
- Seller, manufacturer and service centre accounts
- Claim submission directly to sellers

## Author

[NityashreeSP](https://github.com/NityashreeSP)
