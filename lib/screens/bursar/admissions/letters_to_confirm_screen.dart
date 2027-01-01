import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure.dart';
import '../../../data/models/letter_to_confirm.dart';
import '../../../data/repositories/fee_repository.dart';
import '../../../data/services/admission_api.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/common/app_loading_indicator.dart';
import '../../../widgets/common/class_history_button.dart';
import '../../../widgets/common/class_setup_view.dart';

/// Admission letters the Registrar's office has put up for review. The Bursar
/// confirms each one against the class values as they are now; a class with
/// auto-confirm on never waits here. Assistants see the list only.
class LettersToConfirmScreen extends StatefulWidget {
  final bool canConfirm;
  const LettersToConfirmScreen({super.key, required this.canConfirm});

  @override
  State<LettersToConfirmScreen> createState() => _LettersToConfirmScreenState();
}

class _LettersToConfirmScreenState extends State<LettersToConfirmScreen> {
  final _api = AdmissionApi();
  late Future<List<LetterToConfirm>> _letters = _api.lettersToConfirm();
  String? _confirming;

  @override
  void dispose() {
    _api.close();
    super.dispose();
  }

  Future<void> _confirm(LetterToConfirm letter) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _confirming = letter.id);
    try {
      await _api.confirmLetter(letter.id);
      messenger.showSnackBar(SnackBar(
        content: Text('Confirmed the letter for ${letter.fullName}.'),
      ));
    } on AppFailure catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) {
        setState(() {
          _confirming = null;
          _letters = _api.lettersToConfirm();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Admission letters')),
        body: SafeArea(
          child: FutureBuilder<List<LetterToConfirm>>(
            future: _letters,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const AppLoadingIndicator();
              }
              final error = snapshot.error;
              if (error is AppFailure) return AppInlineError(failure: error);
              final letters = snapshot.data ?? const [];
              if (letters.isEmpty) {
                return const Center(
                  child: Text('No letters are waiting for the Bursar.'),
                );
              }
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  for (final letter in letters)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(letter.fullName,
                                style: Theme.of(context).textTheme.titleMedium),
                            Text('${letter.className} · ${letter.semester}'),
                            Text('Starts ${letter.startDate}'),
                            const SizedBox(height: 12),
                            ClassSetupView(setup: letter.setup),
                            if (letter.setup != null && letter.track != null)
                              ClassHistoryButton(
                                load: () => FeeRepository()
                                    .classSetupHistory(letter.track!, 1, 1),
                              ),
                            if (widget.canConfirm) ...[
                              const SizedBox(height: 12),
                              ElevatedButton(
                                onPressed: letter.setup == null ||
                                        _confirming != null
                                    ? null
                                    : () => _confirm(letter),
                                child: Text(_confirming == letter.id
                                    ? 'Confirming…'
                                    : 'Confirm letter'),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      );
}
