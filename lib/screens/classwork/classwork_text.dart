/// "Passed 80% · Failed 20%", or null when there is nothing to show.
String? performanceText(Object? performance) => performance is Map
    ? 'Passed ${performance['passed']}% · Failed ${performance['failed']}%'
    : null;
