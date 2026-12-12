# Attendance Checker (QR-based)

## Student Information

- **Full Name:** IJ Cromwell Taban Serrano
- **Course:** CSIT284 Capstone
- **Year and Section:** BSIT 3, G02
- **Workstation Number:** 32

## Project Overview

**Problem:** Taking attendance by calling names or passing around a sign-in sheet takes class time, is easy to get wrong, and the paper records are hard to keep and count.

**Intended users:**
- **Teachers**, who log in, start a class session, watch attendance update and review the summary.
- **Students**, who check in from their own device without needing an account.

**Purpose:** Attendance Checker is a Flutter app that makes recording attendance in a classroom fast and paperless. The teacher logs in and starts a class session, and the app shows a QR code. Students scan it with their device camera (or type the 4-digit code) to mark themselves present, and the teacher sees who is present for that session.

## Project Objectives

The application aims to:

- Replace paper attendance sheets with a quick, paperless QR-based check-in
- Let students mark themselves present in a few seconds from their own device
- Prevent misuse of old codes by making each session code expire after 15 minutes or when the teacher ends the session
- Give the teacher a live view of who is present and absent, with a summary and attendance rate
- Keep the teacher's tools behind a login, while students check in without an account

## Features

### Core Features

- Teacher generates a QR code (with a 4-digit session code) per class session
- Students scan the QR code, or enter the code manually, to mark themselves present
- Attendance list view showing each student's status (Present / Absent)

### Additional Features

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

## Technologies Used

- **Flutter** and **Dart**: app framework and language
- **Firebase Authentication** (email and password, REST API): teacher login
- **Cloud Firestore** (REST API): stores students and class sessions
- **Firebase Security Rules**: validate the data saved to Firestore
- **`http`**: sends requests to the Firebase REST APIs
- **`qr_flutter`**: displays the session QR code
- **`mobile_scanner`**: scans the QR code with the device camera
- **Material 3**: UI components and theme
- **REST API**: all communication with Firebase goes over HTTPS REST
- **Git and GitHub**: version control and hosting

## Software Design

### Architecture

The app uses a **layered architecture** with a clear separation of concerns. The user interface never talks to Firebase directly; it goes through the service layer.

```mermaid
flowchart TD
    UI["Presentation layer: screens and widgets"] --> SVC["Service layer: AuthService, FirestoreService"]
    SVC --> MODEL["Model: Student, SessionStatus"]
    SVC -->|HTTPS REST| FB["Firebase: Authentication and Cloud Firestore"]
```

| Layer | Classes | Responsibility |
|---|---|---|
| Presentation | `WelcomeScreen`, `LoginScreen`, `HomeScreen`, `SessionScreen`, `CheckInScreen`, `ScanScreen`, `SummaryScreen`, `StatCard` | Show data and react to the user |
| Service | `AuthService`, `FirestoreService` | Talk to the Firebase REST APIs and handle errors |
| Model | `Student`, `SessionStatus` | Represent the data |

### Class design

```mermaid
classDiagram
    class AuthService {
        -String idToken
        +AuthService instance$
        +bool isLoggedIn
        +signIn(email, password)
        +signOut()
    }
    class FirestoreService {
        +getStudents()
        +addStudent(name)
        +setPresent(id, value)
        +updateName(id, name)
        +deleteStudent(id)
        +createSession(code)
        +endSession(id)
        +checkSession(code)
        -_run(request)
    }
    class Student {
        +String id
        +String name
        +bool isPresent
    }
    class SessionStatus {
        <<enumeration>>
        valid
        invalid
        expired
        ended
    }
    class AuthException
    class FirestoreException
    class LoginScreen
    class HomeScreen
    class SessionScreen
    class CheckInScreen
    Exception <|.. AuthException
    Exception <|.. FirestoreException
    LoginScreen --> AuthService : signs in with
    HomeScreen --> FirestoreService : uses
    SessionScreen --> FirestoreService : uses
    CheckInScreen --> FirestoreService : uses
    FirestoreService --> Student : creates
    FirestoreService --> SessionStatus : returns
    AuthService ..> AuthException : throws
    FirestoreService ..> FirestoreException : throws
```

### Database design (ERD)

```mermaid
erDiagram
    STUDENTS {
        string name
        boolean isPresent
    }
    SESSIONS {
        string code
        string createdAt
        boolean active
    }
```

The two collections are independent. A successful check-in validates the code against `sessions`, then sets `isPresent` on the student's document.

### Object-oriented principles applied

- **Encapsulation:** `Student` has `final` fields. `AuthService` has a private constructor and keeps the login token private. The screens' state classes (such as `_HomeScreenState`) are private.
- **Abstraction:** screens call methods like `setPresent()` or `checkSession()` and know nothing about URLs, JSON or HTTP.
- **Inheritance:** every screen extends `StatelessWidget` or `StatefulWidget`.
- **Polymorphism:** screens override `build()`. `AuthException` and `FirestoreException` implement `Exception`, so the screens can handle them as errors.
- **Composition:** `HomeScreen` builds its UI from smaller widgets such as `StatCard`.
- **Single responsibility:** `AuthService` only handles login, `FirestoreService` only handles data, and `Student` only holds data.

### Design patterns

- **Singleton:** `AuthService.instance` keeps one shared login state for the whole app.
- **Service layer:** `FirestoreService` hides the REST API and turns documents into `Student` objects.
- **Centralized error handling:** every request passes through one `_run()` method, which handles timeouts and status codes.
- **Enumeration:** `SessionStatus` replaces error strings with a fixed set of results.

## Installation and Setup Instructions

### Requirements

- [Flutter SDK](https://docs.flutter.dev/get-started/install)
- [Git](https://git-scm.com/downloads)
- Google Chrome (or an Android/iOS device or emulator)
- A Firebase project with Cloud Firestore and Email/Password sign-in enabled
- A camera (or a webcam in Chrome) to use QR scanning

### Steps

1. **Clone the repository**
   ```
   git clone https://github.com/ijtserrano/CSIT284-Capstone-Serrano.git
   ```
2. **Open the Flutter project folder**
   ```
   cd CSIT284-Capstone-Serrano/capstone_serrano
   ```
3. **Install the dependencies**
   ```
   flutter pub get
   ```
4. **Configure the Firebase credentials**
   - Follow `capstone_serrano/database/firestore_setup.md` to set up the Firestore database, the security rules and the teacher account.
   - Copy the **Web API Key** from the Firebase console under **Project settings > General**. The key is **not** stored in this repository.
5. **Run the app with the API key**
   ```
   flutter run -d chrome --dart-define=FIREBASE_API_KEY=your_web_api_key
   ```
   To run on an Android phone or emulator, list the devices with `flutter devices` and use the device ID:
   ```
   flutter run -d your_device_id --dart-define=FIREBASE_API_KEY=your_web_api_key
   ```
   If the key is missing, requests fail with "Bad request (400)" or "Invalid API key".
   If the Android build stops with an Android Gradle Plugin version error, add `--android-skip-build-dependency-validation` to the command.
6. **Log in as the teacher** from the first screen, or choose **Student Check-in** to check in as a student.

### Database

Follow `capstone_serrano/database/firestore_setup.md`. It explains how to create the Firebase project, the `students` and `sessions` collections, the security rules (`firestore.rules`), the sample data and the teacher account.

### Camera permission

- **Chrome:** allow camera access when the browser asks (works on `localhost` or HTTPS)
- **Android:** the `INTERNET` and `CAMERA` permissions are declared in `AndroidManifest.xml`
- **iOS:** `NSCameraUsageDescription` is declared in `Info.plist`

### Testing the scan

1. Log in as the teacher, tap **Start session** and show the QR code.
2. On another device, or with a photo of the QR code on a phone, open **Student Check-in**.
3. Choose a name and tap **Scan QR Code**.

Note: the QR code contains only the 4-digit session code, so a general QR scanner app will just show the number.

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

## Application Architecture

### System architecture

```
Flutter app (student or teacher device)
 ├─ Screens (UI)         lib/screens/
 ├─ Services             lib/services/
 │    ├─ auth_service.dart        -> Firebase Authentication REST API (teacher sign-in)
 │    └─ firestore_service.dart   -> Cloud Firestore REST API (students and sessions)
 └─ Model                lib/models/student.dart
                │
                │  HTTPS requests with the Web API key
                ▼
   Firebase: Authentication + Cloud Firestore
```

### Navigation flow

```
Welcome
 ├─ Student Check-in ── Scan QR (camera)
 └─ Teacher Login ──── Dashboard ─┬─ Start Session (QR code + countdown)
                                  ├─ Summary
                                  ├─ Student details
                                  └─ Log out ── back to Welcome
```

### Database structure

| Collection | Fields |
|---|---|
| `students` | `name` (string), `isPresent` (boolean) |
| `sessions` | `code` (string), `createdAt` (string, ISO 8601, UTC), `active` (boolean) |

See `capstone_serrano/database/firestore_setup.md` for sample documents and the security rules.

### State management approach

The app uses Flutter's built-in state management: `StatefulWidget` with `setState`, and `FutureBuilder` to load data. No external state management package is used. The teacher's login state is held by a single `AuthService` instance.

### API integrations

- **Firebase Authentication REST API** (`accounts:signInWithPassword`): teacher sign-in with email and password
- **Cloud Firestore REST API**: create, read, update and delete students and sessions, and query sessions by code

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

## For the Instructor

To run the project you need two things that are **not** in this repository, because they are credentials:

1. The Firebase **Web API Key**, used in the `--dart-define=FIREBASE_API_KEY=...` command above
2. The **teacher login** (email and password) for the Teacher Login screen

Both are provided separately with the submission. Students do not need a login: choose **Student Check-in** on the first screen.

## Scope

- One class/section only
- No reports export

## Known Limitations

- **Login protects the screens, not the database.** The Firestore rules accept requests that carry only the API key, because the app does not send the teacher's login token with each request. The rules validate the shape of every document and close all other collections.
- **Students are not verified.** A student picks their name from a list, so one student could check in as another. The 4-digit session code is also short, and only expires after 15 minutes or when the teacher ends the session.
- **No attendance history.** Attendance is one Present / Absent status per student for the current class. Use **New Class (reset)** to start fresh; past classes are not kept.
- **Teacher has to sign in again** after the app is restarted or refreshed.
- **Internet connection required.** There is no offline mode.
- **Student list limit.** The app loads up to 100 students, which is enough for one class.
- **Camera requirements.** QR scanning needs camera permission, and in a browser it only works on `localhost` or HTTPS. The QR code holds only the 4-digit code, so a general QR scanner app will just show the number.
- **Testing.** The app was tested in Chrome, on an Android emulator, and on a real Android phone (OPPO Reno5 5G, Android 13). iOS builds were not tested. The project has no automated tests yet, only a placeholder test.
- **Scope.** One class/section only, and no reports export.

## Future Improvements

- Keep **attendance history per session**, with reports and export (CSV or PDF)
- Add **student accounts or ID verification**, so students can only check in as themselves
- Send the teacher's login token with each request and **tighten the Firestore rules**
- Use **real-time updates**, so the teacher's list changes as soon as a student checks in
- Use **longer, random session codes** or a QR code that refreshes
- Support **multiple classes and sections**
- Add **Late and Excused** attendance statuses, and notifications
- Keep the teacher **signed in** between app restarts
- Add **offline support** and **automated tests**