# 🏅 PlayBuddy — Complete Setup Guide

> A real-time community platform to find sports teammates.  
> **Stack:** Flutter (Dart) · FastAPI (Python) · PostgreSQL

---

## 📁 Project Structure

```
playbuddy/
├── backend/               ← Python FastAPI server
│   ├── main.py            ← All API routes
│   ├── models.py          ← Database tables (SQLAlchemy)
│   ├── schemas.py         ← Request/response shapes (Pydantic)
│   ├── crud.py            ← Database operations
│   ├── auth.py            ← JWT token auth
│   ├── matching.py        ← ML cosine similarity matching
│   ├── database.py        ← PostgreSQL connection
│   ├── requirements.txt   ← Python packages
│   └── Dockerfile
├── flutter_app/           ← Flutter mobile app
│   ├── lib/
│   │   ├── main.dart      ← App entry point
│   │   ├── models/        ← Dart data models
│   │   ├── services/      ← API service layer
│   │   ├── providers/     ← State management (Provider)
│   │   ├── screens/       ← All screens
│   │   │   ├── auth/      ← Login, Register
│   │   │   ├── home/      ← Home, MainNav
│   │   │   ├── session/   ← Detail, Create
│   │   │   ├── chat/      ← Chat, ChatsList
│   │   │   ├── profile/   ← My Profile, Other Profile
│   │   │   └── notifications/
│   │   ├── widgets/       ← Shared UI components
│   │   └── utils/         ← Constants, Theme
│   └── pubspec.yaml
└── docker-compose.yml     ← Backend + DB together
```

---

## ⚙️ PART 1 — Backend Setup (on your PC/laptop)

### Option A: Docker (Recommended — easiest)

**Prerequisites:** Install [Docker Desktop](https://www.docker.com/products/docker-desktop/)

```bash
# 1. Open terminal in the playbuddy folder
cd playbuddy

# 2. Start backend + database together
docker-compose up --build

# API will be running at http://localhost:8000
# Interactive API docs: http://localhost:8000/docs
```

That's it! Docker handles PostgreSQL automatically.

---

### Option B: Manual Setup (without Docker)

**Prerequisites:**
- Python 3.10+ — https://www.python.org/downloads/
- PostgreSQL 14+ — https://www.postgresql.org/download/

```bash
# 1. Create PostgreSQL database
# Open pgAdmin or psql and run:
CREATE USER playbuddy WITH PASSWORD 'playbuddy123';
CREATE DATABASE playbuddy_db OWNER playbuddy;

# 2. Set up Python environment
cd playbuddy/backend
python -m venv venv

# Windows:
venv\Scripts\activate
# Mac/Linux:
source venv/bin/activate

# 3. Install packages
pip install -r requirements.txt

# 4. Start the server
python main.py
# → Running on http://0.0.0.0:8000
```

---

## 📱 PART 2 — Flutter App Setup

### Prerequisites

1. Install **Flutter SDK**: https://docs.flutter.dev/get-started/install
2. Install **Android Studio** (for Android): https://developer.android.com/studio
   - In Android Studio → SDK Manager → install Android SDK
   - Create a virtual device (AVD) — Pixel 6, Android 13 recommended
3. OR install **Xcode** (for iPhone, Mac only): https://developer.apple.com/xcode/

### Verify Flutter is installed
```bash
flutter doctor
# All items should show ✓ (or warnings only)
```

---

### Configure the API URL

**This is the most important step!** The app needs to know where your backend is.

Open `flutter_app/lib/utils/constants.dart` and change `baseUrl`:

| Where you're running the app | Set baseUrl to |
|---|---|
| Android Emulator on same PC | `http://10.0.2.2:8000` ✅ (default) |
| iOS Simulator on same Mac | `http://localhost:8000` |
| **Physical Android/iPhone** | `http://YOUR_PC_IP:8000` |

**To find your PC's local IP:**
- Windows: Open CMD → type `ipconfig` → look for IPv4 Address (e.g. `192.168.1.5`)
- Mac/Linux: Open Terminal → type `ifconfig` → look for `inet` under `en0`

So for a physical phone, set:
```dart
static const baseUrl = 'http://192.168.1.5:8000';  // use YOUR actual IP
```

> ⚠️ Your phone and PC must be on the **same Wi-Fi network**!

---

### Run the Flutter App

```bash
# 1. Go to flutter folder
cd playbuddy/flutter_app

# 2. Download dependencies
flutter pub get

# 3. Check connected devices
flutter devices
# Should show emulator or physical device

# 4. Run the app
flutter run

# To run on a specific device:
flutter run -d emulator-5554      # Android emulator
flutter run -d "iPhone 15"        # iOS simulator
```

---

### Build APK (install on Android phone directly)

```bash
cd playbuddy/flutter_app

# Build release APK
flutter build apk --release

# Find APK at:
# build/app/outputs/flutter-apk/app-release.apk

# Install on connected phone:
flutter install
```

Transfer the APK to your phone via USB/WhatsApp/Google Drive and install it.

---

## 🚀 PART 3 — Using the App

### First-time Setup

1. **Register** → Enter name, email, password, city
2. **Pick your sports** → Cricket, Football, Badminton, etc.
3. **Choose skill level** → Beginner / Intermediate / Advanced

---

### Features Guide

#### 🏠 Home Screen
- **Sessions tab** — Browse all upcoming sports sessions
- **Filter by sport** — Tap the sport chips at the top to filter
- **Find Players tab** — ML-powered player suggestions based on your sports & skill level
- **Pull down** to refresh

#### ➕ Create Screen
- Fill in session title, sport, description, venue, date/time
- Set max players and required skill level
- Tap **Create Session** — players in your area can now find and join!

#### 📋 Session Detail
- View full session info, organiser profile, and current participants
- Tap **Request to Join** → organiser gets a notification
- Organiser can **Accept / Decline** join requests from this screen
- Tap **Open Group Chat** → chat with all participants

#### 💬 Chat Screen
- Real-time group chat for each session
- Messages auto-refresh every 5 seconds
- Organiser uses it to coordinate: "Bring your own bat", "Meet at Gate 3", etc.

#### 👤 Profile Screen
- View and edit your name, bio, city, sports, skill level
- See your average rating and total ratings
- Tap the **star icon** on anyone's profile to rate them (1–5 stars)

#### 🔔 Notifications
- **Join Request** → someone wants to join your session
- **Accepted / Declined** → your join request was reviewed
- Tap a notification to mark it as read
- Bell icon on home shows unread count badge

---

## 🗄️ Database Tables

| Table | Purpose |
|---|---|
| users | Player profiles, skill levels, sports preferences |
| sessions | Sports sessions with time, location, max players |
| participants | Who joined which session + status (pending/accepted/declined) |
| messages | Group chat messages per session |
| ratings | 1–5 star ratings between players |
| notifications | In-app alerts for join requests, acceptances, etc. |

---

## 🤖 ML Matching (Cosine Similarity)

The "Find Players" tab uses **scikit-learn cosine similarity**:
- Encodes each user as a vector: sports (one-hot) + skill level + city
- Computes similarity between you and all other users
- Returns the top 10 most compatible players

This is the core ML feature from your project abstract!

---

## 🐛 Troubleshooting

| Problem | Fix |
|---|---|
| App can't connect to backend | Check `baseUrl` in constants.dart matches your IP |
| "Connection refused" on phone | Make sure PC and phone are on same Wi-Fi |
| Flutter run fails | Run `flutter doctor` and fix any issues shown |
| Docker error "port in use" | Another app is using port 8000. Change to 8001 in docker-compose.yml and constants.dart |
| Login says "Invalid credentials" | Register first, then log in |
| `flutter pub get` fails | Check your Flutter SDK version: `flutter --version` |

---

## 📞 API Reference (Quick)

All endpoints require `Authorization: Bearer <token>` except /auth/*

```
POST /auth/register     → Register new user
POST /auth/login        → Login, get token

GET  /users/me          → My profile
PUT  /users/me          → Update profile
GET  /users/match/suggestions → ML player suggestions

GET  /sessions          → List sessions (filter: ?sport=Cricket&city=Hyderabad)
POST /sessions          → Create session
GET  /sessions/{id}     → Session detail

POST /sessions/{id}/join          → Request to join
PUT  /sessions/{id}/participants/{uid} → Accept/decline (organiser only)

GET  /sessions/{id}/messages      → Get chat messages
POST /sessions/{id}/messages      → Send message

POST /ratings                     → Rate a player
GET  /users/{id}/ratings          → Get ratings for user

GET  /notifications               → My notifications
PUT  /notifications/{id}/read     → Mark as read
```

Full interactive docs: **http://localhost:8000/docs** (Swagger UI)

---

*PlayBuddy — Built by M.Kavya Sri, V.Varshini, Umme Hani*
