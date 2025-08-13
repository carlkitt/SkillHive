# SkillHive Flutter & Backend Setup

## Table of Contents
- [Flutter App Setup](#flutter-app-setup)
- [Backend Setup](#backend-setup)
- [Jitsi Meet Video Calls](#jitsi-meet-video-calls)
- [Troubleshooting](#troubleshooting)

---

## Flutter App Setup

1. **Clone the repository:**
   ```
   git clone <your-repo-url>
   ```
2. **Navigate to the project root:**
   ```
   cd SkillHive
   ```
3. **Install dependencies:**
   ```
   flutter pub get
   ```
4. **Run the app:**
   ```
   flutter run
   ```

### Jitsi Meet Video Calls
- The app uses the `jitsi_meet_wrapper` package for video calls.
- The namespace is already set up in the code:
  ```dart
  import 'package:jitsi_meet_wrapper/jitsi_meet_wrapper.dart';
  ```
- If you run the app on a new PC, just run `flutter pub get` to install all dependencies.
- Make sure to configure platform permissions:
  - **Android:** Update `android/app/src/main/AndroidManifest.xml` for camera/microphone permissions.
  - **iOS:** Update `ios/Runner/Info.plist` for camera/microphone permissions.

## Backend Setup

1. **Navigate to the backend folder:**
   ```
   cd backend
   ```
2. **Install dependencies:**
   ```
   npm install
   ```
3. **Start the backend server:**
   ```
   node src/app.js
   ```

## Troubleshooting
- If you get errors about missing packages, always run `flutter pub get` or `npm install` in the respective folder.
- For Jitsi Meet errors, ensure all permissions are set and dependencies are installed.

---

For further help, open an issue or contact the project maintainer.
