# JomTravel 🇲🇾

**AI-powered travel planner for Malaysia.** Tell JomTravel where and when you're
going, pick the spots you like, and it builds a day-by-day itinerary that's
geographically optimised, weather- and public-holiday aware, and tailored to
your budget, pace, and dietary preferences — all powered by Google Gemini.

Built with Flutter + Firebase as a university mobile-app project.

---

## ✨ Features

### 🧭 Traveler
- **AI trip planning** — suggest attractions for a destination, approve the ones
  you want, then generate a full daily itinerary (Google Gemini).
- **Weather-aware** — pulls the live forecast (Open-Meteo) and flags rainy days,
  suggesting indoor swaps for outdoor stops.
- **Public-holiday aware** — checks Malaysian state/federal holidays against your
  travel dates so you can plan around closures and crowds.
- **Route map** — see your day's stops plotted and connected on Google Maps.
- **Auto packing list & required documents** generated per trip.
- **Community** — publish your itinerary, browse and clone others'.
- **Wishlist** — bookmark business listings and pull them into trip planning.
- Profile with nationality, dietary preference, budget, pace, and interests.

### 🏪 Business Owner
- Register a venue and submit listings for admin approval.
- Dashboard with listing status and visibility analytics (views / saves).
- Approved listings surface to travelers and in trip planning.

### 🛠️ Admin
- Review queue for pending business listings.
- User management: create, edit, suspend, and remove accounts.
- Reports and dashboard overview.

---

## 🏗️ Tech Stack

| Layer | Technology |
|-------|-----------|
| App | Flutter (Dart), Material 3 |
| State | `provider` |
| Auth & DB | Firebase Auth, Cloud Firestore |
| AI | Google Gemini (`google_generative_ai`) |
| Maps & Places | Google Maps Flutter, Places API |
| Weather | Open-Meteo (free, no key) |
| Images | Cloudinary (unsigned upload) |

**Notable engineering details**
- **Gemini response caching** — attraction suggestions and generated itineraries
  are hashed by their input parameters (SHA-256) and cached in Firestore, cutting
  token usage and latency on repeat queries.
- **Model fallback chain** — Gemini calls fall back across model versions and
  surface friendly quota/billing messages on `RESOURCE_EXHAUSTED`.
- **Role-based Firestore security rules** with an admin "tombstone" blocklist so
  deleted accounts are denied access even without an Admin-SDK backend.

---

## 🚀 Getting Started

### Prerequisites
- Flutter SDK (Dart `^3.11.1`)
- A Firebase project (Auth + Firestore enabled)
- API keys: Google Maps, Google Gemini, Cloudinary

### Setup
```bash
# 1. Install dependencies
flutter pub get

# 2. Configure environment variables
cp .env.example .env
#    then fill in your keys in .env

# 3. Add your Firebase config
#    android/app/google-services.json  (not committed)
#    lib/firebase_options.dart         (flutterfire configure)

# 4. Deploy Firestore security rules
firebase deploy --only firestore:rules

# 5. Run
flutter run
```

### Environment variables (`.env`)
```
GOOGLE_MAPS_API_KEY=...
GEMINI_API_KEY=...
CLOUDINARY_CLOUD_NAME=...
CLOUDINARY_UPLOAD_PRESET=...
```
> `.env` is git-ignored. Never commit real keys.

---

## 🧪 Testing

```bash
flutter analyze   # static analysis
flutter test      # unit + widget tests
```

- `test/feature_logic_test.dart` — pure logic: activity classification, rain
  threshold, holiday parsing, destination→state resolution.
- `test/widget_test.dart` — widget rendering (dietary badge).

---

## 📁 Project Structure

```
lib/
├── main.dart                # Entry point: Firebase init + role-based routing
├── models/                  # AppUser, TripPlan, BusinessListing, ...
├── services/                # auth, gemini_trip, places, weather, holiday, ...
├── providers/               # MapProvider
├── screens/
│   ├── auth/                # login, traveler/business register
│   ├── traveler/            # home, plan trip, itinerary, route map, community...
│   ├── business/            # dashboard, create listing
│   └── admin/               # dashboard, manage users, review queue, reports
├── widgets/                 # reusable UI (badges, sheets, dialogs)
└── data/                    # static Malaysia data, state holidays
```

---

## 👥 Team & Workflow

Branch-per-task workflow with peer-reviewed pull requests. See
[CLAUDE.md](CLAUDE.md) for branch naming, commit format, and PR conventions.

- Branches: `type/name/feature` (e.g. `feature/chew/admin-manage-post`)
- Commits: `feat:`, `fix:`, `chore:`, `refactor:`, `docs:`
- No direct pushes to `main`; no self-merges.
