import 'package:drift/drift.dart';

/// Reading status persisted on each book and reflected on the virtual shelf.
enum ReadingStatus {
  unread('unread'),
  inProgress('in_progress'),
  completed('completed');

  const ReadingStatus(this.storageValue);
  final String storageValue;

  static ReadingStatus fromStorage(String value) {
    return ReadingStatus.values.firstWhere(
      (status) => status.storageValue == value,
      orElse: () => ReadingStatus.unread,
    );
  }
}

/// Indexing lifecycle for local extraction and cloud AI enrichment.
enum IndexingStatus {
  pending('pending'),
  localDone('local_done'),
  aiDone('ai_done'),
  needsOcr('needs_ocr'),
  error('error');

  const IndexingStatus(this.storageValue);
  final String storageValue;

  static IndexingStatus fromStorage(String value) {
    return IndexingStatus.values.firstWhere(
      (status) => status.storageValue == value,
      orElse: () => IndexingStatus.pending,
    );
  }
}

/// Annotation geometry type captured by the hybrid S Pen engine.
enum AnnotationKind {
  magneticHighlight('magnetic_highlight'),
  freehandInk('freehand_ink');

  const AnnotationKind(this.storageValue);
  final String storageValue;
}

@DataClassName('Book')
class Books extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  TextColumn get author => text().nullable()();
  TextColumn get fileHash => text()();
  TextColumn get localPdfPath => text().nullable()();
  TextColumn get coverImagePath => text().nullable()();
  TextColumn get spineColorHex => text()();
  IntColumn get pageCount => integer().withDefault(const Constant(0))();
  TextColumn get readingStatus =>
      text().withDefault(const Constant('unread'))();
  TextColumn get aiSummary => text().nullable()();
  TextColumn get indexingStatus =>
      text().withDefault(const Constant('pending'))();
  TextColumn get cloudProvider => text().nullable()();
  TextColumn get cloudFileId => text().nullable()();
  TextColumn get seriesName => text().nullable()();
  IntColumn get seriesIndex => integer().nullable()();
  BoolColumn get isFavorite => boolean().withDefault(const Constant(false))();
  BoolColumn get isToRead => boolean().withDefault(const Constant(false))();
  TextColumn get preferredTtsLanguage => text().nullable()();
  BoolColumn get isDownloaded => boolean().withDefault(const Constant(true))();
  IntColumn get addedAt => integer()();
  IntColumn get updatedAt => integer()();
  IntColumn get deletedAt => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('Shelf')
class Shelves extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  BoolColumn get isAiGenerated =>
      boolean().withDefault(const Constant(true))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('BookShelf')
class BookShelves extends Table {
  TextColumn get bookId =>
      text().references(Books, #id, onDelete: KeyAction.cascade)();
  TextColumn get shelfId =>
      text().references(Shelves, #id, onDelete: KeyAction.cascade)();
  RealColumn get confidence => real().withDefault(const Constant(1.0))();

  @override
  Set<Column<Object>> get primaryKey => {bookId, shelfId};
}

@DataClassName('ReadingProgress')
class ReadingProgresses extends Table {
  TextColumn get bookId =>
      text().references(Books, #id, onDelete: KeyAction.cascade)();
  IntColumn get currentPage => integer().withDefault(const Constant(1))();
  IntColumn get furthestPage => integer().withDefault(const Constant(1))();
  RealColumn get zoomScale => real().withDefault(const Constant(1.0))();
  RealColumn get viewportOffsetX =>
      real().withDefault(const Constant(0.0))();
  RealColumn get viewportOffsetY =>
      real().withDefault(const Constant(0.0))();
  IntColumn get totalReadingSeconds =>
      integer().withDefault(const Constant(0))();
  IntColumn get lastTtsPage => integer().nullable()();
  IntColumn get lastTtsSegmentIndex => integer().nullable()();
  IntColumn get lastReadAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {bookId};
}

@DataClassName('Annotation')
class Annotations extends Table {
  TextColumn get id => text()();
  TextColumn get bookId =>
      text().references(Books, #id, onDelete: KeyAction.cascade)();
  IntColumn get pageNumber => integer()();
  TextColumn get kind => text()();
  TextColumn get colorHex => text()();
  RealColumn get strokeWidth => real()();
  RealColumn get opacity => real().withDefault(const Constant(1.0))();
  TextColumn get geometryJson => text()();
  RealColumn get boundsMinX => real()();
  RealColumn get boundsMinY => real()();
  RealColumn get boundsMaxX => real()();
  RealColumn get boundsMaxY => real()();
  TextColumn get extractedText => text().nullable()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();
  IntColumn get deletedAt => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('StickyNote')
class StickyNotes extends Table {
  TextColumn get id => text()();
  TextColumn get bookId =>
      text().references(Books, #id, onDelete: KeyAction.cascade)();
  IntColumn get pageNumber => integer()();
  TextColumn get anchorAnnotationId => text()
      .nullable()
      .references(Annotations, #id, onDelete: KeyAction.setNull)();
  RealColumn get relX => real()();
  RealColumn get relY => real()();
  TextColumn get colorHex => text()();
  TextColumn get content => text()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();
  IntColumn get deletedAt => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('DocumentChunk')
class DocumentChunks extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get bookId =>
      text().references(Books, #id, onDelete: KeyAction.cascade)();
  IntColumn get pageNumber => integer()();
  TextColumn get chapterTitle => text().nullable()();
  IntColumn get chunkIndex => integer()();
  TextColumn get content => text()();
  BlobColumn get embeddingBlob => blob().nullable()();
  TextColumn get embeddingModel => text().nullable()();
  IntColumn get createdAt => integer()();
}

@DataClassName('BookTag')
class BookTags extends Table {
  TextColumn get bookId =>
      text().references(Books, #id, onDelete: KeyAction.cascade)();
  TextColumn get tag => text()();
  TextColumn get source => text()();

  @override
  Set<Column<Object>> get primaryKey => {bookId, tag};
}

@DataClassName('TtsAudioCache')
class TtsAudioCaches extends Table {
  TextColumn get cacheKey => text()();
  TextColumn get bookId =>
      text().references(Books, #id, onDelete: KeyAction.cascade)();
  IntColumn get pageNumber => integer()();
  TextColumn get voiceProfileId => text()();
  TextColumn get localAudioPath => text()();
  IntColumn get durationMs => integer()();
  IntColumn get lastAccessedAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {cacheKey};
}

@DataClassName('CuratorProfile')
class CuratorProfiles extends Table {
  TextColumn get id => text().withDefault(const Constant('default'))();
  TextColumn get name => text().withDefault(const Constant('Curador'))();
  TextColumn get avatarConfigJson => text()();
  TextColumn get voiceTone =>
      text().withDefault(const Constant('friendly'))();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('FocusSession')
class FocusSessions extends Table {
  TextColumn get id => text()();
  TextColumn get bookId => text()
      .nullable()
      .references(Books, #id, onDelete: KeyAction.setNull)();
  IntColumn get plannedMinutes => integer()();
  IntColumn get completedSeconds => integer()();
  IntColumn get startedAt => integer()();
  IntColumn get endedAt => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('SyncQueueEntry')
class SyncQueueEntries extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get entityType => text()();
  TextColumn get entityId => text()();
  TextColumn get operation => text()();
  TextColumn get payloadJson => text()();
  IntColumn get retryCount => integer().withDefault(const Constant(0))();
  TextColumn get lastError => text().nullable()();
  IntColumn get createdAt => integer()();
}

/// Named page bookmarks per book with soft delete for multi-device sync.
@DataClassName('Bookmark')
class Bookmarks extends Table {
  TextColumn get id => text()();
  TextColumn get bookId =>
      text().references(Books, #id, onDelete: KeyAction.cascade)();
  IntColumn get pageNumber => integer()();
  TextColumn get label => text()();
  TextColumn get note => text().nullable()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();
  IntColumn get deletedAt => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}
