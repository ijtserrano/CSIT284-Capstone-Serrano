# Attendance Checker (QR-based)

**Name:** IJ Cromwell Taban Serrano
**Workstation Number:** 32

## Project Description

Attendance Checker is a Flutter app that makes recording attendance in a classroom fast and paperless. The teacher starts a class session and the app shows a QR code. Students scan it with their device camera (or type the 4-digit code) to mark themselves present. The teacher can then open the attendance list to see who is present for that session.

## Core Features

- Teacher generates a QR code (with a 4-digit session code) per class session
- Students scan the QR code, or enter the code manually, to mark themselves present
- Attendance list view showing each student's status (Present / Absent)

## Additional Features

- **Session expiry:** a session code works for 15 minutes, with a live countdown on the teacher's screen
- **End Session:** the teacher can close a session early; starting a new session closes the previous one
- **Student management:** add, edit and delete students, with a confirmation before deleting
- **Search and filter:** search by name and filter by All / Present / Absent
- **Color-coded status:** present students show in green, absent students in red; the list is sorted A-Z
- **Attendance summary:** total, present and absent counts with an attendance percentage and progress bar
- **New Class (reset):** sets every student back to Absent for the next class
- **Error handling:** failed or timed-out requests show a clear message with a Retry option instead of a false success

## How It Works

1. The teacher opens **Start Session** and taps **Generate Session QR**.
2. A QR code and 4-digit session code appear, with a countdown.
3. A student opens **Check In**, selects their name, and taps **Scan QR Code** (or types the code).
4. The app checks that the session is valid, not expired and not ended, then marks the student present.
5. The teacher checks the home screen or **Summary** to see attendance.

## Scope

- One class/section only
- No reports export

## Tech Stack

- Flutter / Dart
- Cloud Firestore (accessed through the Firestore REST API with the `http` package)
- `qr_flutter` to display the session QR code
- `mobile_scanner` to scan the QR code with the camera

## Setup

### Requirements

- [Flutter SDK](https://docs.flutter.dev/get-started/install)
- A Firebase project with a Cloud Firestore database and a Web API key
- A device with a camera (or Chrome with a webcam) to use QR scanning

### Firestore data

The app uses two collections:

- `students` with fields `name` (string) and `isPresent` (boolean)
- `sessions` with fields `code` (string), `createdAt` (string, ISO 8601) and `active` (boolean)

### Run the app

The API key is **not** stored in this repository. Pass your Firebase Web API key when you run the app:

```
cd capstone_serrano
flutter pub get
flutter run -d chrome --dart-define=FIREBASE_API_KEY=your_web_api_key
```

You can find the key in the Firebase console under **Project settings > General > Web API Key**.

### Camera permission

- **Chrome:** allow camera access when the browser asks (works on `localhost` or HTTPS)
- **Android:** the `CAMERA` permission is already declared in `AndroidManifest.xml`
- **iOS:** `NSCameraUsageDescription` is already declared in `Info.plist`

### Testing the scan

1. Open **Start Session** and generate a QR code.
2. Show the QR code to the camera on another device, for example a photo on a phone.
3. Open **Check In**, choose a name and tap **Scan QR Code**.

Note: the QR code contains only the 4-digit session code, so a general QR scanner app will just show the number.