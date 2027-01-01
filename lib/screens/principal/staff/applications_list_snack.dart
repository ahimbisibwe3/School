part of 'applications_list.dart';

extension _ApplicationsListStateSnack on _ApplicationsListState {
  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _approve(StaffApplication a) async {
    final done = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ApproveApplicationDialog(
        application: a,
        repository: _repository,
      ),
    );
    if (done == true) _snack('${a.name} approved as ${a.position}.');
  }

  Future<void> _reject(StaffApplication a) async {
    final done = await showDialog<bool>(
      context: context,
      builder: (_) => RejectApplicationDialog(
        application: a,
        repository: _repository,
      ),
    );
    if (done == true) _snack('${a.name} was not approved.');
  }

  Widget _tile(StaffApplication a) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(a.name,
              style:
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: 2),
          Text('${a.position}${a.isOther ? ' (typed by applicant)' : ''}'),
          Text('${a.email}  |  ${a.phone}'),
          if (a.description.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(a.description),
          ],
          const SizedBox(height: 6),
          if (!a.verified)
            const Text('Email not confirmed yet.',
                style: TextStyle(color: Colors.orange)),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  onPressed: a.verified ? () => _approve(a) : null,
                  child: const Text('Approve'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red,
                    side: const BorderSide(color: Colors.red),
                  ),
                  onPressed: () => _reject(a),
                  child: const Text('Reject'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
