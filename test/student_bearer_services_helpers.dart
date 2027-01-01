// ignore_for_file: unused_import
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:school_app/core/errors/app_failure.dart';
import 'package:school_app/data/services/fee_lookup_service.dart';
import 'package:school_app/data/services/uhpab_service.dart';

// Phase 3.5 step 3: students are known by their sign-in token. The number is
// never sent; the Worker takes it from the account's link.

http.Response hJson(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);
