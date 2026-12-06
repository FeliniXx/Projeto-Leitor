import 'dart:convert';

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
    required this.addedAt,
    required this.updatedAt,
    this.deletedAt,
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
  final int addedAt;
  final int updatedAt;
  final int? deletedAt;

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
        'added_at': addedAt,
        'updated_at': updatedAt,
        'deleted_at': deletedAt,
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
        addedAt: (j['added_at'] as num).toInt(),
        updatedAt: (j['updated_at'] as num).toInt(),
        deletedAt: (j['deleted_at'] as num?)?.toInt(),
      );
}

class SyncProgressDto {
  const SyncProgressDto({
    required this.bookId,
    required this.currentPage,
    required this.furthestPage,
    required this.totalReadingSeconds,
    required this.lastReadAt,
    required this.updatedAt,
  });

  final String bookId;
  final int currentPage;
  final int furthestPage;
  final int totalReadingSeconds;
  final int lastReadAt;
  final int updatedAt;

  Map<String, dynamic> toJson() => {
        'book_id': bookId,
        'current_page': currentPage,
        'furthest_page': furthestPage,
        'total_reading_seconds': totalReadingSeconds,
        'last_read_at': lastReadAt,
        'updated_at': updatedAt,
      };

  factory SyncProgressDto.fromJson(Map<String, dynamic> j) => SyncProgressDto(
        bookId: j['book_id'] as String,
        currentPage: (j['current_page'] as num).toInt(),
        furthestPage: (j['furthest_page'] as num).toInt(),
        totalReadingSeconds: (j['total_reading_seconds'] as num).toInt(),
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

/// Compact incremental delta bundle stored in the cloud app folder as `.sync.json`.
class SyncDeltaBundle {
  const SyncDeltaBundle({
    required this.deviceId,
    required this.createdAtMs,
    this.books = const [],
    this.progresses = const [],
    this.annotations = const [],
    this.stickyNotes = const [],
  });

  final String deviceId;
  final int createdAtMs;
  final List<SyncBookDto> books;
  final List<SyncProgressDto> progresses;
  final List<SyncAnnotationDto> annotations;
  final List<SyncStickyNoteDto> stickyNotes;

  bool get isEmpty =>
      books.isEmpty &&
      progresses.isEmpty &&
      annotations.isEmpty &&
      stickyNotes.isEmpty;

  String toJsonString() => jsonEncode({
        'v': 1,
        'device_id': deviceId,
        'created_at': createdAtMs,
        'books': books.map((b) => b.toJson()).toList(),
        'progresses': progresses.map((p) => p.toJson()).toList(),
        'annotations': annotations.map((a) => a.toJson()).toList(),
        'sticky_notes': stickyNotes.map((n) => n.toJson()).toList(),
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
  });

  final int booksMerged;
  final int progressesMerged;
  final int annotationsMerged;
  final int stickyNotesMerged;

  int get totalMerged =>
      booksMerged + progressesMerged + annotationsMerged + stickyNotesMerged;
}
