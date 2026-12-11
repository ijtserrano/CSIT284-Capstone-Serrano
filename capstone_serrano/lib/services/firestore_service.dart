import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/student.dart';

enum SessionStatus { valid, invalid, expired, ended }

/// Error with a message that is safe to show to the user.
class FirestoreException implements Exception {
  final String message;
  FirestoreException(this.message);

  @override
  String toString() => message;
}

class FirestoreService {
  static const projectId = 'attendance-checker-a9642';
  // The key is NOT stored in the code. Pass it when you run or build:
  //   flutter run -d chrome --dart-define=FIREBASE_API_KEY=your_web_api_key
  static const apiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const root =
      'https://firestore.googleapis.com/v1/projects/$projectId/databases/(default)/documents';
  static const base = '$root/students';
  static const headers = {'Content-Type': 'application/json'};

  /// How long a session code works after it is created.
  static const sessionMinutes = 15;

  /// Runs a request, and throws a FirestoreException with a friendly
  /// message if it fails, times out, or returns a non-2xx status.
  Future<http.Response> _run(Future<http.Response> request) async {
    try {
      final res = await request.timeout(const Duration(seconds: 10));
      if (res.statusCode < 200 || res.statusCode >= 300) {
        throw FirestoreException(_describe(res.statusCode));
      }
      return res;
    } on FirestoreException {
      rethrow;
    } on TimeoutException {
      throw FirestoreException(
          'The request timed out. Check your connection and try again.');
    } catch (_) {
      throw FirestoreException(
          'Could not reach the server. Check your internet connection.');
    }
  }

  String _describe(int code) {
    switch (code) {
      case 400:
        return 'Bad request (400). Check your API key and project settings.';
      case 401:
      case 403:
        return 'Permission denied ($code). Check your Firestore rules and API key.';
      case 404:
        return 'Not found (404). The record may have been deleted.';
      case 429:
        return 'Too many requests (429). Wait a moment and try again.';
      default:
        return code >= 500
            ? 'Server error ($code). Try again later.'
            : 'Request failed ($code).';
    }
  }

  // READ (sorted A-Z by name, case-insensitive)
  Future<List<Student>> getStudents() async {
    final res = await _run(http.get(Uri.parse('$base?key=$apiKey&pageSize=100')));
    final docs = (jsonDecode(res.body)['documents'] ?? []) as List;
    final students = docs.map((d) {
      final f = d['fields'] ?? {};
      return Student(
        id: (d['name'] as String).split('/').last,
        name: f['name']?['stringValue'] ?? '',
        isPresent: f['isPresent']?['booleanValue'] ?? false,
      );
    }).toList();
    students.sort(
        (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return students;
  }

  // CREATE
  Future<void> addStudent(String name) async {
    await _run(http.post(
      Uri.parse('$base?key=$apiKey'),
      headers: headers,
      body: jsonEncode({
        'fields': {
          'name': {'stringValue': name},
          'isPresent': {'booleanValue': false},
        }
      }),
    ));
  }

  // UPDATE
  Future<void> setPresent(String id, bool value) async {
    await _run(http.patch(
      Uri.parse('$base/$id?key=$apiKey&updateMask.fieldPaths=isPresent'),
      headers: headers,
      body: jsonEncode({
        'fields': {
          'isPresent': {'booleanValue': value}
        }
      }),
    ));
  }

  Future<void> updateName(String id, String name) async {
    await _run(http.patch(
      Uri.parse('$base/$id?key=$apiKey&updateMask.fieldPaths=name'),
      headers: headers,
      body: jsonEncode({
        'fields': {
          'name': {'stringValue': name}
        }
      }),
    ));
  }

  // DELETE
  Future<void> deleteStudent(String id) async {
    await _run(http.delete(Uri.parse('$base/$id?key=$apiKey')));
  }

  // CREATE SESSION (returns the new session's id)
  Future<String> createSession(String code) async {
    final res = await _run(http.post(
      Uri.parse('$root/sessions?key=$apiKey'),
      headers: headers,
      body: jsonEncode({
        'fields': {
          'code': {'stringValue': code},
          'createdAt': {'stringValue': DateTime.now().toUtc().toIso8601String()},
          'active': {'booleanValue': true},
        }
      }),
    ));
    final name = jsonDecode(res.body)['name'] as String;
    return name.split('/').last;
  }

  // END SESSION (teacher closes it early)
  Future<void> endSession(String id) async {
    await _run(http.patch(
      Uri.parse('$root/sessions/$id?key=$apiKey&updateMask.fieldPaths=active'),
      headers: headers,
      body: jsonEncode({
        'fields': {
          'active': {'booleanValue': false}
        }
      }),
    ));
  }

  // CHECK A SESSION CODE: valid, invalid, expired, or ended
  Future<SessionStatus> checkSession(String code) async {
    final res = await _run(http.post(
      Uri.parse('$root:runQuery?key=$apiKey'),
      headers: headers,
      body: jsonEncode({
        'structuredQuery': {
          'from': [
            {'collectionId': 'sessions'}
          ],
          'where': {
            'fieldFilter': {
              'field': {'fieldPath': 'code'},
              'op': 'EQUAL',
              'value': {'stringValue': code}
            }
          },
          'limit': 50
        }
      }),
    ));

    final body = jsonDecode(res.body);
    if (body is! List) return SessionStatus.invalid;

    var found = false;
    var anyEnded = false;
    final now = DateTime.now();

    // The same 4-digit code can appear in old sessions, so check them all.
    for (final entry in body) {
      final doc = entry['document'];
      if (doc == null) continue;
      found = true;
      final fields = doc['fields'] ?? {};
      final active = fields['active']?['booleanValue'] ?? true;
      final created =
          DateTime.tryParse(fields['createdAt']?['stringValue'] ?? '');
      final expired = created == null ||
          now.difference(created).inMinutes >= sessionMinutes;

      if (!active) {
        anyEnded = true;
      } else if (!expired) {
        return SessionStatus.valid;
      }
    }

    if (!found) return SessionStatus.invalid;
    return anyEnded ? SessionStatus.ended : SessionStatus.expired;
  }
}