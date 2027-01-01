import 'dart:typed_data';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import '../../core/constants/storage_config.dart';
import '../../core/errors/app_failure.dart';
import '../models/circular_issue.dart';

/// The Bursar's side of an uploaded circular: sends the picture or file to the
/// private bucket, and fetches it back. Files are never overwritten, so a
/// correction uploads a new file.
class CircularFileService {
  final http.Client _client;
  final String _baseUrl;

  CircularFileService({http.Client? client, String baseUrl = StorageConfig.baseUrl})
      : _client = client ?? http.Client(),
        _baseUrl = baseUrl;

  Uri _uri(String key) => Uri.parse(
        '${_baseUrl.replaceAll(RegExp(r'/+$'), '')}/files/'
        '${key.split('/').map(Uri.encodeComponent).join('/')}',
      );

  Future<String> _token() async {
    final token = await FirebaseAuth.instance.currentUser?.getIdToken();
    if (token == null) {
      throw const UnauthorizedActionFailure('Please sign in again.');
    }
    return token;
  }

  /// Uploads [bytes] for one student and returns what to store on his record.
  Future<IssuedFile> upload(
    String semester,
    String paymentNumber,
    String name,
    Uint8List bytes,
    String contentType,
  ) async {
    final key = IssuedFile.keyFor(semester, paymentNumber, name);
    final file = IssuedFile(
      name: name,
      key: key,
      contentType: contentType,
      size: bytes.length,
    );
    final problems = CircularIssue.uploaded(semester, paymentNumber, 'x', file)
        .problems
        .where((p) => !p.startsWith('Say which class'));
    if (problems.isNotEmpty) throw CircularFailure(problems.join(' '));
    try {
      final response = await _client
          .put(
            _uri(key),
            headers: {'Authorization': 'Bearer ${await _token()}'},
            body: bytes,
          )
          .timeout(const Duration(minutes: 5));
      if (response.statusCode != 201) {
        throw CircularFailure(
          response.statusCode == 409
              ? 'A file with this name was already sent. Rename it.'
              : 'Could not send the file. Try again.',
        );
      }
      return file;
    } on AppFailure {
      rethrow;
    } catch (_) {
      throw const CircularFailure(
        'Could not send the file. Check your connection and try again.',
      );
    }
  }

  Future<Uint8List> download(IssuedFile file) async {
    try {
      final response = await _client.get(
        _uri(file.key),
        headers: {'Authorization': 'Bearer ${await _token()}'},
      ).timeout(const Duration(minutes: 2));
      if (response.statusCode != 200) {
        throw const CircularFailure('Could not get the file. Try again.');
      }
      return response.bodyBytes;
    } on AppFailure {
      rethrow;
    } catch (_) {
      throw const CircularFailure('Could not get the file. Try again.');
    }
  }
}
