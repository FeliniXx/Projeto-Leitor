/// Recorded origin page before an explicit navigation jump (TOC, Curator, search).
class NavigationJumpEntry {
  const NavigationJumpEntry({
    required this.pageNumber,
    required this.source,
    required this.timestamp,
  });

  final int pageNumber;
  final String source;
  final DateTime timestamp;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is NavigationJumpEntry &&
        other.pageNumber == pageNumber &&
        other.source == source;
  }

  @override
  int get hashCode => Object.hash(pageNumber, source);
}

/// Bounded LIFO stack tracking reader origin pages when jumping via TOC,
/// Curator answers, or bookmarks so a single tap returns the user cleanly.
class NavigationJumpHistory {
  NavigationJumpHistory({this.maxDepth = 30});

  final int maxDepth;
  final List<NavigationJumpEntry> _stack = [];

  bool get canGoBack => _stack.isNotEmpty;
  int get length => _stack.length;
  NavigationJumpEntry? get peek => _stack.isEmpty ? null : _stack.last;

  void recordJump({
    required int fromPage,
    required int toPage,
    required String source,
    DateTime? timestamp,
  }) {
    if (fromPage < 1 || toPage < 1 || fromPage == toPage) return;
    if (_stack.isNotEmpty && _stack.last.pageNumber == fromPage) {
      return;
    }
    _stack.add(
      NavigationJumpEntry(
        pageNumber: fromPage,
        source: source,
        timestamp: timestamp ?? DateTime.now(),
      ),
    );
    if (_stack.length > maxDepth) {
      _stack.removeAt(0);
    }
  }

  NavigationJumpEntry? popBack() {
    if (_stack.isEmpty) return null;
    return _stack.removeLast();
  }

  void clear() => _stack.clear();
}
