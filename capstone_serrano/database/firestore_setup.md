# Database Setup (Cloud Firestore)

The app stores its data in **Cloud Firestore**. The app talks to it through the
Firestore REST API (see `lib/services/firestore_service.dart`). Teacher login uses
**Firebase Authentication** (email and password).

## 1. Create the Firebase project

1. Go to the [Firebase console](https://console.firebase.google.com) and create a project
   (this project uses the ID `attendance-checker-a9642`; if you use another project,
   change `projectId` in `lib/services/firestore_service.dart`).
2. **Build > Firestore Database > Create database** (start in production mode, any region).
3. **Build > Authentication > Get started > Sign-in method > Email/Password > Enable**.
4. **Authentication > Users > Add user**: create the teacher account (email and password).
5. **Project settings > General**: copy the **Web API Key**. It is passed to the app at run time
   (it is not stored in the repository):

   ```
   flutter run -d chrome --dart-define=FIREBASE_API_KEY=your_web_api_key
   ```

## 2. Collections

### `students`

| Field       | Type    | Description                              |
|-------------|---------|------------------------------------------|
| `name`      | string  | Student's full name                      |
| `isPresent` | boolean | `true` once the student has checked in   |

Example document:

```json
{ "name": "Ana Reyes", "isPresent": false }
```

### `sessions`

| Field       | Type    | Description                                                        |
|-------------|---------|--------------------------------------------------------------------|
| `code`      | string  | 4-digit code shown as a QR code for the class session              |
| `createdAt` | string  | ISO 8601 time the session started (a code expires 15 minutes later) |
| `active`    | boolean | `false` after the teacher ends the session                          |

Example document:

```json
{ "code": "4821", "createdAt": "2026-12-10T09:00:00.000", "active": true }
```

Document IDs are generated automatically by Firestore. `sample_data.json` shows
sample data for both collections.

## 3. Security rules

Copy `firestore.rules` from this folder into **Firestore Database > Rules** and click **Publish**.

Note: the app calls the REST API with the API key and does not send the teacher's login
token, so the rules allow requests without sign-in but validate the shape of each document
and close every other collection. Teacher login is enforced in the app's screens.
Making the rules require sign-in would need the app to send the teacher's token with each
request.

## 4. Sample data (optional)

Add the sample students with the PowerShell script in this folder:

```
cd database
.\seed_students.ps1 -ApiKey "your_web_api_key"
```

Or add them by hand in the console: **Firestore Database > Start collection** `students`,
then add documents with a string field `name` and a boolean field `isPresent`.

The `sessions` collection is created automatically when the teacher taps
**Generate Session QR**.