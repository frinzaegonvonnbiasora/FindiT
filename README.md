# FindiT

Cross-platform lost-and-found web and Android mobile application built with Flutter, Dart, and Firebase to help users report, browse, and recover lost or found items.

**Live Web App:** https://findit-5880b.web.app

---

## Tech Stack

- **Frontend / Mobile:** Flutter, Dart (Web & Android)
- **Backend & Cloud:** Firebase Authentication, Cloud Firestore, Firebase Storage, Firebase Hosting
- **Version Control:** Git & GitHub

---

## Key Features

- Report lost or found items with descriptions, status updates, and media uploads.
- Real-time data synchronization across web and Android clients via Cloud Firestore.
- User authentication and cloud asset storage powered by Firebase.
- Deployed web build accessible on Firebase Hosting.

---

## Running Locally

1. Clone the repository:
   `git clone https://github.com/frinzaegonvonnbiasora/FindiT.git`
   `cd FindiT`

2. Install Flutter dependencies:
   `flutter pub get`

3. Configure Firebase for your environment (FlutterFire / Firebase config files) and run the app:
   `flutter run -d chrome` (for web) or `flutter run` (for connected device/emulator)

---

## Project Structure

- `lib/` — Dart application source code, UI screens, models, and Firebase services
- `web/` — Web-specific entry point and hosting assets
- `android/` — Android platform configuration and build files
- `pubspec.yaml` — Flutter package dependencies and asset declarations
