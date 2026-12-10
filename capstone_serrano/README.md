# Attendance Checker (QR-based)

**Name:** IJ Cromwell Taban Serrano
**Workstation Number:** 32
**Course:** CSIT284 Capstone

## Project Description

Attendance Checker is a Flutter app that makes recording attendance in a classroom fast and paperless. The teacher logs in and starts a class session, and the app shows a QR code. Students scan it with their device camera (or type the 4-digit code) to mark themselves present. The teacher can then see on the dashboard who is present for that session.

## Screenshots

| Welcome | Teacher login |
|---|---|
| ![Welcome](capstone_serrano/docs/screenshots/01-welcome.png) | ![Teacher login](capstone_serrano/docs/screenshots/02-teacher-login.png) |

| Teacher dashboard | Session QR code |
|---|---|
| ![Dashboard](capstone_serrano/docs/screenshots/03-dashboard.png) | ![Session QR](capstone_serrano/docs/screenshots/04-session-qr.png) |

| Student check-in | Summary |
|---|---|
| ![Student check-in](capstone_serrano/docs/screenshots/05-student-checkin.png) | ![Summary](capstone_serrano/docs/screenshots/06-summary.png) |

## Core Features

- Teacher generates a QR code (with a 4-digit session code) per class session
- Students scan the QR code, or enter the code manually, to mark themselves present
- Attendance list view showing each student's status (Present / Absent)

## Additional Features

- **Teacher login:** the teacher signs in with email and password (Firebase Authentication); students check in without an account
- **Dashboard:** stat cards for total, present, absent and attendance rate, a student list, and quick actions
- **Session expiry:** a session code works for 15 minutes, with a live countdown on the teacher's screen
- **End Session:** the teacher can close a session early; starting a new session closes the previous one
- **Student management:** add, edit and delete students, with a confirmation before deleting
- **Search and filter:** search by name and filter by All / Present / Absent; the list is sorted A-Z
- **Color-coded status:** present students show in green, absent students in red
- **Attendance summary:** total, present and absent counts with an attendance percentage and progress bar
- **New Class (reset):** sets every student back to Absent for the next class
- **Error handling:** failed or timed-out requests show a clear message with a Retry option instead of a false success

## How It Works

1. The teacher opens the app, taps **Teacher Login** and signs in.
2. On the dashboard, the teacher taps **Start session**. A QR code and 4-digit session code appear, with a countdown.
3. A student opens the app, taps **Student Check-in**, selects their name, and taps **Scan QR Code** (or types the code).
4. The app checks that the session is valid, not expired and not ended, then marks the student present.
5. The teacher sees the attendance update on the dashboard and in **Summary**, and can end the session or start a new class.

## Tech Stack

- Flutter / Dart
- Cloud Firestore (accessed through the Firestore REST API with the `http` package)
- Firebase Authentication (email and password, through the REST API)
- `qr_flutter` to display the session QR code
- `mobile_scanner` to scan the QR code with the camera

## Project Structure

```
CSIT284-Capstone-Serrano/
├── README.md
└── capstone_serrano/            Flutter project
    ├── lib/
    │   ├── main.dart            App entry point
    │   ├── models/              Student model
    │   ├── screens/             Welcome, login, dashboard, session, check-in, scan, summary, detail
    │   ├── services/            firestore_service.dart, auth_service.dart
    │   ├── theme/               Colors and app theme
    │   └── widgets/             Reusable widgets
    ├── database/                Firestore setup guide, security rules, sample data, seed script
    ├── docs/screenshots/        App screenshots used in this README
    ├── test/
    ├── web/, android/, ios/, ...  Platform folders
    └── pubspec.yaml             Dependencies and configuration
```

## Setup

### Requirements

- [Flutter SDK](https://docs.flutter.dev/get-started/install)
- A Firebase project with Cloud Firestore and Email/Password sign-in enabled (see `capstone_serrano/database/firestore_setup.md`)
- A device with a camera (or Chrome with a webcam) to use QR scanning

### Database

Follow `capstone_serrano/database/firestore_setup.md`. It explains how to create the Firebase project, the `students` and `sessions` collections, the security rules (`firestore.rules`), the sample data and the teacher account.

### Run the app

The API key is **not** stored in this repository. Pass your Firebase Web API key when you run the app:

```
cd capstone_serrano
flutter pub get
flutter run -d chrome --dart-define=FIREBASE_API_KEY=your_web_api_key
```

You can find the key in the Firebase console under **Project settings > General > Web API Key**. If the key is missing, requests fail with "Bad request (400)" or "Invalid API key".

### Camera permission

- **Chrome:** allow camera access when the browser asks (works on `localhost` or HTTPS)
- **Android:** the `CAMERA` permission is declared in `AndroidManifest.xml`
- **iOS:** `NSCameraUsageDescription` is declared in `Info.plist`

### Testing the scan

1. Log in as the teacher, tap **Start session** and show the QR code.
2. On another device, or with a photo of the QR code on a phone, open **Student Check-in**.
3. Choose a name and tap **Scan QR Code**.

Note: the QR code contains only the 4-digit session code, so a general QR scanner app will just show the number.

## For the Instructor

To run the project you need two things that are **not** in this repository, because they are credentials:

1. The Firebase **Web API Key**, used in the `--dart-define=FIREBASE_API_KEY=...` command above
2. The **teacher login** (email and password) for the Teacher Login screen

Both are provided separately with the submission. Students do not need a login: choose **Student Check-in** on the first screen.

## Scope

- One class/section only
- No reports export

## Known Limitations

- Teacher login protects the app's screens. The Firestore rules still accept requests that carry only the API key, because the app does not send the teacher's login token with each request. The rules validate the shape of every document and close all other collections.
- The teacher has to sign in again after the app is restarted or refreshed.
- Attendance is stored as one Present / Absent status per student for the current class. Use **New Class (reset)** to start fresh; past classes are not kept as history.