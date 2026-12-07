import '../../../core/database/daos/books_dao.dart';

/// Stable provider family key isolating an open reader pane's state & S Pen
/// controller per `(paneId, bookId)`.
class ReaderPaneKey {
  const ReaderPaneKey({
    required this.paneId,
    required this.bookId,
    this.initialPage = 1,
    this.initialTotalPages = 1,
    this.initialTtsLanguage,
    this.initialTtsPage,
    this.initialTtsSegmentIndex,
  });

  final String paneId;
  final String bookId;
  final int initialPage;
  final int initialTotalPages;
  final String? initialTtsLanguage;
  final int? initialTtsPage;
  final int? initialTtsSegmentIndex;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ReaderPaneKey &&
        other.paneId == paneId &&
        other.bookId == bookId;
  }

  @override
  int get hashCode => Object.hash(paneId, bookId);
}

/// Active multi-document split-screen reading layout state for tablets & iPadOS.
class SplitReaderSessionState {
  const SplitReaderSessionState({
    required this.primaryBook,
    this.secondaryBook,
    this.splitRatio = 0.5,
    this.activePaneId = 'primary',
  });

  final BookWithProgress primaryBook;
  final BookWithProgress? secondaryBook;
  final double splitRatio;
  final String activePaneId;

  bool get isSplitActive => secondaryBook != null;

  Set<String> get openBookIds => {
        primaryBook.book.id,
        if (secondaryBook != null) secondaryBook!.book.id,
      };

  SplitReaderSessionState copyWith({
    BookWithProgress? primaryBook,
    BookWithProgress? secondaryBook,
    bool clearSecondaryBook = false,
    double? splitRatio,
    String? activePaneId,
  }) {
    return SplitReaderSessionState(
      primaryBook: primaryBook ?? this.primaryBook,
      secondaryBook:
          clearSecondaryBook ? null : (secondaryBook ?? this.secondaryBook),
      splitRatio: (splitRatio ?? this.splitRatio).clamp(0.25, 0.75),
      activePaneId: activePaneId ?? this.activePaneId,
    );
  }
}
