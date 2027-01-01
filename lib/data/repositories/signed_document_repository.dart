import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../core/errors/app_failure.dart';
import '../models/signed_document.dart';
import '../services/connectivity_guard.dart';

part 'signed_document_repository_col.dart';
part 'signed_document_repository_edit.dart';
part 'signed_document_repository_return_it.dart';

/// Stored result documents (`signed_documents`). The rules decide who may do
/// what; the messages here say what went wrong in plain words.
class SignedDocumentRepository {
}
