import 'dart:convert';

/// Shelf exchanged across devices so names and user-made shelves follow books.
class SyncShelfDto {
  const SyncShelfDto({
    required this.id,
    required this.name,
    required this.isAiGenerated,
    required this.sortOrder,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final bool isAiGenerated;
  final int sortOrder;
  final int updatedAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'is_ai_generated': isAiGenerated,
        'sort_order': sortOrder,
        'updated_at': updatedAt,
      };

  factory SyncShelfDto.fromJson(Map<String, dynamic> j) => SyncShelfDto(
        id: j['id'] as String,
        name: j['name'] as String,
        isAiGenerated: (j['is_ai_generated'] as bool?) ?? true,
        sortOrder: (j['sort_order'] as num?)?.toInt() ?? 0,
        updatedAt: (j['updated_at'] as num).toInt(),
      );
}

/// One shelf a book sits on, with the confidence that ranks its shelves.
class SyncShelfLinkDto {
  const SyncShelfLinkDto({required this.shelfId, required this.confidence});

  final String shelfId;
  final double confidence;

  Map<String, dynamic> toJson() => {
        'shelf_id': shelfId,
        'confidence': confidence,
      };

  factory SyncShelfLinkDto.fromJson(Map<String, dynamic> j) =>
      SyncShelfLinkDto(
        shelfId: j['shelf_id'] as String,
        confidence: (j['confidence'] as num).toDouble(),
      );
}

/// Serializable book metadata record exchanged across devices in delta bundles.
class SyncBookDto {
  const SyncBookDto({
    required this.id,
    required this.title,
    this.author,
    required this.fileHash,
    required this.spineColorHex,
    required this.pageCount,
    required this.readingStatus,
    this.aiSummary,
    this.cloudProvider,
    this.cloudFileId,
    this.seriesName,
    this.seriesIndex,
    this.isFavorite = false,
    this.isToRead = false,
    this.preferredTtsLanguage,
    required this.addedAt,
    required this.updatedAt,
    this.deletedAt,
    this.shelves,
  });

  final String id;
  final String title;
  final String? author;
  final String fileHash;
  final String spineColorHex;
  final int pageCount;
  final String readingStatus;
  final String? aiSummary;
  final String? cloudProvider;
  final String? cloudFileId;
  final String? seriesName;
  final int? seriesIndex;
  final bool isFavorite;
  final bool isToRead;
  final String? preferredTtsLanguage;
  final int addedAt;
  final int updatedAt;
  final int? deletedAt;

  /// The book's shelves; `null` in bundles from versions without shelf sync.
  final List<SyncShelfLinkDto>? shelves;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'author': author,
        'file_hash': fileHash,
        'spine_color_hex': spineColorHex,
        'page_count': pageCount,
        'reading_status': readingStatus,
        'ai_summary': aiSummary,
        'cloud_provider': cloudProvider,
        'cloud_file_id': cloudFileId,
        'series_name': seriesName,
        'series_index': seriesIndex,
        'is_favorite': isFavorite,
        'is_to_read': isToRead,
        'preferred_tts_language': preferredTtsLanguage,
        'added_at': addedAt,
        'updated_at': updatedAt,
        'deleted_at': deletedAt,
        if (shelves != null)
          'shelves': [for (final link in shelves!) link.toJson()],
      };

  factory SyncBookDto.fromJson(Map<String, dynamic> j) => SyncBookDto(
        id: j['id'] as String,
        title: j['title'] as String,
        author: j['author'] as String?,
        fileHash: j['file_hash'] as String,
        spineColorHex: j['spine_color_hex'] as String,
        pageCount: (j['page_count'] as num).toInt(),
        readingStatus: j['reading_status'] as String,
        aiSummary: j['ai_summary'] as String?,
        cloudProvider: j['cloud_provider'] as String?,
        cloudFileId: j['cloud_file_id'] as String?,
        seriesName: j['series_name'] as String?,
        seriesIndex: (j['series_index'] as num?)?.toInt(),
        isFavorite: (j['is_favorite'] as bool?) ?? false,
        isToRead: (j['is_to_read'] as bool?) ?? false,
        preferredTtsLanguage: j['preferred_tts_language'] as String?,
        addedAt: (j['added_at'] as num).toInt(),
        updatedAt: (j['updated_at'] as num).toInt(),
        deletedAt: (j['deleted_at'] as num?)?.toInt(),
        shelves: (j['shelves'] as List?)
            ?.map((e) => SyncShelfLinkDto.fromJson(e as Map<String, dynamic>))
            .toList(growable: false),
      );
}

class SyncProgressDto {
  const SyncProgressDto({
    required this.bookId,
    required this.currentPage,
    required this.furthestPage,
    required this.totalReadingSeconds,
    this.lastTtsPage,
    this.lastTtsSegmentIndex,
    required this.lastReadAt,
    required this.updatedAt,
  });

  final String bookId;
  final int currentPage;
  final int furthestPage;
  final int totalReadingSeconds;
  final int? lastTtsPage;
  final int? lastTtsSegmentIndex;
  final int lastReadAt;
  final int updatedAt;

  Map<String, dynamic> toJson() => {
        'book_id': bookId,
        'current_page': currentPage,
        'furthest_page': furthestPage,
        'total_reading_seconds': totalReadingSeconds,
        'last_tts_page': lastTtsPage,
        'last_tts_segment_index': lastTtsSegmentIndex,
        'last_read_at': lastReadAt,
        'updated_at': updatedAt,
      };

  factory SyncProgressDto.fromJson(Map<String, dynamic> j) => SyncProgressDto(
        bookId: j['book_id'] as String,
        currentPage: (j['current_page'] as num).toInt(),
        furthestPage: (j['furthest_page'] as num).toInt(),
        totalReadingSeconds: (j['total_reading_seconds'] as num).toInt(),
        lastTtsPage: (j['last_tts_page'] as num?)?.toInt(),
        lastTtsSegmentIndex: (j['last_tts_segment_index'] as num?)?.toInt(),
        lastReadAt: (j['last_read_at'] as num).toInt(),
        updatedAt: (j['updated_at'] as num).toInt(),
      );
}

class SyncAnnotationDto {
  const SyncAnnotationDto({
    required this.id,
    required this.bookId,
    required this.pageNumber,
    required this.kind,
    required this.colorHex,
    required this.strokeWidth,
    required this.opacity,
    required this.geometryJson,
    required this.boundsMinX,
    required this.boundsMinY,
    required this.boundsMaxX,
    required this.boundsMaxY,
    this.extractedText,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  });

  final String id;
  final String bookId;
  final int pageNumber;
  final String kind;
  final String colorHex;
  final double strokeWidth;
  final double opacity;
  final String geometryJson;
  final double boundsMinX;
  final double boundsMinY;
  final double boundsMaxX;
  final double boundsMaxY;
  final String? extractedText;
  final int createdAt;
  final int updatedAt;
  final int? deletedAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'book_id': bookId,
        'page_number': pageNumber,
        'kind': kind,
        'color_hex': colorHex,
        'stroke_width': strokeWidth,
        'opacity': opacity,
        'geometry_json': geometryJson,
        'bounds_min_x': boundsMinX,
        'bounds_min_y': boundsMinY,
        'bounds_max_x': boundsMaxX,
        'bounds_max_y': boundsMaxY,
        'extracted_text': extractedText,
        'created_at': createdAt,
        'updated_at': updatedAt,
        'deleted_at': deletedAt,
      };

  factory SyncAnnotationDto.fromJson(Map<String, dynamic> j) =>
      SyncAnnotationDto(
        id: j['id'] as String,
        bookId: j['book_id'] as String,
        pageNumber: (j['page_number'] as num).toInt(),
        kind: j['kind'] as String,
        colorHex: j['color_hex'] as String,
        strokeWidth: (j['stroke_width'] as num).toDouble(),
        opacity: (j['opacity'] as num).toDouble(),
        geometryJson: j['geometry_json'] as String,
        boundsMinX: (j['bounds_min_x'] as num).toDouble(),
        boundsMinY: (j['bounds_min_y'] as num).toDouble(),
        boundsMaxX: (j['bounds_max_x'] as num).toDouble(),
        boundsMaxY: (j['bounds_max_y'] as num).toDouble(),
        extractedText: j['extracted_text'] as String?,
        createdAt: (j['created_at'] as num).toInt(),
        updatedAt: (j['updated_at'] as num).toInt(),
        deletedAt: (j['deleted_at'] as num?)?.toInt(),
      );
}

class SyncStickyNoteDto {
  const SyncStickyNoteDto({
    required this.id,
    required this.bookId,
    required this.pageNumber,
    this.anchorAnnotationId,
    required this.relX,
    required this.relY,
    required this.colorHex,
    required this.content,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  });

  final String id;
  final String bookId;
  final int pageNumber;
  final String? anchorAnnotationId;
  final double relX;
  final double relY;
  final String colorHex;
  final String content;
  final int createdAt;
  final int updatedAt;
  final int? deletedAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'book_id': bookId,
        'page_number': pageNumber,
        'anchor_annotation_id': anchorAnnotationId,
        'rel_x': relX,
        'rel_y': relY,
        'color_hex': colorHex,
        'content': content,
        'created_at': createdAt,
        'updated_at': updatedAt,
        'deleted_at': deletedAt,
      };

  factory SyncStickyNoteDto.fromJson(Map<String, dynamic> j) =>
      SyncStickyNoteDto(
        id: j['id'] as String,
        bookId: j['book_id'] as String,
        pageNumber: (j['page_number'] as num).toInt(),
        anchorAnnotationId: j['anchor_annotation_id'] as String?,
        relX: (j['rel_x'] as num).toDouble(),
        relY: (j['rel_y'] as num).toDouble(),
        colorHex: j['color_hex'] as String,
        content: j['content'] as String,
        createdAt: (j['created_at'] as num).toInt(),
        updatedAt: (j['updated_at'] as num).toInt(),
        deletedAt: (j['deleted_at'] as num?)?.toInt(),
      );
}

/// Serializable named bookmark record exchanged in delta bundles.
class SyncBookmarkDto {
  const SyncBookmarkDto({
    required this.id,
    required this.bookId,
    required this.pageNumber,
    required this.label,
    this.note,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  });

  final String id;
  final String bookId;
  final int pageNumber;
  final String label;
  final String? note;
  final int createdAt;
  final int updatedAt;
  final int? deletedAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'book_id': bookId,
        'page_number': pageNumber,
        'label': label,
        'note': note,
        'created_at': createdAt,
        'updated_at': updatedAt,
        'deleted_at': deletedAt,
      };

  factory SyncBookmarkDto.fromJson(Map<String, dynamic> j) => SyncBookmarkDto(
        id: j['id'] as String,
        bookId: j['book_id'] as String,
        pageNumber: (j['page_number'] as num).toInt(),
        label: j['label'] as String,
        note: j['note'] as String?,
        createdAt: (j['created_at'] as num).toInt(),
        updatedAt: (j['updated_at'] as num).toInt(),
        deletedAt: (j['deleted_at'] as num?)?.toInt(),
      );
}

/// Compact incremental delta bundle stored in the cloud app folder as `.sync.json`.
class SyncDeltaBundle {
  const SyncDeltaBundle({
    required this.deviceId,
    required this.createdAtMs,
    this.books = const [],
    this.progresses = const [],
    this.annotations = const [],
    this.stickyNotes = const [],
    this.bookmarks = const [],
    this.shelves = const [],
  });

  final String deviceId;
  final int createdAtMs;
  final List<SyncBookDto> books;
  final List<SyncProgressDto> progresses;
  final List<SyncAnnotationDto> annotations;
  final List<SyncStickyNoteDto> stickyNotes;
  final List<SyncBookmarkDto> bookmarks;
  final List<SyncShelfDto> shelves;

  bool get isEmpty =>
      books.isEmpty &&
      progresses.isEmpty &&
      annotations.isEmpty &&
      stickyNotes.isEmpty &&
      bookmarks.isEmpty &&
      shelves.isEmpty;

  String toJsonString() => jsonEncode({
        'v': 2,
        'device_id': deviceId,
        'created_at': createdAtMs,
        'books': books.map((b) => b.toJson()).toList(),
        'progresses': progresses.map((p) => p.toJson()).toList(),
        'annotations': annotations.map((a) => a.toJson()).toList(),
        'sticky_notes': stickyNotes.map((n) => n.toJson()).toList(),
        'bookmarks': bookmarks.map((b) => b.toJson()).toList(),
        'shelves': shelves.map((s) => s.toJson()).toList(),
      });

  static SyncDeltaBundle fromJsonString(String raw) {
    final m = jsonDecode(raw) as Map<String, dynamic>;
    return SyncDeltaBundle(
      deviceId: m['device_id'] as String,
      createdAtMs: (m['created_at'] as num).toInt(),
      books: ((m['books'] as List?) ?? const [])
          .map((e) => SyncBookDto.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
      progresses: ((m['progresses'] as List?) ?? const [])
          .map((e) => SyncProgressDto.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
      annotations: ((m['annotations'] as List?) ?? const [])
          .map((e) => SyncAnnotationDto.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
      stickyNotes: ((m['sticky_notes'] as List?) ?? const [])
          .map((e) => SyncStickyNoteDto.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
      bookmarks: ((m['bookmarks'] as List?) ?? const [])
          .map((e) => SyncBookmarkDto.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
      shelves: ((m['shelves'] as List?) ?? const [])
          .map((e) => SyncShelfDto.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
    );
  }
}

/// Summary returned after merging a remote [SyncDeltaBundle] into SQLite.
class SyncMergeReport {
  const SyncMergeReport({
    this.booksMerged = 0,
    this.progressesMerged = 0,
    this.annotationsMerged = 0,
    this.stickyNotesMerged = 0,
    this.bookmarksMerged = 0,
    this.shelvesMerged = 0,
  });

  final int booksMerged;
  final int progressesMerged;
  final int annotationsMerged;
  final int stickyNotesMerged;
  final int bookmarksMerged;
  final int shelvesMerged;

  int get totalMerged =>
      booksMerged +
      progressesMerged +
      annotationsMerged +
      stickyNotesMerged +
      bookmarksMerged +
      shelvesMerged;
}
