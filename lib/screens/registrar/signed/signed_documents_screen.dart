import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/utils/staff_access.dart';
import '../../../data/models/signed_document.dart';
import '../../../data/repositories/signed_document_repository.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/common/app_loading_indicator.dart';
import '../../../widgets/staff/section_drawers.dart';

part 'signed_documents_screen_signed_documents_screen.dart';

class _DocumentList extends StatelessWidget {
  final Stream<List<SignedDocument>> stream;
  final bool Function(SignedDocument)? keep;
  final String empty;

  const _DocumentList({required this.stream, required this.empty, this.keep});

  @override
  Widget build(BuildContext context) {
    final me = FirebaseAuth.instance.currentUser?.uid;
    return StreamBuilder<List<SignedDocument>>(
      stream: stream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return AppErrorDisplay(
            failure: const CourseworkFailure(
              'Could not load the documents. Check your connection.',
            ),
            onRetry: () {},
          );
        }
        final all = snapshot.data;
        if (all == null) return const AppLoadingIndicator();
        final shown = [
          for (final d in all)
            if (keep == null || keep!(d)) d,
        ];
        if (shown.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(empty, textAlign: TextAlign.center),
            ),
          );
        }
        return ListView(
          children: [
            for (final d in shown)
              ListTile(
                leading: Icon(
                  d.isReleased ? Icons.verified : Icons.draw_outlined,
                ),
                title: Text('${d.title}: ${d.studentName}'),
                subtitle: Text(
                  '${d.admissionNumber} · ${d.status.label}'
                  '${d.signerName == null ? '' : ' · for ${d.signerName}'}'
                  '${d.signedBy(me ?? '') ? ' · you signed' : ''}'
                  '${d.updatedAt == null ? '' : ' · ${DateFormat('d MMM').format(d.updatedAt!)}'}',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push(AppRoutes.signedDocument, extra: d.id),
              ),
          ],
        );
      },
    );
  }
}
