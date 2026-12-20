import 'dart:convert';
import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import '../../core/constants/storage_config.dart';
import '../../core/constants/upload_rules.dart';
import '../../core/errors/app_failure.dart';
import '../../core/utils/safe_file_name.dart';

part 'storage_service_validate_before_upload.dart';
part 'storage_service_download_for_offline.dart';

/// Storage Worker client (R2). The Worker enforces access; app checks only fail
/// early.
class StorageService {
  final http.Client _client;
  final FirebaseAuth? _auth;
  final String _baseUrl;

  StorageService({
    http.Client? client,
    FirebaseAuth? auth,
    String baseUrl = StorageConfig.baseUrl,
  })  : _client = client ?? http.Client(),
        _auth = auth,
        _baseUrl = baseUrl;
}

/// A PUT whose body is streamed from disk, read only as fast as it is sent.
class _FileUpload extends http.BaseRequest {
  final Stream<List<int>> _body;

  _FileUpload(Uri url, this._body) : super('PUT', url);

  @override
  http.ByteStream finalize() {
    super.finalize();
    return http.ByteStream(_body);
  }
}
