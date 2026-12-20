part of 'timetable_viewer_screen.dart';

class _TimetableViewerScreenState extends State<TimetableViewerScreen> {
  final _repository = TimetableRepository();
  late Future<Timetable?> _future;

  @override
  void initState() {
    super.initState();
    _future = _repository.get(widget.timetableId);
  }

  void _reload() {
    setState(() => _future = _repository.get(widget.timetableId));
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Timetable?>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return Scaffold(
            appBar: AppBar(title: const Text('Timetable')),
            body: const AppLoadingIndicator(),
          );
        }
        if (snapshot.hasError) {
          // A draft read by someone who may not see it also lands here.
          return Scaffold(
            appBar: AppBar(title: const Text('Timetable')),
            body: AppErrorDisplay(
              failure: const UnknownFailure(
                'This timetable is not available. It may not be published yet.',
              ),
              onRetry: _reload,
            ),
          );
        }
        final timetable = snapshot.data;
        if (timetable == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Timetable')),
            body: AppErrorDisplay(
              failure: const UnknownFailure('This timetable no longer exists.'),
              onRetry: _reload,
            ),
          );
        }
        return _Loaded(timetable: timetable);
      },
    );
  }
}
