// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $BooksTable extends Books with TableInfo<$BooksTable, Book> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BooksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
      'title', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _authorMeta = const VerificationMeta('author');
  @override
  late final GeneratedColumn<String> author = GeneratedColumn<String>(
      'author', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _fileHashMeta =
      const VerificationMeta('fileHash');
  @override
  late final GeneratedColumn<String> fileHash = GeneratedColumn<String>(
      'file_hash', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _localPdfPathMeta =
      const VerificationMeta('localPdfPath');
  @override
  late final GeneratedColumn<String> localPdfPath = GeneratedColumn<String>(
      'local_pdf_path', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _coverImagePathMeta =
      const VerificationMeta('coverImagePath');
  @override
  late final GeneratedColumn<String> coverImagePath = GeneratedColumn<String>(
      'cover_image_path', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _spineColorHexMeta =
      const VerificationMeta('spineColorHex');
  @override
  late final GeneratedColumn<String> spineColorHex = GeneratedColumn<String>(
      'spine_color_hex', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _pageCountMeta =
      const VerificationMeta('pageCount');
  @override
  late final GeneratedColumn<int> pageCount = GeneratedColumn<int>(
      'page_count', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _readingStatusMeta =
      const VerificationMeta('readingStatus');
  @override
  late final GeneratedColumn<String> readingStatus = GeneratedColumn<String>(
      'reading_status', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('unread'));
  static const VerificationMeta _aiSummaryMeta =
      const VerificationMeta('aiSummary');
  @override
  late final GeneratedColumn<String> aiSummary = GeneratedColumn<String>(
      'ai_summary', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _indexingStatusMeta =
      const VerificationMeta('indexingStatus');
  @override
  late final GeneratedColumn<String> indexingStatus = GeneratedColumn<String>(
      'indexing_status', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('pending'));
  static const VerificationMeta _cloudProviderMeta =
      const VerificationMeta('cloudProvider');
  @override
  late final GeneratedColumn<String> cloudProvider = GeneratedColumn<String>(
      'cloud_provider', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _cloudFileIdMeta =
      const VerificationMeta('cloudFileId');
  @override
  late final GeneratedColumn<String> cloudFileId = GeneratedColumn<String>(
      'cloud_file_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _seriesNameMeta =
      const VerificationMeta('seriesName');
  @override
  late final GeneratedColumn<String> seriesName = GeneratedColumn<String>(
      'series_name', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _seriesIndexMeta =
      const VerificationMeta('seriesIndex');
  @override
  late final GeneratedColumn<int> seriesIndex = GeneratedColumn<int>(
      'series_index', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _isFavoriteMeta =
      const VerificationMeta('isFavorite');
  @override
  late final GeneratedColumn<bool> isFavorite = GeneratedColumn<bool>(
      'is_favorite', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_favorite" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _isToReadMeta =
      const VerificationMeta('isToRead');
  @override
  late final GeneratedColumn<bool> isToRead = GeneratedColumn<bool>(
      'is_to_read', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_to_read" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _preferredTtsLanguageMeta =
      const VerificationMeta('preferredTtsLanguage');
  @override
  late final GeneratedColumn<String> preferredTtsLanguage =
      GeneratedColumn<String>('preferred_tts_language', aliasedName, true,
          type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _isDownloadedMeta =
      const VerificationMeta('isDownloaded');
  @override
  late final GeneratedColumn<bool> isDownloaded = GeneratedColumn<bool>(
      'is_downloaded', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("is_downloaded" IN (0, 1))'),
      defaultValue: const Constant(true));
  static const VerificationMeta _addedAtMeta =
      const VerificationMeta('addedAt');
  @override
  late final GeneratedColumn<int> addedAt = GeneratedColumn<int>(
      'added_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _deletedAtMeta =
      const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
      'deleted_at', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        title,
        author,
        fileHash,
        localPdfPath,
        coverImagePath,
        spineColorHex,
        pageCount,
        readingStatus,
        aiSummary,
        indexingStatus,
        cloudProvider,
        cloudFileId,
        seriesName,
        seriesIndex,
        isFavorite,
        isToRead,
        preferredTtsLanguage,
        isDownloaded,
        addedAt,
        updatedAt,
        deletedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'books';
  @override
  VerificationContext validateIntegrity(Insertable<Book> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
          _titleMeta, title.isAcceptableOrUnknown(data['title']!, _titleMeta));
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('author')) {
      context.handle(_authorMeta,
          author.isAcceptableOrUnknown(data['author']!, _authorMeta));
    }
    if (data.containsKey('file_hash')) {
      context.handle(_fileHashMeta,
          fileHash.isAcceptableOrUnknown(data['file_hash']!, _fileHashMeta));
    } else if (isInserting) {
      context.missing(_fileHashMeta);
    }
    if (data.containsKey('local_pdf_path')) {
      context.handle(
          _localPdfPathMeta,
          localPdfPath.isAcceptableOrUnknown(
              data['local_pdf_path']!, _localPdfPathMeta));
    }
    if (data.containsKey('cover_image_path')) {
      context.handle(
          _coverImagePathMeta,
          coverImagePath.isAcceptableOrUnknown(
              data['cover_image_path']!, _coverImagePathMeta));
    }
    if (data.containsKey('spine_color_hex')) {
      context.handle(
          _spineColorHexMeta,
          spineColorHex.isAcceptableOrUnknown(
              data['spine_color_hex']!, _spineColorHexMeta));
    } else if (isInserting) {
      context.missing(_spineColorHexMeta);
    }
    if (data.containsKey('page_count')) {
      context.handle(_pageCountMeta,
          pageCount.isAcceptableOrUnknown(data['page_count']!, _pageCountMeta));
    }
    if (data.containsKey('reading_status')) {
      context.handle(
          _readingStatusMeta,
          readingStatus.isAcceptableOrUnknown(
              data['reading_status']!, _readingStatusMeta));
    }
    if (data.containsKey('ai_summary')) {
      context.handle(_aiSummaryMeta,
          aiSummary.isAcceptableOrUnknown(data['ai_summary']!, _aiSummaryMeta));
    }
    if (data.containsKey('indexing_status')) {
      context.handle(
          _indexingStatusMeta,
          indexingStatus.isAcceptableOrUnknown(
              data['indexing_status']!, _indexingStatusMeta));
    }
    if (data.containsKey('cloud_provider')) {
      context.handle(
          _cloudProviderMeta,
          cloudProvider.isAcceptableOrUnknown(
              data['cloud_provider']!, _cloudProviderMeta));
    }
    if (data.containsKey('cloud_file_id')) {
      context.handle(
          _cloudFileIdMeta,
          cloudFileId.isAcceptableOrUnknown(
              data['cloud_file_id']!, _cloudFileIdMeta));
    }
    if (data.containsKey('series_name')) {
      context.handle(
          _seriesNameMeta,
          seriesName.isAcceptableOrUnknown(
              data['series_name']!, _seriesNameMeta));
    }
    if (data.containsKey('series_index')) {
      context.handle(
          _seriesIndexMeta,
          seriesIndex.isAcceptableOrUnknown(
              data['series_index']!, _seriesIndexMeta));
    }
    if (data.containsKey('is_favorite')) {
      context.handle(
          _isFavoriteMeta,
          isFavorite.isAcceptableOrUnknown(
              data['is_favorite']!, _isFavoriteMeta));
    }
    if (data.containsKey('is_to_read')) {
      context.handle(_isToReadMeta,
          isToRead.isAcceptableOrUnknown(data['is_to_read']!, _isToReadMeta));
    }
    if (data.containsKey('preferred_tts_language')) {
      context.handle(
          _preferredTtsLanguageMeta,
          preferredTtsLanguage.isAcceptableOrUnknown(
              data['preferred_tts_language']!, _preferredTtsLanguageMeta));
    }
    if (data.containsKey('is_downloaded')) {
      context.handle(
          _isDownloadedMeta,
          isDownloaded.isAcceptableOrUnknown(
              data['is_downloaded']!, _isDownloadedMeta));
    }
    if (data.containsKey('added_at')) {
      context.handle(_addedAtMeta,
          addedAt.isAcceptableOrUnknown(data['added_at']!, _addedAtMeta));
    } else if (isInserting) {
      context.missing(_addedAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta,
          deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Book map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Book(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      title: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}title'])!,
      author: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}author']),
      fileHash: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}file_hash'])!,
      localPdfPath: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}local_pdf_path']),
      coverImagePath: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}cover_image_path']),
      spineColorHex: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}spine_color_hex'])!,
      pageCount: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}page_count'])!,
      readingStatus: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}reading_status'])!,
      aiSummary: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}ai_summary']),
      indexingStatus: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}indexing_status'])!,
      cloudProvider: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}cloud_provider']),
      cloudFileId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}cloud_file_id']),
      seriesName: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}series_name']),
      seriesIndex: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}series_index']),
      isFavorite: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_favorite'])!,
      isToRead: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_to_read'])!,
      preferredTtsLanguage: attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}preferred_tts_language']),
      isDownloaded: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_downloaded'])!,
      addedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}added_at'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
      deletedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}deleted_at']),
    );
  }

  @override
  $BooksTable createAlias(String alias) {
    return $BooksTable(attachedDatabase, alias);
  }
}

class Book extends DataClass implements Insertable<Book> {
  final String id;
  final String title;
  final String? author;
  final String fileHash;
  final String? localPdfPath;
  final String? coverImagePath;
  final String spineColorHex;
  final int pageCount;
  final String readingStatus;
  final String? aiSummary;
  final String indexingStatus;
  final String? cloudProvider;
  final String? cloudFileId;
  final String? seriesName;
  final int? seriesIndex;
  final bool isFavorite;
  final bool isToRead;
  final String? preferredTtsLanguage;
  final bool isDownloaded;
  final int addedAt;
  final int updatedAt;
  final int? deletedAt;
  const Book(
      {required this.id,
      required this.title,
      this.author,
      required this.fileHash,
      this.localPdfPath,
      this.coverImagePath,
      required this.spineColorHex,
      required this.pageCount,
      required this.readingStatus,
      this.aiSummary,
      required this.indexingStatus,
      this.cloudProvider,
      this.cloudFileId,
      this.seriesName,
      this.seriesIndex,
      required this.isFavorite,
      required this.isToRead,
      this.preferredTtsLanguage,
      required this.isDownloaded,
      required this.addedAt,
      required this.updatedAt,
      this.deletedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['title'] = Variable<String>(title);
    if (!nullToAbsent || author != null) {
      map['author'] = Variable<String>(author);
    }
    map['file_hash'] = Variable<String>(fileHash);
    if (!nullToAbsent || localPdfPath != null) {
      map['local_pdf_path'] = Variable<String>(localPdfPath);
    }
    if (!nullToAbsent || coverImagePath != null) {
      map['cover_image_path'] = Variable<String>(coverImagePath);
    }
    map['spine_color_hex'] = Variable<String>(spineColorHex);
    map['page_count'] = Variable<int>(pageCount);
    map['reading_status'] = Variable<String>(readingStatus);
    if (!nullToAbsent || aiSummary != null) {
      map['ai_summary'] = Variable<String>(aiSummary);
    }
    map['indexing_status'] = Variable<String>(indexingStatus);
    if (!nullToAbsent || cloudProvider != null) {
      map['cloud_provider'] = Variable<String>(cloudProvider);
    }
    if (!nullToAbsent || cloudFileId != null) {
      map['cloud_file_id'] = Variable<String>(cloudFileId);
    }
    if (!nullToAbsent || seriesName != null) {
      map['series_name'] = Variable<String>(seriesName);
    }
    if (!nullToAbsent || seriesIndex != null) {
      map['series_index'] = Variable<int>(seriesIndex);
    }
    map['is_favorite'] = Variable<bool>(isFavorite);
    map['is_to_read'] = Variable<bool>(isToRead);
    if (!nullToAbsent || preferredTtsLanguage != null) {
      map['preferred_tts_language'] = Variable<String>(preferredTtsLanguage);
    }
    map['is_downloaded'] = Variable<bool>(isDownloaded);
    map['added_at'] = Variable<int>(addedAt);
    map['updated_at'] = Variable<int>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    return map;
  }

  BooksCompanion toCompanion(bool nullToAbsent) {
    return BooksCompanion(
      id: Value(id),
      title: Value(title),
      author:
          author == null && nullToAbsent ? const Value.absent() : Value(author),
      fileHash: Value(fileHash),
      localPdfPath: localPdfPath == null && nullToAbsent
          ? const Value.absent()
          : Value(localPdfPath),
      coverImagePath: coverImagePath == null && nullToAbsent
          ? const Value.absent()
          : Value(coverImagePath),
      spineColorHex: Value(spineColorHex),
      pageCount: Value(pageCount),
      readingStatus: Value(readingStatus),
      aiSummary: aiSummary == null && nullToAbsent
          ? const Value.absent()
          : Value(aiSummary),
      indexingStatus: Value(indexingStatus),
      cloudProvider: cloudProvider == null && nullToAbsent
          ? const Value.absent()
          : Value(cloudProvider),
      cloudFileId: cloudFileId == null && nullToAbsent
          ? const Value.absent()
          : Value(cloudFileId),
      seriesName: seriesName == null && nullToAbsent
          ? const Value.absent()
          : Value(seriesName),
      seriesIndex: seriesIndex == null && nullToAbsent
          ? const Value.absent()
          : Value(seriesIndex),
      isFavorite: Value(isFavorite),
      isToRead: Value(isToRead),
      preferredTtsLanguage: preferredTtsLanguage == null && nullToAbsent
          ? const Value.absent()
          : Value(preferredTtsLanguage),
      isDownloaded: Value(isDownloaded),
      addedAt: Value(addedAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
    );
  }

  factory Book.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Book(
      id: serializer.fromJson<String>(json['id']),
      title: serializer.fromJson<String>(json['title']),
      author: serializer.fromJson<String?>(json['author']),
      fileHash: serializer.fromJson<String>(json['fileHash']),
      localPdfPath: serializer.fromJson<String?>(json['localPdfPath']),
      coverImagePath: serializer.fromJson<String?>(json['coverImagePath']),
      spineColorHex: serializer.fromJson<String>(json['spineColorHex']),
      pageCount: serializer.fromJson<int>(json['pageCount']),
      readingStatus: serializer.fromJson<String>(json['readingStatus']),
      aiSummary: serializer.fromJson<String?>(json['aiSummary']),
      indexingStatus: serializer.fromJson<String>(json['indexingStatus']),
      cloudProvider: serializer.fromJson<String?>(json['cloudProvider']),
      cloudFileId: serializer.fromJson<String?>(json['cloudFileId']),
      seriesName: serializer.fromJson<String?>(json['seriesName']),
      seriesIndex: serializer.fromJson<int?>(json['seriesIndex']),
      isFavorite: serializer.fromJson<bool>(json['isFavorite']),
      isToRead: serializer.fromJson<bool>(json['isToRead']),
      preferredTtsLanguage:
          serializer.fromJson<String?>(json['preferredTtsLanguage']),
      isDownloaded: serializer.fromJson<bool>(json['isDownloaded']),
      addedAt: serializer.fromJson<int>(json['addedAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'title': serializer.toJson<String>(title),
      'author': serializer.toJson<String?>(author),
      'fileHash': serializer.toJson<String>(fileHash),
      'localPdfPath': serializer.toJson<String?>(localPdfPath),
      'coverImagePath': serializer.toJson<String?>(coverImagePath),
      'spineColorHex': serializer.toJson<String>(spineColorHex),
      'pageCount': serializer.toJson<int>(pageCount),
      'readingStatus': serializer.toJson<String>(readingStatus),
      'aiSummary': serializer.toJson<String?>(aiSummary),
      'indexingStatus': serializer.toJson<String>(indexingStatus),
      'cloudProvider': serializer.toJson<String?>(cloudProvider),
      'cloudFileId': serializer.toJson<String?>(cloudFileId),
      'seriesName': serializer.toJson<String?>(seriesName),
      'seriesIndex': serializer.toJson<int?>(seriesIndex),
      'isFavorite': serializer.toJson<bool>(isFavorite),
      'isToRead': serializer.toJson<bool>(isToRead),
      'preferredTtsLanguage': serializer.toJson<String?>(preferredTtsLanguage),
      'isDownloaded': serializer.toJson<bool>(isDownloaded),
      'addedAt': serializer.toJson<int>(addedAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'deletedAt': serializer.toJson<int?>(deletedAt),
    };
  }

  Book copyWith(
          {String? id,
          String? title,
          Value<String?> author = const Value.absent(),
          String? fileHash,
          Value<String?> localPdfPath = const Value.absent(),
          Value<String?> coverImagePath = const Value.absent(),
          String? spineColorHex,
          int? pageCount,
          String? readingStatus,
          Value<String?> aiSummary = const Value.absent(),
          String? indexingStatus,
          Value<String?> cloudProvider = const Value.absent(),
          Value<String?> cloudFileId = const Value.absent(),
          Value<String?> seriesName = const Value.absent(),
          Value<int?> seriesIndex = const Value.absent(),
          bool? isFavorite,
          bool? isToRead,
          Value<String?> preferredTtsLanguage = const Value.absent(),
          bool? isDownloaded,
          int? addedAt,
          int? updatedAt,
          Value<int?> deletedAt = const Value.absent()}) =>
      Book(
        id: id ?? this.id,
        title: title ?? this.title,
        author: author.present ? author.value : this.author,
        fileHash: fileHash ?? this.fileHash,
        localPdfPath:
            localPdfPath.present ? localPdfPath.value : this.localPdfPath,
        coverImagePath:
            coverImagePath.present ? coverImagePath.value : this.coverImagePath,
        spineColorHex: spineColorHex ?? this.spineColorHex,
        pageCount: pageCount ?? this.pageCount,
        readingStatus: readingStatus ?? this.readingStatus,
        aiSummary: aiSummary.present ? aiSummary.value : this.aiSummary,
        indexingStatus: indexingStatus ?? this.indexingStatus,
        cloudProvider:
            cloudProvider.present ? cloudProvider.value : this.cloudProvider,
        cloudFileId: cloudFileId.present ? cloudFileId.value : this.cloudFileId,
        seriesName: seriesName.present ? seriesName.value : this.seriesName,
        seriesIndex: seriesIndex.present ? seriesIndex.value : this.seriesIndex,
        isFavorite: isFavorite ?? this.isFavorite,
        isToRead: isToRead ?? this.isToRead,
        preferredTtsLanguage: preferredTtsLanguage.present
            ? preferredTtsLanguage.value
            : this.preferredTtsLanguage,
        isDownloaded: isDownloaded ?? this.isDownloaded,
        addedAt: addedAt ?? this.addedAt,
        updatedAt: updatedAt ?? this.updatedAt,
        deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
      );
  Book copyWithCompanion(BooksCompanion data) {
    return Book(
      id: data.id.present ? data.id.value : this.id,
      title: data.title.present ? data.title.value : this.title,
      author: data.author.present ? data.author.value : this.author,
      fileHash: data.fileHash.present ? data.fileHash.value : this.fileHash,
      localPdfPath: data.localPdfPath.present
          ? data.localPdfPath.value
          : this.localPdfPath,
      coverImagePath: data.coverImagePath.present
          ? data.coverImagePath.value
          : this.coverImagePath,
      spineColorHex: data.spineColorHex.present
          ? data.spineColorHex.value
          : this.spineColorHex,
      pageCount: data.pageCount.present ? data.pageCount.value : this.pageCount,
      readingStatus: data.readingStatus.present
          ? data.readingStatus.value
          : this.readingStatus,
      aiSummary: data.aiSummary.present ? data.aiSummary.value : this.aiSummary,
      indexingStatus: data.indexingStatus.present
          ? data.indexingStatus.value
          : this.indexingStatus,
      cloudProvider: data.cloudProvider.present
          ? data.cloudProvider.value
          : this.cloudProvider,
      cloudFileId:
          data.cloudFileId.present ? data.cloudFileId.value : this.cloudFileId,
      seriesName:
          data.seriesName.present ? data.seriesName.value : this.seriesName,
      seriesIndex:
          data.seriesIndex.present ? data.seriesIndex.value : this.seriesIndex,
      isFavorite:
          data.isFavorite.present ? data.isFavorite.value : this.isFavorite,
      isToRead: data.isToRead.present ? data.isToRead.value : this.isToRead,
      preferredTtsLanguage: data.preferredTtsLanguage.present
          ? data.preferredTtsLanguage.value
          : this.preferredTtsLanguage,
      isDownloaded: data.isDownloaded.present
          ? data.isDownloaded.value
          : this.isDownloaded,
      addedAt: data.addedAt.present ? data.addedAt.value : this.addedAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Book(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('author: $author, ')
          ..write('fileHash: $fileHash, ')
          ..write('localPdfPath: $localPdfPath, ')
          ..write('coverImagePath: $coverImagePath, ')
          ..write('spineColorHex: $spineColorHex, ')
          ..write('pageCount: $pageCount, ')
          ..write('readingStatus: $readingStatus, ')
          ..write('aiSummary: $aiSummary, ')
          ..write('indexingStatus: $indexingStatus, ')
          ..write('cloudProvider: $cloudProvider, ')
          ..write('cloudFileId: $cloudFileId, ')
          ..write('seriesName: $seriesName, ')
          ..write('seriesIndex: $seriesIndex, ')
          ..write('isFavorite: $isFavorite, ')
          ..write('isToRead: $isToRead, ')
          ..write('preferredTtsLanguage: $preferredTtsLanguage, ')
          ..write('isDownloaded: $isDownloaded, ')
          ..write('addedAt: $addedAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
        id,
        title,
        author,
        fileHash,
        localPdfPath,
        coverImagePath,
        spineColorHex,
        pageCount,
        readingStatus,
        aiSummary,
        indexingStatus,
        cloudProvider,
        cloudFileId,
        seriesName,
        seriesIndex,
        isFavorite,
        isToRead,
        preferredTtsLanguage,
        isDownloaded,
        addedAt,
        updatedAt,
        deletedAt
      ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Book &&
          other.id == this.id &&
          other.title == this.title &&
          other.author == this.author &&
          other.fileHash == this.fileHash &&
          other.localPdfPath == this.localPdfPath &&
          other.coverImagePath == this.coverImagePath &&
          other.spineColorHex == this.spineColorHex &&
          other.pageCount == this.pageCount &&
          other.readingStatus == this.readingStatus &&
          other.aiSummary == this.aiSummary &&
          other.indexingStatus == this.indexingStatus &&
          other.cloudProvider == this.cloudProvider &&
          other.cloudFileId == this.cloudFileId &&
          other.seriesName == this.seriesName &&
          other.seriesIndex == this.seriesIndex &&
          other.isFavorite == this.isFavorite &&
          other.isToRead == this.isToRead &&
          other.preferredTtsLanguage == this.preferredTtsLanguage &&
          other.isDownloaded == this.isDownloaded &&
          other.addedAt == this.addedAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt);
}

class BooksCompanion extends UpdateCompanion<Book> {
  final Value<String> id;
  final Value<String> title;
  final Value<String?> author;
  final Value<String> fileHash;
  final Value<String?> localPdfPath;
  final Value<String?> coverImagePath;
  final Value<String> spineColorHex;
  final Value<int> pageCount;
  final Value<String> readingStatus;
  final Value<String?> aiSummary;
  final Value<String> indexingStatus;
  final Value<String?> cloudProvider;
  final Value<String?> cloudFileId;
  final Value<String?> seriesName;
  final Value<int?> seriesIndex;
  final Value<bool> isFavorite;
  final Value<bool> isToRead;
  final Value<String?> preferredTtsLanguage;
  final Value<bool> isDownloaded;
  final Value<int> addedAt;
  final Value<int> updatedAt;
  final Value<int?> deletedAt;
  final Value<int> rowid;
  const BooksCompanion({
    this.id = const Value.absent(),
    this.title = const Value.absent(),
    this.author = const Value.absent(),
    this.fileHash = const Value.absent(),
    this.localPdfPath = const Value.absent(),
    this.coverImagePath = const Value.absent(),
    this.spineColorHex = const Value.absent(),
    this.pageCount = const Value.absent(),
    this.readingStatus = const Value.absent(),
    this.aiSummary = const Value.absent(),
    this.indexingStatus = const Value.absent(),
    this.cloudProvider = const Value.absent(),
    this.cloudFileId = const Value.absent(),
    this.seriesName = const Value.absent(),
    this.seriesIndex = const Value.absent(),
    this.isFavorite = const Value.absent(),
    this.isToRead = const Value.absent(),
    this.preferredTtsLanguage = const Value.absent(),
    this.isDownloaded = const Value.absent(),
    this.addedAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BooksCompanion.insert({
    required String id,
    required String title,
    this.author = const Value.absent(),
    required String fileHash,
    this.localPdfPath = const Value.absent(),
    this.coverImagePath = const Value.absent(),
    required String spineColorHex,
    this.pageCount = const Value.absent(),
    this.readingStatus = const Value.absent(),
    this.aiSummary = const Value.absent(),
    this.indexingStatus = const Value.absent(),
    this.cloudProvider = const Value.absent(),
    this.cloudFileId = const Value.absent(),
    this.seriesName = const Value.absent(),
    this.seriesIndex = const Value.absent(),
    this.isFavorite = const Value.absent(),
    this.isToRead = const Value.absent(),
    this.preferredTtsLanguage = const Value.absent(),
    this.isDownloaded = const Value.absent(),
    required int addedAt,
    required int updatedAt,
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        title = Value(title),
        fileHash = Value(fileHash),
        spineColorHex = Value(spineColorHex),
        addedAt = Value(addedAt),
        updatedAt = Value(updatedAt);
  static Insertable<Book> custom({
    Expression<String>? id,
    Expression<String>? title,
    Expression<String>? author,
    Expression<String>? fileHash,
    Expression<String>? localPdfPath,
    Expression<String>? coverImagePath,
    Expression<String>? spineColorHex,
    Expression<int>? pageCount,
    Expression<String>? readingStatus,
    Expression<String>? aiSummary,
    Expression<String>? indexingStatus,
    Expression<String>? cloudProvider,
    Expression<String>? cloudFileId,
    Expression<String>? seriesName,
    Expression<int>? seriesIndex,
    Expression<bool>? isFavorite,
    Expression<bool>? isToRead,
    Expression<String>? preferredTtsLanguage,
    Expression<bool>? isDownloaded,
    Expression<int>? addedAt,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (title != null) 'title': title,
      if (author != null) 'author': author,
      if (fileHash != null) 'file_hash': fileHash,
      if (localPdfPath != null) 'local_pdf_path': localPdfPath,
      if (coverImagePath != null) 'cover_image_path': coverImagePath,
      if (spineColorHex != null) 'spine_color_hex': spineColorHex,
      if (pageCount != null) 'page_count': pageCount,
      if (readingStatus != null) 'reading_status': readingStatus,
      if (aiSummary != null) 'ai_summary': aiSummary,
      if (indexingStatus != null) 'indexing_status': indexingStatus,
      if (cloudProvider != null) 'cloud_provider': cloudProvider,
      if (cloudFileId != null) 'cloud_file_id': cloudFileId,
      if (seriesName != null) 'series_name': seriesName,
      if (seriesIndex != null) 'series_index': seriesIndex,
      if (isFavorite != null) 'is_favorite': isFavorite,
      if (isToRead != null) 'is_to_read': isToRead,
      if (preferredTtsLanguage != null)
        'preferred_tts_language': preferredTtsLanguage,
      if (isDownloaded != null) 'is_downloaded': isDownloaded,
      if (addedAt != null) 'added_at': addedAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BooksCompanion copyWith(
      {Value<String>? id,
      Value<String>? title,
      Value<String?>? author,
      Value<String>? fileHash,
      Value<String?>? localPdfPath,
      Value<String?>? coverImagePath,
      Value<String>? spineColorHex,
      Value<int>? pageCount,
      Value<String>? readingStatus,
      Value<String?>? aiSummary,
      Value<String>? indexingStatus,
      Value<String?>? cloudProvider,
      Value<String?>? cloudFileId,
      Value<String?>? seriesName,
      Value<int?>? seriesIndex,
      Value<bool>? isFavorite,
      Value<bool>? isToRead,
      Value<String?>? preferredTtsLanguage,
      Value<bool>? isDownloaded,
      Value<int>? addedAt,
      Value<int>? updatedAt,
      Value<int?>? deletedAt,
      Value<int>? rowid}) {
    return BooksCompanion(
      id: id ?? this.id,
      title: title ?? this.title,
      author: author ?? this.author,
      fileHash: fileHash ?? this.fileHash,
      localPdfPath: localPdfPath ?? this.localPdfPath,
      coverImagePath: coverImagePath ?? this.coverImagePath,
      spineColorHex: spineColorHex ?? this.spineColorHex,
      pageCount: pageCount ?? this.pageCount,
      readingStatus: readingStatus ?? this.readingStatus,
      aiSummary: aiSummary ?? this.aiSummary,
      indexingStatus: indexingStatus ?? this.indexingStatus,
      cloudProvider: cloudProvider ?? this.cloudProvider,
      cloudFileId: cloudFileId ?? this.cloudFileId,
      seriesName: seriesName ?? this.seriesName,
      seriesIndex: seriesIndex ?? this.seriesIndex,
      isFavorite: isFavorite ?? this.isFavorite,
      isToRead: isToRead ?? this.isToRead,
      preferredTtsLanguage: preferredTtsLanguage ?? this.preferredTtsLanguage,
      isDownloaded: isDownloaded ?? this.isDownloaded,
      addedAt: addedAt ?? this.addedAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (author.present) {
      map['author'] = Variable<String>(author.value);
    }
    if (fileHash.present) {
      map['file_hash'] = Variable<String>(fileHash.value);
    }
    if (localPdfPath.present) {
      map['local_pdf_path'] = Variable<String>(localPdfPath.value);
    }
    if (coverImagePath.present) {
      map['cover_image_path'] = Variable<String>(coverImagePath.value);
    }
    if (spineColorHex.present) {
      map['spine_color_hex'] = Variable<String>(spineColorHex.value);
    }
    if (pageCount.present) {
      map['page_count'] = Variable<int>(pageCount.value);
    }
    if (readingStatus.present) {
      map['reading_status'] = Variable<String>(readingStatus.value);
    }
    if (aiSummary.present) {
      map['ai_summary'] = Variable<String>(aiSummary.value);
    }
    if (indexingStatus.present) {
      map['indexing_status'] = Variable<String>(indexingStatus.value);
    }
    if (cloudProvider.present) {
      map['cloud_provider'] = Variable<String>(cloudProvider.value);
    }
    if (cloudFileId.present) {
      map['cloud_file_id'] = Variable<String>(cloudFileId.value);
    }
    if (seriesName.present) {
      map['series_name'] = Variable<String>(seriesName.value);
    }
    if (seriesIndex.present) {
      map['series_index'] = Variable<int>(seriesIndex.value);
    }
    if (isFavorite.present) {
      map['is_favorite'] = Variable<bool>(isFavorite.value);
    }
    if (isToRead.present) {
      map['is_to_read'] = Variable<bool>(isToRead.value);
    }
    if (preferredTtsLanguage.present) {
      map['preferred_tts_language'] =
          Variable<String>(preferredTtsLanguage.value);
    }
    if (isDownloaded.present) {
      map['is_downloaded'] = Variable<bool>(isDownloaded.value);
    }
    if (addedAt.present) {
      map['added_at'] = Variable<int>(addedAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BooksCompanion(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('author: $author, ')
          ..write('fileHash: $fileHash, ')
          ..write('localPdfPath: $localPdfPath, ')
          ..write('coverImagePath: $coverImagePath, ')
          ..write('spineColorHex: $spineColorHex, ')
          ..write('pageCount: $pageCount, ')
          ..write('readingStatus: $readingStatus, ')
          ..write('aiSummary: $aiSummary, ')
          ..write('indexingStatus: $indexingStatus, ')
          ..write('cloudProvider: $cloudProvider, ')
          ..write('cloudFileId: $cloudFileId, ')
          ..write('seriesName: $seriesName, ')
          ..write('seriesIndex: $seriesIndex, ')
          ..write('isFavorite: $isFavorite, ')
          ..write('isToRead: $isToRead, ')
          ..write('preferredTtsLanguage: $preferredTtsLanguage, ')
          ..write('isDownloaded: $isDownloaded, ')
          ..write('addedAt: $addedAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ShelvesTable extends Shelves with TableInfo<$ShelvesTable, Shelf> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ShelvesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _isAiGeneratedMeta =
      const VerificationMeta('isAiGenerated');
  @override
  late final GeneratedColumn<bool> isAiGenerated = GeneratedColumn<bool>(
      'is_ai_generated', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("is_ai_generated" IN (0, 1))'),
      defaultValue: const Constant(true));
  static const VerificationMeta _sortOrderMeta =
      const VerificationMeta('sortOrder');
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
      'sort_order', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns =>
      [id, name, isAiGenerated, sortOrder, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'shelves';
  @override
  VerificationContext validateIntegrity(Insertable<Shelf> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
          _nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('is_ai_generated')) {
      context.handle(
          _isAiGeneratedMeta,
          isAiGenerated.isAcceptableOrUnknown(
              data['is_ai_generated']!, _isAiGeneratedMeta));
    }
    if (data.containsKey('sort_order')) {
      context.handle(_sortOrderMeta,
          sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Shelf map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Shelf(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      isAiGenerated: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_ai_generated'])!,
      sortOrder: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}sort_order'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $ShelvesTable createAlias(String alias) {
    return $ShelvesTable(attachedDatabase, alias);
  }
}

class Shelf extends DataClass implements Insertable<Shelf> {
  final String id;
  final String name;
  final bool isAiGenerated;
  final int sortOrder;
  final int updatedAt;
  const Shelf(
      {required this.id,
      required this.name,
      required this.isAiGenerated,
      required this.sortOrder,
      required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['is_ai_generated'] = Variable<bool>(isAiGenerated);
    map['sort_order'] = Variable<int>(sortOrder);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  ShelvesCompanion toCompanion(bool nullToAbsent) {
    return ShelvesCompanion(
      id: Value(id),
      name: Value(name),
      isAiGenerated: Value(isAiGenerated),
      sortOrder: Value(sortOrder),
      updatedAt: Value(updatedAt),
    );
  }

  factory Shelf.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Shelf(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      isAiGenerated: serializer.fromJson<bool>(json['isAiGenerated']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'isAiGenerated': serializer.toJson<bool>(isAiGenerated),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  Shelf copyWith(
          {String? id,
          String? name,
          bool? isAiGenerated,
          int? sortOrder,
          int? updatedAt}) =>
      Shelf(
        id: id ?? this.id,
        name: name ?? this.name,
        isAiGenerated: isAiGenerated ?? this.isAiGenerated,
        sortOrder: sortOrder ?? this.sortOrder,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  Shelf copyWithCompanion(ShelvesCompanion data) {
    return Shelf(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      isAiGenerated: data.isAiGenerated.present
          ? data.isAiGenerated.value
          : this.isAiGenerated,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Shelf(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('isAiGenerated: $isAiGenerated, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, name, isAiGenerated, sortOrder, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Shelf &&
          other.id == this.id &&
          other.name == this.name &&
          other.isAiGenerated == this.isAiGenerated &&
          other.sortOrder == this.sortOrder &&
          other.updatedAt == this.updatedAt);
}

class ShelvesCompanion extends UpdateCompanion<Shelf> {
  final Value<String> id;
  final Value<String> name;
  final Value<bool> isAiGenerated;
  final Value<int> sortOrder;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const ShelvesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.isAiGenerated = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ShelvesCompanion.insert({
    required String id,
    required String name,
    this.isAiGenerated = const Value.absent(),
    this.sortOrder = const Value.absent(),
    required int updatedAt,
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        name = Value(name),
        updatedAt = Value(updatedAt);
  static Insertable<Shelf> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<bool>? isAiGenerated,
    Expression<int>? sortOrder,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (isAiGenerated != null) 'is_ai_generated': isAiGenerated,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ShelvesCompanion copyWith(
      {Value<String>? id,
      Value<String>? name,
      Value<bool>? isAiGenerated,
      Value<int>? sortOrder,
      Value<int>? updatedAt,
      Value<int>? rowid}) {
    return ShelvesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      isAiGenerated: isAiGenerated ?? this.isAiGenerated,
      sortOrder: sortOrder ?? this.sortOrder,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (isAiGenerated.present) {
      map['is_ai_generated'] = Variable<bool>(isAiGenerated.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ShelvesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('isAiGenerated: $isAiGenerated, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BookShelvesTable extends BookShelves
    with TableInfo<$BookShelvesTable, BookShelf> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BookShelvesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _bookIdMeta = const VerificationMeta('bookId');
  @override
  late final GeneratedColumn<String> bookId = GeneratedColumn<String>(
      'book_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES books (id) ON DELETE CASCADE'));
  static const VerificationMeta _shelfIdMeta =
      const VerificationMeta('shelfId');
  @override
  late final GeneratedColumn<String> shelfId = GeneratedColumn<String>(
      'shelf_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES shelves (id) ON DELETE CASCADE'));
  static const VerificationMeta _confidenceMeta =
      const VerificationMeta('confidence');
  @override
  late final GeneratedColumn<double> confidence = GeneratedColumn<double>(
      'confidence', aliasedName, false,
      type: DriftSqlType.double,
      requiredDuringInsert: false,
      defaultValue: const Constant(1.0));
  @override
  List<GeneratedColumn> get $columns => [bookId, shelfId, confidence];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'book_shelves';
  @override
  VerificationContext validateIntegrity(Insertable<BookShelf> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('book_id')) {
      context.handle(_bookIdMeta,
          bookId.isAcceptableOrUnknown(data['book_id']!, _bookIdMeta));
    } else if (isInserting) {
      context.missing(_bookIdMeta);
    }
    if (data.containsKey('shelf_id')) {
      context.handle(_shelfIdMeta,
          shelfId.isAcceptableOrUnknown(data['shelf_id']!, _shelfIdMeta));
    } else if (isInserting) {
      context.missing(_shelfIdMeta);
    }
    if (data.containsKey('confidence')) {
      context.handle(
          _confidenceMeta,
          confidence.isAcceptableOrUnknown(
              data['confidence']!, _confidenceMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {bookId, shelfId};
  @override
  BookShelf map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BookShelf(
      bookId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}book_id'])!,
      shelfId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}shelf_id'])!,
      confidence: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}confidence'])!,
    );
  }

  @override
  $BookShelvesTable createAlias(String alias) {
    return $BookShelvesTable(attachedDatabase, alias);
  }
}

class BookShelf extends DataClass implements Insertable<BookShelf> {
  final String bookId;
  final String shelfId;
  final double confidence;
  const BookShelf(
      {required this.bookId, required this.shelfId, required this.confidence});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['book_id'] = Variable<String>(bookId);
    map['shelf_id'] = Variable<String>(shelfId);
    map['confidence'] = Variable<double>(confidence);
    return map;
  }

  BookShelvesCompanion toCompanion(bool nullToAbsent) {
    return BookShelvesCompanion(
      bookId: Value(bookId),
      shelfId: Value(shelfId),
      confidence: Value(confidence),
    );
  }

  factory BookShelf.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BookShelf(
      bookId: serializer.fromJson<String>(json['bookId']),
      shelfId: serializer.fromJson<String>(json['shelfId']),
      confidence: serializer.fromJson<double>(json['confidence']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'bookId': serializer.toJson<String>(bookId),
      'shelfId': serializer.toJson<String>(shelfId),
      'confidence': serializer.toJson<double>(confidence),
    };
  }

  BookShelf copyWith({String? bookId, String? shelfId, double? confidence}) =>
      BookShelf(
        bookId: bookId ?? this.bookId,
        shelfId: shelfId ?? this.shelfId,
        confidence: confidence ?? this.confidence,
      );
  BookShelf copyWithCompanion(BookShelvesCompanion data) {
    return BookShelf(
      bookId: data.bookId.present ? data.bookId.value : this.bookId,
      shelfId: data.shelfId.present ? data.shelfId.value : this.shelfId,
      confidence:
          data.confidence.present ? data.confidence.value : this.confidence,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BookShelf(')
          ..write('bookId: $bookId, ')
          ..write('shelfId: $shelfId, ')
          ..write('confidence: $confidence')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(bookId, shelfId, confidence);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BookShelf &&
          other.bookId == this.bookId &&
          other.shelfId == this.shelfId &&
          other.confidence == this.confidence);
}

class BookShelvesCompanion extends UpdateCompanion<BookShelf> {
  final Value<String> bookId;
  final Value<String> shelfId;
  final Value<double> confidence;
  final Value<int> rowid;
  const BookShelvesCompanion({
    this.bookId = const Value.absent(),
    this.shelfId = const Value.absent(),
    this.confidence = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BookShelvesCompanion.insert({
    required String bookId,
    required String shelfId,
    this.confidence = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : bookId = Value(bookId),
        shelfId = Value(shelfId);
  static Insertable<BookShelf> custom({
    Expression<String>? bookId,
    Expression<String>? shelfId,
    Expression<double>? confidence,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (bookId != null) 'book_id': bookId,
      if (shelfId != null) 'shelf_id': shelfId,
      if (confidence != null) 'confidence': confidence,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BookShelvesCompanion copyWith(
      {Value<String>? bookId,
      Value<String>? shelfId,
      Value<double>? confidence,
      Value<int>? rowid}) {
    return BookShelvesCompanion(
      bookId: bookId ?? this.bookId,
      shelfId: shelfId ?? this.shelfId,
      confidence: confidence ?? this.confidence,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (bookId.present) {
      map['book_id'] = Variable<String>(bookId.value);
    }
    if (shelfId.present) {
      map['shelf_id'] = Variable<String>(shelfId.value);
    }
    if (confidence.present) {
      map['confidence'] = Variable<double>(confidence.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BookShelvesCompanion(')
          ..write('bookId: $bookId, ')
          ..write('shelfId: $shelfId, ')
          ..write('confidence: $confidence, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ReadingProgressesTable extends ReadingProgresses
    with TableInfo<$ReadingProgressesTable, ReadingProgress> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReadingProgressesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _bookIdMeta = const VerificationMeta('bookId');
  @override
  late final GeneratedColumn<String> bookId = GeneratedColumn<String>(
      'book_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES books (id) ON DELETE CASCADE'));
  static const VerificationMeta _currentPageMeta =
      const VerificationMeta('currentPage');
  @override
  late final GeneratedColumn<int> currentPage = GeneratedColumn<int>(
      'current_page', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(1));
  static const VerificationMeta _furthestPageMeta =
      const VerificationMeta('furthestPage');
  @override
  late final GeneratedColumn<int> furthestPage = GeneratedColumn<int>(
      'furthest_page', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(1));
  static const VerificationMeta _zoomScaleMeta =
      const VerificationMeta('zoomScale');
  @override
  late final GeneratedColumn<double> zoomScale = GeneratedColumn<double>(
      'zoom_scale', aliasedName, false,
      type: DriftSqlType.double,
      requiredDuringInsert: false,
      defaultValue: const Constant(1.0));
  static const VerificationMeta _viewportOffsetXMeta =
      const VerificationMeta('viewportOffsetX');
  @override
  late final GeneratedColumn<double> viewportOffsetX = GeneratedColumn<double>(
      'viewport_offset_x', aliasedName, false,
      type: DriftSqlType.double,
      requiredDuringInsert: false,
      defaultValue: const Constant(0.0));
  static const VerificationMeta _viewportOffsetYMeta =
      const VerificationMeta('viewportOffsetY');
  @override
  late final GeneratedColumn<double> viewportOffsetY = GeneratedColumn<double>(
      'viewport_offset_y', aliasedName, false,
      type: DriftSqlType.double,
      requiredDuringInsert: false,
      defaultValue: const Constant(0.0));
  static const VerificationMeta _totalReadingSecondsMeta =
      const VerificationMeta('totalReadingSeconds');
  @override
  late final GeneratedColumn<int> totalReadingSeconds = GeneratedColumn<int>(
      'total_reading_seconds', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _lastTtsPageMeta =
      const VerificationMeta('lastTtsPage');
  @override
  late final GeneratedColumn<int> lastTtsPage = GeneratedColumn<int>(
      'last_tts_page', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _lastTtsSegmentIndexMeta =
      const VerificationMeta('lastTtsSegmentIndex');
  @override
  late final GeneratedColumn<int> lastTtsSegmentIndex = GeneratedColumn<int>(
      'last_tts_segment_index', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _lastReadAtMeta =
      const VerificationMeta('lastReadAt');
  @override
  late final GeneratedColumn<int> lastReadAt = GeneratedColumn<int>(
      'last_read_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [
        bookId,
        currentPage,
        furthestPage,
        zoomScale,
        viewportOffsetX,
        viewportOffsetY,
        totalReadingSeconds,
        lastTtsPage,
        lastTtsSegmentIndex,
        lastReadAt,
        updatedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'reading_progresses';
  @override
  VerificationContext validateIntegrity(Insertable<ReadingProgress> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('book_id')) {
      context.handle(_bookIdMeta,
          bookId.isAcceptableOrUnknown(data['book_id']!, _bookIdMeta));
    } else if (isInserting) {
      context.missing(_bookIdMeta);
    }
    if (data.containsKey('current_page')) {
      context.handle(
          _currentPageMeta,
          currentPage.isAcceptableOrUnknown(
              data['current_page']!, _currentPageMeta));
    }
    if (data.containsKey('furthest_page')) {
      context.handle(
          _furthestPageMeta,
          furthestPage.isAcceptableOrUnknown(
              data['furthest_page']!, _furthestPageMeta));
    }
    if (data.containsKey('zoom_scale')) {
      context.handle(_zoomScaleMeta,
          zoomScale.isAcceptableOrUnknown(data['zoom_scale']!, _zoomScaleMeta));
    }
    if (data.containsKey('viewport_offset_x')) {
      context.handle(
          _viewportOffsetXMeta,
          viewportOffsetX.isAcceptableOrUnknown(
              data['viewport_offset_x']!, _viewportOffsetXMeta));
    }
    if (data.containsKey('viewport_offset_y')) {
      context.handle(
          _viewportOffsetYMeta,
          viewportOffsetY.isAcceptableOrUnknown(
              data['viewport_offset_y']!, _viewportOffsetYMeta));
    }
    if (data.containsKey('total_reading_seconds')) {
      context.handle(
          _totalReadingSecondsMeta,
          totalReadingSeconds.isAcceptableOrUnknown(
              data['total_reading_seconds']!, _totalReadingSecondsMeta));
    }
    if (data.containsKey('last_tts_page')) {
      context.handle(
          _lastTtsPageMeta,
          lastTtsPage.isAcceptableOrUnknown(
              data['last_tts_page']!, _lastTtsPageMeta));
    }
    if (data.containsKey('last_tts_segment_index')) {
      context.handle(
          _lastTtsSegmentIndexMeta,
          lastTtsSegmentIndex.isAcceptableOrUnknown(
              data['last_tts_segment_index']!, _lastTtsSegmentIndexMeta));
    }
    if (data.containsKey('last_read_at')) {
      context.handle(
          _lastReadAtMeta,
          lastReadAt.isAcceptableOrUnknown(
              data['last_read_at']!, _lastReadAtMeta));
    } else if (isInserting) {
      context.missing(_lastReadAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {bookId};
  @override
  ReadingProgress map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReadingProgress(
      bookId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}book_id'])!,
      currentPage: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}current_page'])!,
      furthestPage: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}furthest_page'])!,
      zoomScale: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}zoom_scale'])!,
      viewportOffsetX: attachedDatabase.typeMapping.read(
          DriftSqlType.double, data['${effectivePrefix}viewport_offset_x'])!,
      viewportOffsetY: attachedDatabase.typeMapping.read(
          DriftSqlType.double, data['${effectivePrefix}viewport_offset_y'])!,
      totalReadingSeconds: attachedDatabase.typeMapping.read(
          DriftSqlType.int, data['${effectivePrefix}total_reading_seconds'])!,
      lastTtsPage: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}last_tts_page']),
      lastTtsSegmentIndex: attachedDatabase.typeMapping.read(
          DriftSqlType.int, data['${effectivePrefix}last_tts_segment_index']),
      lastReadAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}last_read_at'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $ReadingProgressesTable createAlias(String alias) {
    return $ReadingProgressesTable(attachedDatabase, alias);
  }
}

class ReadingProgress extends DataClass implements Insertable<ReadingProgress> {
  final String bookId;
  final int currentPage;
  final int furthestPage;
  final double zoomScale;
  final double viewportOffsetX;
  final double viewportOffsetY;
  final int totalReadingSeconds;
  final int? lastTtsPage;
  final int? lastTtsSegmentIndex;
  final int lastReadAt;
  final int updatedAt;
  const ReadingProgress(
      {required this.bookId,
      required this.currentPage,
      required this.furthestPage,
      required this.zoomScale,
      required this.viewportOffsetX,
      required this.viewportOffsetY,
      required this.totalReadingSeconds,
      this.lastTtsPage,
      this.lastTtsSegmentIndex,
      required this.lastReadAt,
      required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['book_id'] = Variable<String>(bookId);
    map['current_page'] = Variable<int>(currentPage);
    map['furthest_page'] = Variable<int>(furthestPage);
    map['zoom_scale'] = Variable<double>(zoomScale);
    map['viewport_offset_x'] = Variable<double>(viewportOffsetX);
    map['viewport_offset_y'] = Variable<double>(viewportOffsetY);
    map['total_reading_seconds'] = Variable<int>(totalReadingSeconds);
    if (!nullToAbsent || lastTtsPage != null) {
      map['last_tts_page'] = Variable<int>(lastTtsPage);
    }
    if (!nullToAbsent || lastTtsSegmentIndex != null) {
      map['last_tts_segment_index'] = Variable<int>(lastTtsSegmentIndex);
    }
    map['last_read_at'] = Variable<int>(lastReadAt);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  ReadingProgressesCompanion toCompanion(bool nullToAbsent) {
    return ReadingProgressesCompanion(
      bookId: Value(bookId),
      currentPage: Value(currentPage),
      furthestPage: Value(furthestPage),
      zoomScale: Value(zoomScale),
      viewportOffsetX: Value(viewportOffsetX),
      viewportOffsetY: Value(viewportOffsetY),
      totalReadingSeconds: Value(totalReadingSeconds),
      lastTtsPage: lastTtsPage == null && nullToAbsent
          ? const Value.absent()
          : Value(lastTtsPage),
      lastTtsSegmentIndex: lastTtsSegmentIndex == null && nullToAbsent
          ? const Value.absent()
          : Value(lastTtsSegmentIndex),
      lastReadAt: Value(lastReadAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory ReadingProgress.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReadingProgress(
      bookId: serializer.fromJson<String>(json['bookId']),
      currentPage: serializer.fromJson<int>(json['currentPage']),
      furthestPage: serializer.fromJson<int>(json['furthestPage']),
      zoomScale: serializer.fromJson<double>(json['zoomScale']),
      viewportOffsetX: serializer.fromJson<double>(json['viewportOffsetX']),
      viewportOffsetY: serializer.fromJson<double>(json['viewportOffsetY']),
      totalReadingSeconds:
          serializer.fromJson<int>(json['totalReadingSeconds']),
      lastTtsPage: serializer.fromJson<int?>(json['lastTtsPage']),
      lastTtsSegmentIndex:
          serializer.fromJson<int?>(json['lastTtsSegmentIndex']),
      lastReadAt: serializer.fromJson<int>(json['lastReadAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'bookId': serializer.toJson<String>(bookId),
      'currentPage': serializer.toJson<int>(currentPage),
      'furthestPage': serializer.toJson<int>(furthestPage),
      'zoomScale': serializer.toJson<double>(zoomScale),
      'viewportOffsetX': serializer.toJson<double>(viewportOffsetX),
      'viewportOffsetY': serializer.toJson<double>(viewportOffsetY),
      'totalReadingSeconds': serializer.toJson<int>(totalReadingSeconds),
      'lastTtsPage': serializer.toJson<int?>(lastTtsPage),
      'lastTtsSegmentIndex': serializer.toJson<int?>(lastTtsSegmentIndex),
      'lastReadAt': serializer.toJson<int>(lastReadAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  ReadingProgress copyWith(
          {String? bookId,
          int? currentPage,
          int? furthestPage,
          double? zoomScale,
          double? viewportOffsetX,
          double? viewportOffsetY,
          int? totalReadingSeconds,
          Value<int?> lastTtsPage = const Value.absent(),
          Value<int?> lastTtsSegmentIndex = const Value.absent(),
          int? lastReadAt,
          int? updatedAt}) =>
      ReadingProgress(
        bookId: bookId ?? this.bookId,
        currentPage: currentPage ?? this.currentPage,
        furthestPage: furthestPage ?? this.furthestPage,
        zoomScale: zoomScale ?? this.zoomScale,
        viewportOffsetX: viewportOffsetX ?? this.viewportOffsetX,
        viewportOffsetY: viewportOffsetY ?? this.viewportOffsetY,
        totalReadingSeconds: totalReadingSeconds ?? this.totalReadingSeconds,
        lastTtsPage: lastTtsPage.present ? lastTtsPage.value : this.lastTtsPage,
        lastTtsSegmentIndex: lastTtsSegmentIndex.present
            ? lastTtsSegmentIndex.value
            : this.lastTtsSegmentIndex,
        lastReadAt: lastReadAt ?? this.lastReadAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  ReadingProgress copyWithCompanion(ReadingProgressesCompanion data) {
    return ReadingProgress(
      bookId: data.bookId.present ? data.bookId.value : this.bookId,
      currentPage:
          data.currentPage.present ? data.currentPage.value : this.currentPage,
      furthestPage: data.furthestPage.present
          ? data.furthestPage.value
          : this.furthestPage,
      zoomScale: data.zoomScale.present ? data.zoomScale.value : this.zoomScale,
      viewportOffsetX: data.viewportOffsetX.present
          ? data.viewportOffsetX.value
          : this.viewportOffsetX,
      viewportOffsetY: data.viewportOffsetY.present
          ? data.viewportOffsetY.value
          : this.viewportOffsetY,
      totalReadingSeconds: data.totalReadingSeconds.present
          ? data.totalReadingSeconds.value
          : this.totalReadingSeconds,
      lastTtsPage:
          data.lastTtsPage.present ? data.lastTtsPage.value : this.lastTtsPage,
      lastTtsSegmentIndex: data.lastTtsSegmentIndex.present
          ? data.lastTtsSegmentIndex.value
          : this.lastTtsSegmentIndex,
      lastReadAt:
          data.lastReadAt.present ? data.lastReadAt.value : this.lastReadAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReadingProgress(')
          ..write('bookId: $bookId, ')
          ..write('currentPage: $currentPage, ')
          ..write('furthestPage: $furthestPage, ')
          ..write('zoomScale: $zoomScale, ')
          ..write('viewportOffsetX: $viewportOffsetX, ')
          ..write('viewportOffsetY: $viewportOffsetY, ')
          ..write('totalReadingSeconds: $totalReadingSeconds, ')
          ..write('lastTtsPage: $lastTtsPage, ')
          ..write('lastTtsSegmentIndex: $lastTtsSegmentIndex, ')
          ..write('lastReadAt: $lastReadAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      bookId,
      currentPage,
      furthestPage,
      zoomScale,
      viewportOffsetX,
      viewportOffsetY,
      totalReadingSeconds,
      lastTtsPage,
      lastTtsSegmentIndex,
      lastReadAt,
      updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReadingProgress &&
          other.bookId == this.bookId &&
          other.currentPage == this.currentPage &&
          other.furthestPage == this.furthestPage &&
          other.zoomScale == this.zoomScale &&
          other.viewportOffsetX == this.viewportOffsetX &&
          other.viewportOffsetY == this.viewportOffsetY &&
          other.totalReadingSeconds == this.totalReadingSeconds &&
          other.lastTtsPage == this.lastTtsPage &&
          other.lastTtsSegmentIndex == this.lastTtsSegmentIndex &&
          other.lastReadAt == this.lastReadAt &&
          other.updatedAt == this.updatedAt);
}

class ReadingProgressesCompanion extends UpdateCompanion<ReadingProgress> {
  final Value<String> bookId;
  final Value<int> currentPage;
  final Value<int> furthestPage;
  final Value<double> zoomScale;
  final Value<double> viewportOffsetX;
  final Value<double> viewportOffsetY;
  final Value<int> totalReadingSeconds;
  final Value<int?> lastTtsPage;
  final Value<int?> lastTtsSegmentIndex;
  final Value<int> lastReadAt;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const ReadingProgressesCompanion({
    this.bookId = const Value.absent(),
    this.currentPage = const Value.absent(),
    this.furthestPage = const Value.absent(),
    this.zoomScale = const Value.absent(),
    this.viewportOffsetX = const Value.absent(),
    this.viewportOffsetY = const Value.absent(),
    this.totalReadingSeconds = const Value.absent(),
    this.lastTtsPage = const Value.absent(),
    this.lastTtsSegmentIndex = const Value.absent(),
    this.lastReadAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ReadingProgressesCompanion.insert({
    required String bookId,
    this.currentPage = const Value.absent(),
    this.furthestPage = const Value.absent(),
    this.zoomScale = const Value.absent(),
    this.viewportOffsetX = const Value.absent(),
    this.viewportOffsetY = const Value.absent(),
    this.totalReadingSeconds = const Value.absent(),
    this.lastTtsPage = const Value.absent(),
    this.lastTtsSegmentIndex = const Value.absent(),
    required int lastReadAt,
    required int updatedAt,
    this.rowid = const Value.absent(),
  })  : bookId = Value(bookId),
        lastReadAt = Value(lastReadAt),
        updatedAt = Value(updatedAt);
  static Insertable<ReadingProgress> custom({
    Expression<String>? bookId,
    Expression<int>? currentPage,
    Expression<int>? furthestPage,
    Expression<double>? zoomScale,
    Expression<double>? viewportOffsetX,
    Expression<double>? viewportOffsetY,
    Expression<int>? totalReadingSeconds,
    Expression<int>? lastTtsPage,
    Expression<int>? lastTtsSegmentIndex,
    Expression<int>? lastReadAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (bookId != null) 'book_id': bookId,
      if (currentPage != null) 'current_page': currentPage,
      if (furthestPage != null) 'furthest_page': furthestPage,
      if (zoomScale != null) 'zoom_scale': zoomScale,
      if (viewportOffsetX != null) 'viewport_offset_x': viewportOffsetX,
      if (viewportOffsetY != null) 'viewport_offset_y': viewportOffsetY,
      if (totalReadingSeconds != null)
        'total_reading_seconds': totalReadingSeconds,
      if (lastTtsPage != null) 'last_tts_page': lastTtsPage,
      if (lastTtsSegmentIndex != null)
        'last_tts_segment_index': lastTtsSegmentIndex,
      if (lastReadAt != null) 'last_read_at': lastReadAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ReadingProgressesCompanion copyWith(
      {Value<String>? bookId,
      Value<int>? currentPage,
      Value<int>? furthestPage,
      Value<double>? zoomScale,
      Value<double>? viewportOffsetX,
      Value<double>? viewportOffsetY,
      Value<int>? totalReadingSeconds,
      Value<int?>? lastTtsPage,
      Value<int?>? lastTtsSegmentIndex,
      Value<int>? lastReadAt,
      Value<int>? updatedAt,
      Value<int>? rowid}) {
    return ReadingProgressesCompanion(
      bookId: bookId ?? this.bookId,
      currentPage: currentPage ?? this.currentPage,
      furthestPage: furthestPage ?? this.furthestPage,
      zoomScale: zoomScale ?? this.zoomScale,
      viewportOffsetX: viewportOffsetX ?? this.viewportOffsetX,
      viewportOffsetY: viewportOffsetY ?? this.viewportOffsetY,
      totalReadingSeconds: totalReadingSeconds ?? this.totalReadingSeconds,
      lastTtsPage: lastTtsPage ?? this.lastTtsPage,
      lastTtsSegmentIndex: lastTtsSegmentIndex ?? this.lastTtsSegmentIndex,
      lastReadAt: lastReadAt ?? this.lastReadAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (bookId.present) {
      map['book_id'] = Variable<String>(bookId.value);
    }
    if (currentPage.present) {
      map['current_page'] = Variable<int>(currentPage.value);
    }
    if (furthestPage.present) {
      map['furthest_page'] = Variable<int>(furthestPage.value);
    }
    if (zoomScale.present) {
      map['zoom_scale'] = Variable<double>(zoomScale.value);
    }
    if (viewportOffsetX.present) {
      map['viewport_offset_x'] = Variable<double>(viewportOffsetX.value);
    }
    if (viewportOffsetY.present) {
      map['viewport_offset_y'] = Variable<double>(viewportOffsetY.value);
    }
    if (totalReadingSeconds.present) {
      map['total_reading_seconds'] = Variable<int>(totalReadingSeconds.value);
    }
    if (lastTtsPage.present) {
      map['last_tts_page'] = Variable<int>(lastTtsPage.value);
    }
    if (lastTtsSegmentIndex.present) {
      map['last_tts_segment_index'] = Variable<int>(lastTtsSegmentIndex.value);
    }
    if (lastReadAt.present) {
      map['last_read_at'] = Variable<int>(lastReadAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReadingProgressesCompanion(')
          ..write('bookId: $bookId, ')
          ..write('currentPage: $currentPage, ')
          ..write('furthestPage: $furthestPage, ')
          ..write('zoomScale: $zoomScale, ')
          ..write('viewportOffsetX: $viewportOffsetX, ')
          ..write('viewportOffsetY: $viewportOffsetY, ')
          ..write('totalReadingSeconds: $totalReadingSeconds, ')
          ..write('lastTtsPage: $lastTtsPage, ')
          ..write('lastTtsSegmentIndex: $lastTtsSegmentIndex, ')
          ..write('lastReadAt: $lastReadAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AnnotationsTable extends Annotations
    with TableInfo<$AnnotationsTable, Annotation> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AnnotationsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _bookIdMeta = const VerificationMeta('bookId');
  @override
  late final GeneratedColumn<String> bookId = GeneratedColumn<String>(
      'book_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES books (id) ON DELETE CASCADE'));
  static const VerificationMeta _pageNumberMeta =
      const VerificationMeta('pageNumber');
  @override
  late final GeneratedColumn<int> pageNumber = GeneratedColumn<int>(
      'page_number', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
      'kind', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _colorHexMeta =
      const VerificationMeta('colorHex');
  @override
  late final GeneratedColumn<String> colorHex = GeneratedColumn<String>(
      'color_hex', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _strokeWidthMeta =
      const VerificationMeta('strokeWidth');
  @override
  late final GeneratedColumn<double> strokeWidth = GeneratedColumn<double>(
      'stroke_width', aliasedName, false,
      type: DriftSqlType.double, requiredDuringInsert: true);
  static const VerificationMeta _opacityMeta =
      const VerificationMeta('opacity');
  @override
  late final GeneratedColumn<double> opacity = GeneratedColumn<double>(
      'opacity', aliasedName, false,
      type: DriftSqlType.double,
      requiredDuringInsert: false,
      defaultValue: const Constant(1.0));
  static const VerificationMeta _geometryJsonMeta =
      const VerificationMeta('geometryJson');
  @override
  late final GeneratedColumn<String> geometryJson = GeneratedColumn<String>(
      'geometry_json', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _boundsMinXMeta =
      const VerificationMeta('boundsMinX');
  @override
  late final GeneratedColumn<double> boundsMinX = GeneratedColumn<double>(
      'bounds_min_x', aliasedName, false,
      type: DriftSqlType.double, requiredDuringInsert: true);
  static const VerificationMeta _boundsMinYMeta =
      const VerificationMeta('boundsMinY');
  @override
  late final GeneratedColumn<double> boundsMinY = GeneratedColumn<double>(
      'bounds_min_y', aliasedName, false,
      type: DriftSqlType.double, requiredDuringInsert: true);
  static const VerificationMeta _boundsMaxXMeta =
      const VerificationMeta('boundsMaxX');
  @override
  late final GeneratedColumn<double> boundsMaxX = GeneratedColumn<double>(
      'bounds_max_x', aliasedName, false,
      type: DriftSqlType.double, requiredDuringInsert: true);
  static const VerificationMeta _boundsMaxYMeta =
      const VerificationMeta('boundsMaxY');
  @override
  late final GeneratedColumn<double> boundsMaxY = GeneratedColumn<double>(
      'bounds_max_y', aliasedName, false,
      type: DriftSqlType.double, requiredDuringInsert: true);
  static const VerificationMeta _extractedTextMeta =
      const VerificationMeta('extractedText');
  @override
  late final GeneratedColumn<String> extractedText = GeneratedColumn<String>(
      'extracted_text', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
      'created_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _deletedAtMeta =
      const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
      'deleted_at', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        bookId,
        pageNumber,
        kind,
        colorHex,
        strokeWidth,
        opacity,
        geometryJson,
        boundsMinX,
        boundsMinY,
        boundsMaxX,
        boundsMaxY,
        extractedText,
        createdAt,
        updatedAt,
        deletedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'annotations';
  @override
  VerificationContext validateIntegrity(Insertable<Annotation> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('book_id')) {
      context.handle(_bookIdMeta,
          bookId.isAcceptableOrUnknown(data['book_id']!, _bookIdMeta));
    } else if (isInserting) {
      context.missing(_bookIdMeta);
    }
    if (data.containsKey('page_number')) {
      context.handle(
          _pageNumberMeta,
          pageNumber.isAcceptableOrUnknown(
              data['page_number']!, _pageNumberMeta));
    } else if (isInserting) {
      context.missing(_pageNumberMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
          _kindMeta, kind.isAcceptableOrUnknown(data['kind']!, _kindMeta));
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('color_hex')) {
      context.handle(_colorHexMeta,
          colorHex.isAcceptableOrUnknown(data['color_hex']!, _colorHexMeta));
    } else if (isInserting) {
      context.missing(_colorHexMeta);
    }
    if (data.containsKey('stroke_width')) {
      context.handle(
          _strokeWidthMeta,
          strokeWidth.isAcceptableOrUnknown(
              data['stroke_width']!, _strokeWidthMeta));
    } else if (isInserting) {
      context.missing(_strokeWidthMeta);
    }
    if (data.containsKey('opacity')) {
      context.handle(_opacityMeta,
          opacity.isAcceptableOrUnknown(data['opacity']!, _opacityMeta));
    }
    if (data.containsKey('geometry_json')) {
      context.handle(
          _geometryJsonMeta,
          geometryJson.isAcceptableOrUnknown(
              data['geometry_json']!, _geometryJsonMeta));
    } else if (isInserting) {
      context.missing(_geometryJsonMeta);
    }
    if (data.containsKey('bounds_min_x')) {
      context.handle(
          _boundsMinXMeta,
          boundsMinX.isAcceptableOrUnknown(
              data['bounds_min_x']!, _boundsMinXMeta));
    } else if (isInserting) {
      context.missing(_boundsMinXMeta);
    }
    if (data.containsKey('bounds_min_y')) {
      context.handle(
          _boundsMinYMeta,
          boundsMinY.isAcceptableOrUnknown(
              data['bounds_min_y']!, _boundsMinYMeta));
    } else if (isInserting) {
      context.missing(_boundsMinYMeta);
    }
    if (data.containsKey('bounds_max_x')) {
      context.handle(
          _boundsMaxXMeta,
          boundsMaxX.isAcceptableOrUnknown(
              data['bounds_max_x']!, _boundsMaxXMeta));
    } else if (isInserting) {
      context.missing(_boundsMaxXMeta);
    }
    if (data.containsKey('bounds_max_y')) {
      context.handle(
          _boundsMaxYMeta,
          boundsMaxY.isAcceptableOrUnknown(
              data['bounds_max_y']!, _boundsMaxYMeta));
    } else if (isInserting) {
      context.missing(_boundsMaxYMeta);
    }
    if (data.containsKey('extracted_text')) {
      context.handle(
          _extractedTextMeta,
          extractedText.isAcceptableOrUnknown(
              data['extracted_text']!, _extractedTextMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta,
          deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Annotation map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Annotation(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      bookId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}book_id'])!,
      pageNumber: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}page_number'])!,
      kind: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}kind'])!,
      colorHex: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}color_hex'])!,
      strokeWidth: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}stroke_width'])!,
      opacity: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}opacity'])!,
      geometryJson: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}geometry_json'])!,
      boundsMinX: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}bounds_min_x'])!,
      boundsMinY: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}bounds_min_y'])!,
      boundsMaxX: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}bounds_max_x'])!,
      boundsMaxY: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}bounds_max_y'])!,
      extractedText: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}extracted_text']),
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}created_at'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
      deletedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}deleted_at']),
    );
  }

  @override
  $AnnotationsTable createAlias(String alias) {
    return $AnnotationsTable(attachedDatabase, alias);
  }
}

class Annotation extends DataClass implements Insertable<Annotation> {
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
  const Annotation(
      {required this.id,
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
      this.deletedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['book_id'] = Variable<String>(bookId);
    map['page_number'] = Variable<int>(pageNumber);
    map['kind'] = Variable<String>(kind);
    map['color_hex'] = Variable<String>(colorHex);
    map['stroke_width'] = Variable<double>(strokeWidth);
    map['opacity'] = Variable<double>(opacity);
    map['geometry_json'] = Variable<String>(geometryJson);
    map['bounds_min_x'] = Variable<double>(boundsMinX);
    map['bounds_min_y'] = Variable<double>(boundsMinY);
    map['bounds_max_x'] = Variable<double>(boundsMaxX);
    map['bounds_max_y'] = Variable<double>(boundsMaxY);
    if (!nullToAbsent || extractedText != null) {
      map['extracted_text'] = Variable<String>(extractedText);
    }
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    return map;
  }

  AnnotationsCompanion toCompanion(bool nullToAbsent) {
    return AnnotationsCompanion(
      id: Value(id),
      bookId: Value(bookId),
      pageNumber: Value(pageNumber),
      kind: Value(kind),
      colorHex: Value(colorHex),
      strokeWidth: Value(strokeWidth),
      opacity: Value(opacity),
      geometryJson: Value(geometryJson),
      boundsMinX: Value(boundsMinX),
      boundsMinY: Value(boundsMinY),
      boundsMaxX: Value(boundsMaxX),
      boundsMaxY: Value(boundsMaxY),
      extractedText: extractedText == null && nullToAbsent
          ? const Value.absent()
          : Value(extractedText),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
    );
  }

  factory Annotation.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Annotation(
      id: serializer.fromJson<String>(json['id']),
      bookId: serializer.fromJson<String>(json['bookId']),
      pageNumber: serializer.fromJson<int>(json['pageNumber']),
      kind: serializer.fromJson<String>(json['kind']),
      colorHex: serializer.fromJson<String>(json['colorHex']),
      strokeWidth: serializer.fromJson<double>(json['strokeWidth']),
      opacity: serializer.fromJson<double>(json['opacity']),
      geometryJson: serializer.fromJson<String>(json['geometryJson']),
      boundsMinX: serializer.fromJson<double>(json['boundsMinX']),
      boundsMinY: serializer.fromJson<double>(json['boundsMinY']),
      boundsMaxX: serializer.fromJson<double>(json['boundsMaxX']),
      boundsMaxY: serializer.fromJson<double>(json['boundsMaxY']),
      extractedText: serializer.fromJson<String?>(json['extractedText']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'bookId': serializer.toJson<String>(bookId),
      'pageNumber': serializer.toJson<int>(pageNumber),
      'kind': serializer.toJson<String>(kind),
      'colorHex': serializer.toJson<String>(colorHex),
      'strokeWidth': serializer.toJson<double>(strokeWidth),
      'opacity': serializer.toJson<double>(opacity),
      'geometryJson': serializer.toJson<String>(geometryJson),
      'boundsMinX': serializer.toJson<double>(boundsMinX),
      'boundsMinY': serializer.toJson<double>(boundsMinY),
      'boundsMaxX': serializer.toJson<double>(boundsMaxX),
      'boundsMaxY': serializer.toJson<double>(boundsMaxY),
      'extractedText': serializer.toJson<String?>(extractedText),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'deletedAt': serializer.toJson<int?>(deletedAt),
    };
  }

  Annotation copyWith(
          {String? id,
          String? bookId,
          int? pageNumber,
          String? kind,
          String? colorHex,
          double? strokeWidth,
          double? opacity,
          String? geometryJson,
          double? boundsMinX,
          double? boundsMinY,
          double? boundsMaxX,
          double? boundsMaxY,
          Value<String?> extractedText = const Value.absent(),
          int? createdAt,
          int? updatedAt,
          Value<int?> deletedAt = const Value.absent()}) =>
      Annotation(
        id: id ?? this.id,
        bookId: bookId ?? this.bookId,
        pageNumber: pageNumber ?? this.pageNumber,
        kind: kind ?? this.kind,
        colorHex: colorHex ?? this.colorHex,
        strokeWidth: strokeWidth ?? this.strokeWidth,
        opacity: opacity ?? this.opacity,
        geometryJson: geometryJson ?? this.geometryJson,
        boundsMinX: boundsMinX ?? this.boundsMinX,
        boundsMinY: boundsMinY ?? this.boundsMinY,
        boundsMaxX: boundsMaxX ?? this.boundsMaxX,
        boundsMaxY: boundsMaxY ?? this.boundsMaxY,
        extractedText:
            extractedText.present ? extractedText.value : this.extractedText,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
      );
  Annotation copyWithCompanion(AnnotationsCompanion data) {
    return Annotation(
      id: data.id.present ? data.id.value : this.id,
      bookId: data.bookId.present ? data.bookId.value : this.bookId,
      pageNumber:
          data.pageNumber.present ? data.pageNumber.value : this.pageNumber,
      kind: data.kind.present ? data.kind.value : this.kind,
      colorHex: data.colorHex.present ? data.colorHex.value : this.colorHex,
      strokeWidth:
          data.strokeWidth.present ? data.strokeWidth.value : this.strokeWidth,
      opacity: data.opacity.present ? data.opacity.value : this.opacity,
      geometryJson: data.geometryJson.present
          ? data.geometryJson.value
          : this.geometryJson,
      boundsMinX:
          data.boundsMinX.present ? data.boundsMinX.value : this.boundsMinX,
      boundsMinY:
          data.boundsMinY.present ? data.boundsMinY.value : this.boundsMinY,
      boundsMaxX:
          data.boundsMaxX.present ? data.boundsMaxX.value : this.boundsMaxX,
      boundsMaxY:
          data.boundsMaxY.present ? data.boundsMaxY.value : this.boundsMaxY,
      extractedText: data.extractedText.present
          ? data.extractedText.value
          : this.extractedText,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Annotation(')
          ..write('id: $id, ')
          ..write('bookId: $bookId, ')
          ..write('pageNumber: $pageNumber, ')
          ..write('kind: $kind, ')
          ..write('colorHex: $colorHex, ')
          ..write('strokeWidth: $strokeWidth, ')
          ..write('opacity: $opacity, ')
          ..write('geometryJson: $geometryJson, ')
          ..write('boundsMinX: $boundsMinX, ')
          ..write('boundsMinY: $boundsMinY, ')
          ..write('boundsMaxX: $boundsMaxX, ')
          ..write('boundsMaxY: $boundsMaxY, ')
          ..write('extractedText: $extractedText, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      bookId,
      pageNumber,
      kind,
      colorHex,
      strokeWidth,
      opacity,
      geometryJson,
      boundsMinX,
      boundsMinY,
      boundsMaxX,
      boundsMaxY,
      extractedText,
      createdAt,
      updatedAt,
      deletedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Annotation &&
          other.id == this.id &&
          other.bookId == this.bookId &&
          other.pageNumber == this.pageNumber &&
          other.kind == this.kind &&
          other.colorHex == this.colorHex &&
          other.strokeWidth == this.strokeWidth &&
          other.opacity == this.opacity &&
          other.geometryJson == this.geometryJson &&
          other.boundsMinX == this.boundsMinX &&
          other.boundsMinY == this.boundsMinY &&
          other.boundsMaxX == this.boundsMaxX &&
          other.boundsMaxY == this.boundsMaxY &&
          other.extractedText == this.extractedText &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt);
}

class AnnotationsCompanion extends UpdateCompanion<Annotation> {
  final Value<String> id;
  final Value<String> bookId;
  final Value<int> pageNumber;
  final Value<String> kind;
  final Value<String> colorHex;
  final Value<double> strokeWidth;
  final Value<double> opacity;
  final Value<String> geometryJson;
  final Value<double> boundsMinX;
  final Value<double> boundsMinY;
  final Value<double> boundsMaxX;
  final Value<double> boundsMaxY;
  final Value<String?> extractedText;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int?> deletedAt;
  final Value<int> rowid;
  const AnnotationsCompanion({
    this.id = const Value.absent(),
    this.bookId = const Value.absent(),
    this.pageNumber = const Value.absent(),
    this.kind = const Value.absent(),
    this.colorHex = const Value.absent(),
    this.strokeWidth = const Value.absent(),
    this.opacity = const Value.absent(),
    this.geometryJson = const Value.absent(),
    this.boundsMinX = const Value.absent(),
    this.boundsMinY = const Value.absent(),
    this.boundsMaxX = const Value.absent(),
    this.boundsMaxY = const Value.absent(),
    this.extractedText = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AnnotationsCompanion.insert({
    required String id,
    required String bookId,
    required int pageNumber,
    required String kind,
    required String colorHex,
    required double strokeWidth,
    this.opacity = const Value.absent(),
    required String geometryJson,
    required double boundsMinX,
    required double boundsMinY,
    required double boundsMaxX,
    required double boundsMaxY,
    this.extractedText = const Value.absent(),
    required int createdAt,
    required int updatedAt,
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        bookId = Value(bookId),
        pageNumber = Value(pageNumber),
        kind = Value(kind),
        colorHex = Value(colorHex),
        strokeWidth = Value(strokeWidth),
        geometryJson = Value(geometryJson),
        boundsMinX = Value(boundsMinX),
        boundsMinY = Value(boundsMinY),
        boundsMaxX = Value(boundsMaxX),
        boundsMaxY = Value(boundsMaxY),
        createdAt = Value(createdAt),
        updatedAt = Value(updatedAt);
  static Insertable<Annotation> custom({
    Expression<String>? id,
    Expression<String>? bookId,
    Expression<int>? pageNumber,
    Expression<String>? kind,
    Expression<String>? colorHex,
    Expression<double>? strokeWidth,
    Expression<double>? opacity,
    Expression<String>? geometryJson,
    Expression<double>? boundsMinX,
    Expression<double>? boundsMinY,
    Expression<double>? boundsMaxX,
    Expression<double>? boundsMaxY,
    Expression<String>? extractedText,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (bookId != null) 'book_id': bookId,
      if (pageNumber != null) 'page_number': pageNumber,
      if (kind != null) 'kind': kind,
      if (colorHex != null) 'color_hex': colorHex,
      if (strokeWidth != null) 'stroke_width': strokeWidth,
      if (opacity != null) 'opacity': opacity,
      if (geometryJson != null) 'geometry_json': geometryJson,
      if (boundsMinX != null) 'bounds_min_x': boundsMinX,
      if (boundsMinY != null) 'bounds_min_y': boundsMinY,
      if (boundsMaxX != null) 'bounds_max_x': boundsMaxX,
      if (boundsMaxY != null) 'bounds_max_y': boundsMaxY,
      if (extractedText != null) 'extracted_text': extractedText,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AnnotationsCompanion copyWith(
      {Value<String>? id,
      Value<String>? bookId,
      Value<int>? pageNumber,
      Value<String>? kind,
      Value<String>? colorHex,
      Value<double>? strokeWidth,
      Value<double>? opacity,
      Value<String>? geometryJson,
      Value<double>? boundsMinX,
      Value<double>? boundsMinY,
      Value<double>? boundsMaxX,
      Value<double>? boundsMaxY,
      Value<String?>? extractedText,
      Value<int>? createdAt,
      Value<int>? updatedAt,
      Value<int?>? deletedAt,
      Value<int>? rowid}) {
    return AnnotationsCompanion(
      id: id ?? this.id,
      bookId: bookId ?? this.bookId,
      pageNumber: pageNumber ?? this.pageNumber,
      kind: kind ?? this.kind,
      colorHex: colorHex ?? this.colorHex,
      strokeWidth: strokeWidth ?? this.strokeWidth,
      opacity: opacity ?? this.opacity,
      geometryJson: geometryJson ?? this.geometryJson,
      boundsMinX: boundsMinX ?? this.boundsMinX,
      boundsMinY: boundsMinY ?? this.boundsMinY,
      boundsMaxX: boundsMaxX ?? this.boundsMaxX,
      boundsMaxY: boundsMaxY ?? this.boundsMaxY,
      extractedText: extractedText ?? this.extractedText,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (bookId.present) {
      map['book_id'] = Variable<String>(bookId.value);
    }
    if (pageNumber.present) {
      map['page_number'] = Variable<int>(pageNumber.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (colorHex.present) {
      map['color_hex'] = Variable<String>(colorHex.value);
    }
    if (strokeWidth.present) {
      map['stroke_width'] = Variable<double>(strokeWidth.value);
    }
    if (opacity.present) {
      map['opacity'] = Variable<double>(opacity.value);
    }
    if (geometryJson.present) {
      map['geometry_json'] = Variable<String>(geometryJson.value);
    }
    if (boundsMinX.present) {
      map['bounds_min_x'] = Variable<double>(boundsMinX.value);
    }
    if (boundsMinY.present) {
      map['bounds_min_y'] = Variable<double>(boundsMinY.value);
    }
    if (boundsMaxX.present) {
      map['bounds_max_x'] = Variable<double>(boundsMaxX.value);
    }
    if (boundsMaxY.present) {
      map['bounds_max_y'] = Variable<double>(boundsMaxY.value);
    }
    if (extractedText.present) {
      map['extracted_text'] = Variable<String>(extractedText.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AnnotationsCompanion(')
          ..write('id: $id, ')
          ..write('bookId: $bookId, ')
          ..write('pageNumber: $pageNumber, ')
          ..write('kind: $kind, ')
          ..write('colorHex: $colorHex, ')
          ..write('strokeWidth: $strokeWidth, ')
          ..write('opacity: $opacity, ')
          ..write('geometryJson: $geometryJson, ')
          ..write('boundsMinX: $boundsMinX, ')
          ..write('boundsMinY: $boundsMinY, ')
          ..write('boundsMaxX: $boundsMaxX, ')
          ..write('boundsMaxY: $boundsMaxY, ')
          ..write('extractedText: $extractedText, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $StickyNotesTable extends StickyNotes
    with TableInfo<$StickyNotesTable, StickyNote> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StickyNotesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _bookIdMeta = const VerificationMeta('bookId');
  @override
  late final GeneratedColumn<String> bookId = GeneratedColumn<String>(
      'book_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES books (id) ON DELETE CASCADE'));
  static const VerificationMeta _pageNumberMeta =
      const VerificationMeta('pageNumber');
  @override
  late final GeneratedColumn<int> pageNumber = GeneratedColumn<int>(
      'page_number', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _anchorAnnotationIdMeta =
      const VerificationMeta('anchorAnnotationId');
  @override
  late final GeneratedColumn<String> anchorAnnotationId =
      GeneratedColumn<String>('anchor_annotation_id', aliasedName, true,
          type: DriftSqlType.string,
          requiredDuringInsert: false,
          defaultConstraints: GeneratedColumn.constraintIsAlways(
              'REFERENCES annotations (id) ON DELETE SET NULL'));
  static const VerificationMeta _relXMeta = const VerificationMeta('relX');
  @override
  late final GeneratedColumn<double> relX = GeneratedColumn<double>(
      'rel_x', aliasedName, false,
      type: DriftSqlType.double, requiredDuringInsert: true);
  static const VerificationMeta _relYMeta = const VerificationMeta('relY');
  @override
  late final GeneratedColumn<double> relY = GeneratedColumn<double>(
      'rel_y', aliasedName, false,
      type: DriftSqlType.double, requiredDuringInsert: true);
  static const VerificationMeta _colorHexMeta =
      const VerificationMeta('colorHex');
  @override
  late final GeneratedColumn<String> colorHex = GeneratedColumn<String>(
      'color_hex', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _contentMeta =
      const VerificationMeta('content');
  @override
  late final GeneratedColumn<String> content = GeneratedColumn<String>(
      'content', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
      'created_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _deletedAtMeta =
      const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
      'deleted_at', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        bookId,
        pageNumber,
        anchorAnnotationId,
        relX,
        relY,
        colorHex,
        content,
        createdAt,
        updatedAt,
        deletedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sticky_notes';
  @override
  VerificationContext validateIntegrity(Insertable<StickyNote> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('book_id')) {
      context.handle(_bookIdMeta,
          bookId.isAcceptableOrUnknown(data['book_id']!, _bookIdMeta));
    } else if (isInserting) {
      context.missing(_bookIdMeta);
    }
    if (data.containsKey('page_number')) {
      context.handle(
          _pageNumberMeta,
          pageNumber.isAcceptableOrUnknown(
              data['page_number']!, _pageNumberMeta));
    } else if (isInserting) {
      context.missing(_pageNumberMeta);
    }
    if (data.containsKey('anchor_annotation_id')) {
      context.handle(
          _anchorAnnotationIdMeta,
          anchorAnnotationId.isAcceptableOrUnknown(
              data['anchor_annotation_id']!, _anchorAnnotationIdMeta));
    }
    if (data.containsKey('rel_x')) {
      context.handle(
          _relXMeta, relX.isAcceptableOrUnknown(data['rel_x']!, _relXMeta));
    } else if (isInserting) {
      context.missing(_relXMeta);
    }
    if (data.containsKey('rel_y')) {
      context.handle(
          _relYMeta, relY.isAcceptableOrUnknown(data['rel_y']!, _relYMeta));
    } else if (isInserting) {
      context.missing(_relYMeta);
    }
    if (data.containsKey('color_hex')) {
      context.handle(_colorHexMeta,
          colorHex.isAcceptableOrUnknown(data['color_hex']!, _colorHexMeta));
    } else if (isInserting) {
      context.missing(_colorHexMeta);
    }
    if (data.containsKey('content')) {
      context.handle(_contentMeta,
          content.isAcceptableOrUnknown(data['content']!, _contentMeta));
    } else if (isInserting) {
      context.missing(_contentMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta,
          deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  StickyNote map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StickyNote(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      bookId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}book_id'])!,
      pageNumber: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}page_number'])!,
      anchorAnnotationId: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}anchor_annotation_id']),
      relX: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}rel_x'])!,
      relY: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}rel_y'])!,
      colorHex: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}color_hex'])!,
      content: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}content'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}created_at'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
      deletedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}deleted_at']),
    );
  }

  @override
  $StickyNotesTable createAlias(String alias) {
    return $StickyNotesTable(attachedDatabase, alias);
  }
}

class StickyNote extends DataClass implements Insertable<StickyNote> {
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
  const StickyNote(
      {required this.id,
      required this.bookId,
      required this.pageNumber,
      this.anchorAnnotationId,
      required this.relX,
      required this.relY,
      required this.colorHex,
      required this.content,
      required this.createdAt,
      required this.updatedAt,
      this.deletedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['book_id'] = Variable<String>(bookId);
    map['page_number'] = Variable<int>(pageNumber);
    if (!nullToAbsent || anchorAnnotationId != null) {
      map['anchor_annotation_id'] = Variable<String>(anchorAnnotationId);
    }
    map['rel_x'] = Variable<double>(relX);
    map['rel_y'] = Variable<double>(relY);
    map['color_hex'] = Variable<String>(colorHex);
    map['content'] = Variable<String>(content);
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    return map;
  }

  StickyNotesCompanion toCompanion(bool nullToAbsent) {
    return StickyNotesCompanion(
      id: Value(id),
      bookId: Value(bookId),
      pageNumber: Value(pageNumber),
      anchorAnnotationId: anchorAnnotationId == null && nullToAbsent
          ? const Value.absent()
          : Value(anchorAnnotationId),
      relX: Value(relX),
      relY: Value(relY),
      colorHex: Value(colorHex),
      content: Value(content),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
    );
  }

  factory StickyNote.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StickyNote(
      id: serializer.fromJson<String>(json['id']),
      bookId: serializer.fromJson<String>(json['bookId']),
      pageNumber: serializer.fromJson<int>(json['pageNumber']),
      anchorAnnotationId:
          serializer.fromJson<String?>(json['anchorAnnotationId']),
      relX: serializer.fromJson<double>(json['relX']),
      relY: serializer.fromJson<double>(json['relY']),
      colorHex: serializer.fromJson<String>(json['colorHex']),
      content: serializer.fromJson<String>(json['content']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'bookId': serializer.toJson<String>(bookId),
      'pageNumber': serializer.toJson<int>(pageNumber),
      'anchorAnnotationId': serializer.toJson<String?>(anchorAnnotationId),
      'relX': serializer.toJson<double>(relX),
      'relY': serializer.toJson<double>(relY),
      'colorHex': serializer.toJson<String>(colorHex),
      'content': serializer.toJson<String>(content),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'deletedAt': serializer.toJson<int?>(deletedAt),
    };
  }

  StickyNote copyWith(
          {String? id,
          String? bookId,
          int? pageNumber,
          Value<String?> anchorAnnotationId = const Value.absent(),
          double? relX,
          double? relY,
          String? colorHex,
          String? content,
          int? createdAt,
          int? updatedAt,
          Value<int?> deletedAt = const Value.absent()}) =>
      StickyNote(
        id: id ?? this.id,
        bookId: bookId ?? this.bookId,
        pageNumber: pageNumber ?? this.pageNumber,
        anchorAnnotationId: anchorAnnotationId.present
            ? anchorAnnotationId.value
            : this.anchorAnnotationId,
        relX: relX ?? this.relX,
        relY: relY ?? this.relY,
        colorHex: colorHex ?? this.colorHex,
        content: content ?? this.content,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
      );
  StickyNote copyWithCompanion(StickyNotesCompanion data) {
    return StickyNote(
      id: data.id.present ? data.id.value : this.id,
      bookId: data.bookId.present ? data.bookId.value : this.bookId,
      pageNumber:
          data.pageNumber.present ? data.pageNumber.value : this.pageNumber,
      anchorAnnotationId: data.anchorAnnotationId.present
          ? data.anchorAnnotationId.value
          : this.anchorAnnotationId,
      relX: data.relX.present ? data.relX.value : this.relX,
      relY: data.relY.present ? data.relY.value : this.relY,
      colorHex: data.colorHex.present ? data.colorHex.value : this.colorHex,
      content: data.content.present ? data.content.value : this.content,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StickyNote(')
          ..write('id: $id, ')
          ..write('bookId: $bookId, ')
          ..write('pageNumber: $pageNumber, ')
          ..write('anchorAnnotationId: $anchorAnnotationId, ')
          ..write('relX: $relX, ')
          ..write('relY: $relY, ')
          ..write('colorHex: $colorHex, ')
          ..write('content: $content, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, bookId, pageNumber, anchorAnnotationId,
      relX, relY, colorHex, content, createdAt, updatedAt, deletedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StickyNote &&
          other.id == this.id &&
          other.bookId == this.bookId &&
          other.pageNumber == this.pageNumber &&
          other.anchorAnnotationId == this.anchorAnnotationId &&
          other.relX == this.relX &&
          other.relY == this.relY &&
          other.colorHex == this.colorHex &&
          other.content == this.content &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt);
}

class StickyNotesCompanion extends UpdateCompanion<StickyNote> {
  final Value<String> id;
  final Value<String> bookId;
  final Value<int> pageNumber;
  final Value<String?> anchorAnnotationId;
  final Value<double> relX;
  final Value<double> relY;
  final Value<String> colorHex;
  final Value<String> content;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int?> deletedAt;
  final Value<int> rowid;
  const StickyNotesCompanion({
    this.id = const Value.absent(),
    this.bookId = const Value.absent(),
    this.pageNumber = const Value.absent(),
    this.anchorAnnotationId = const Value.absent(),
    this.relX = const Value.absent(),
    this.relY = const Value.absent(),
    this.colorHex = const Value.absent(),
    this.content = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  StickyNotesCompanion.insert({
    required String id,
    required String bookId,
    required int pageNumber,
    this.anchorAnnotationId = const Value.absent(),
    required double relX,
    required double relY,
    required String colorHex,
    required String content,
    required int createdAt,
    required int updatedAt,
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        bookId = Value(bookId),
        pageNumber = Value(pageNumber),
        relX = Value(relX),
        relY = Value(relY),
        colorHex = Value(colorHex),
        content = Value(content),
        createdAt = Value(createdAt),
        updatedAt = Value(updatedAt);
  static Insertable<StickyNote> custom({
    Expression<String>? id,
    Expression<String>? bookId,
    Expression<int>? pageNumber,
    Expression<String>? anchorAnnotationId,
    Expression<double>? relX,
    Expression<double>? relY,
    Expression<String>? colorHex,
    Expression<String>? content,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (bookId != null) 'book_id': bookId,
      if (pageNumber != null) 'page_number': pageNumber,
      if (anchorAnnotationId != null)
        'anchor_annotation_id': anchorAnnotationId,
      if (relX != null) 'rel_x': relX,
      if (relY != null) 'rel_y': relY,
      if (colorHex != null) 'color_hex': colorHex,
      if (content != null) 'content': content,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  StickyNotesCompanion copyWith(
      {Value<String>? id,
      Value<String>? bookId,
      Value<int>? pageNumber,
      Value<String?>? anchorAnnotationId,
      Value<double>? relX,
      Value<double>? relY,
      Value<String>? colorHex,
      Value<String>? content,
      Value<int>? createdAt,
      Value<int>? updatedAt,
      Value<int?>? deletedAt,
      Value<int>? rowid}) {
    return StickyNotesCompanion(
      id: id ?? this.id,
      bookId: bookId ?? this.bookId,
      pageNumber: pageNumber ?? this.pageNumber,
      anchorAnnotationId: anchorAnnotationId ?? this.anchorAnnotationId,
      relX: relX ?? this.relX,
      relY: relY ?? this.relY,
      colorHex: colorHex ?? this.colorHex,
      content: content ?? this.content,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (bookId.present) {
      map['book_id'] = Variable<String>(bookId.value);
    }
    if (pageNumber.present) {
      map['page_number'] = Variable<int>(pageNumber.value);
    }
    if (anchorAnnotationId.present) {
      map['anchor_annotation_id'] = Variable<String>(anchorAnnotationId.value);
    }
    if (relX.present) {
      map['rel_x'] = Variable<double>(relX.value);
    }
    if (relY.present) {
      map['rel_y'] = Variable<double>(relY.value);
    }
    if (colorHex.present) {
      map['color_hex'] = Variable<String>(colorHex.value);
    }
    if (content.present) {
      map['content'] = Variable<String>(content.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StickyNotesCompanion(')
          ..write('id: $id, ')
          ..write('bookId: $bookId, ')
          ..write('pageNumber: $pageNumber, ')
          ..write('anchorAnnotationId: $anchorAnnotationId, ')
          ..write('relX: $relX, ')
          ..write('relY: $relY, ')
          ..write('colorHex: $colorHex, ')
          ..write('content: $content, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BookmarksTable extends Bookmarks
    with TableInfo<$BookmarksTable, Bookmark> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BookmarksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _bookIdMeta = const VerificationMeta('bookId');
  @override
  late final GeneratedColumn<String> bookId = GeneratedColumn<String>(
      'book_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES books (id) ON DELETE CASCADE'));
  static const VerificationMeta _pageNumberMeta =
      const VerificationMeta('pageNumber');
  @override
  late final GeneratedColumn<int> pageNumber = GeneratedColumn<int>(
      'page_number', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _labelMeta = const VerificationMeta('label');
  @override
  late final GeneratedColumn<String> label = GeneratedColumn<String>(
      'label', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
      'note', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
      'created_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _deletedAtMeta =
      const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
      'deleted_at', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns =>
      [id, bookId, pageNumber, label, note, createdAt, updatedAt, deletedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'bookmarks';
  @override
  VerificationContext validateIntegrity(Insertable<Bookmark> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('book_id')) {
      context.handle(_bookIdMeta,
          bookId.isAcceptableOrUnknown(data['book_id']!, _bookIdMeta));
    } else if (isInserting) {
      context.missing(_bookIdMeta);
    }
    if (data.containsKey('page_number')) {
      context.handle(
          _pageNumberMeta,
          pageNumber.isAcceptableOrUnknown(
              data['page_number']!, _pageNumberMeta));
    } else if (isInserting) {
      context.missing(_pageNumberMeta);
    }
    if (data.containsKey('label')) {
      context.handle(
          _labelMeta, label.isAcceptableOrUnknown(data['label']!, _labelMeta));
    } else if (isInserting) {
      context.missing(_labelMeta);
    }
    if (data.containsKey('note')) {
      context.handle(
          _noteMeta, note.isAcceptableOrUnknown(data['note']!, _noteMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta,
          deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Bookmark map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Bookmark(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      bookId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}book_id'])!,
      pageNumber: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}page_number'])!,
      label: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}label'])!,
      note: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}note']),
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}created_at'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
      deletedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}deleted_at']),
    );
  }

  @override
  $BookmarksTable createAlias(String alias) {
    return $BookmarksTable(attachedDatabase, alias);
  }
}

class Bookmark extends DataClass implements Insertable<Bookmark> {
  final String id;
  final String bookId;
  final int pageNumber;
  final String label;
  final String? note;
  final int createdAt;
  final int updatedAt;
  final int? deletedAt;
  const Bookmark(
      {required this.id,
      required this.bookId,
      required this.pageNumber,
      required this.label,
      this.note,
      required this.createdAt,
      required this.updatedAt,
      this.deletedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['book_id'] = Variable<String>(bookId);
    map['page_number'] = Variable<int>(pageNumber);
    map['label'] = Variable<String>(label);
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    return map;
  }

  BookmarksCompanion toCompanion(bool nullToAbsent) {
    return BookmarksCompanion(
      id: Value(id),
      bookId: Value(bookId),
      pageNumber: Value(pageNumber),
      label: Value(label),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
    );
  }

  factory Bookmark.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Bookmark(
      id: serializer.fromJson<String>(json['id']),
      bookId: serializer.fromJson<String>(json['bookId']),
      pageNumber: serializer.fromJson<int>(json['pageNumber']),
      label: serializer.fromJson<String>(json['label']),
      note: serializer.fromJson<String?>(json['note']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'bookId': serializer.toJson<String>(bookId),
      'pageNumber': serializer.toJson<int>(pageNumber),
      'label': serializer.toJson<String>(label),
      'note': serializer.toJson<String?>(note),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'deletedAt': serializer.toJson<int?>(deletedAt),
    };
  }

  Bookmark copyWith(
          {String? id,
          String? bookId,
          int? pageNumber,
          String? label,
          Value<String?> note = const Value.absent(),
          int? createdAt,
          int? updatedAt,
          Value<int?> deletedAt = const Value.absent()}) =>
      Bookmark(
        id: id ?? this.id,
        bookId: bookId ?? this.bookId,
        pageNumber: pageNumber ?? this.pageNumber,
        label: label ?? this.label,
        note: note.present ? note.value : this.note,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
      );
  Bookmark copyWithCompanion(BookmarksCompanion data) {
    return Bookmark(
      id: data.id.present ? data.id.value : this.id,
      bookId: data.bookId.present ? data.bookId.value : this.bookId,
      pageNumber:
          data.pageNumber.present ? data.pageNumber.value : this.pageNumber,
      label: data.label.present ? data.label.value : this.label,
      note: data.note.present ? data.note.value : this.note,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Bookmark(')
          ..write('id: $id, ')
          ..write('bookId: $bookId, ')
          ..write('pageNumber: $pageNumber, ')
          ..write('label: $label, ')
          ..write('note: $note, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id, bookId, pageNumber, label, note, createdAt, updatedAt, deletedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Bookmark &&
          other.id == this.id &&
          other.bookId == this.bookId &&
          other.pageNumber == this.pageNumber &&
          other.label == this.label &&
          other.note == this.note &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt);
}

class BookmarksCompanion extends UpdateCompanion<Bookmark> {
  final Value<String> id;
  final Value<String> bookId;
  final Value<int> pageNumber;
  final Value<String> label;
  final Value<String?> note;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int?> deletedAt;
  final Value<int> rowid;
  const BookmarksCompanion({
    this.id = const Value.absent(),
    this.bookId = const Value.absent(),
    this.pageNumber = const Value.absent(),
    this.label = const Value.absent(),
    this.note = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BookmarksCompanion.insert({
    required String id,
    required String bookId,
    required int pageNumber,
    required String label,
    this.note = const Value.absent(),
    required int createdAt,
    required int updatedAt,
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        bookId = Value(bookId),
        pageNumber = Value(pageNumber),
        label = Value(label),
        createdAt = Value(createdAt),
        updatedAt = Value(updatedAt);
  static Insertable<Bookmark> custom({
    Expression<String>? id,
    Expression<String>? bookId,
    Expression<int>? pageNumber,
    Expression<String>? label,
    Expression<String>? note,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (bookId != null) 'book_id': bookId,
      if (pageNumber != null) 'page_number': pageNumber,
      if (label != null) 'label': label,
      if (note != null) 'note': note,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BookmarksCompanion copyWith(
      {Value<String>? id,
      Value<String>? bookId,
      Value<int>? pageNumber,
      Value<String>? label,
      Value<String?>? note,
      Value<int>? createdAt,
      Value<int>? updatedAt,
      Value<int?>? deletedAt,
      Value<int>? rowid}) {
    return BookmarksCompanion(
      id: id ?? this.id,
      bookId: bookId ?? this.bookId,
      pageNumber: pageNumber ?? this.pageNumber,
      label: label ?? this.label,
      note: note ?? this.note,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (bookId.present) {
      map['book_id'] = Variable<String>(bookId.value);
    }
    if (pageNumber.present) {
      map['page_number'] = Variable<int>(pageNumber.value);
    }
    if (label.present) {
      map['label'] = Variable<String>(label.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BookmarksCompanion(')
          ..write('id: $id, ')
          ..write('bookId: $bookId, ')
          ..write('pageNumber: $pageNumber, ')
          ..write('label: $label, ')
          ..write('note: $note, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DocumentChunksTable extends DocumentChunks
    with TableInfo<$DocumentChunksTable, DocumentChunk> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DocumentChunksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _bookIdMeta = const VerificationMeta('bookId');
  @override
  late final GeneratedColumn<String> bookId = GeneratedColumn<String>(
      'book_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES books (id) ON DELETE CASCADE'));
  static const VerificationMeta _pageNumberMeta =
      const VerificationMeta('pageNumber');
  @override
  late final GeneratedColumn<int> pageNumber = GeneratedColumn<int>(
      'page_number', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _chapterTitleMeta =
      const VerificationMeta('chapterTitle');
  @override
  late final GeneratedColumn<String> chapterTitle = GeneratedColumn<String>(
      'chapter_title', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _chunkIndexMeta =
      const VerificationMeta('chunkIndex');
  @override
  late final GeneratedColumn<int> chunkIndex = GeneratedColumn<int>(
      'chunk_index', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _contentMeta =
      const VerificationMeta('content');
  @override
  late final GeneratedColumn<String> content = GeneratedColumn<String>(
      'content', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _embeddingBlobMeta =
      const VerificationMeta('embeddingBlob');
  @override
  late final GeneratedColumn<Uint8List> embeddingBlob =
      GeneratedColumn<Uint8List>('embedding_blob', aliasedName, true,
          type: DriftSqlType.blob, requiredDuringInsert: false);
  static const VerificationMeta _embeddingModelMeta =
      const VerificationMeta('embeddingModel');
  @override
  late final GeneratedColumn<String> embeddingModel = GeneratedColumn<String>(
      'embedding_model', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
      'created_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        bookId,
        pageNumber,
        chapterTitle,
        chunkIndex,
        content,
        embeddingBlob,
        embeddingModel,
        createdAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'document_chunks';
  @override
  VerificationContext validateIntegrity(Insertable<DocumentChunk> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('book_id')) {
      context.handle(_bookIdMeta,
          bookId.isAcceptableOrUnknown(data['book_id']!, _bookIdMeta));
    } else if (isInserting) {
      context.missing(_bookIdMeta);
    }
    if (data.containsKey('page_number')) {
      context.handle(
          _pageNumberMeta,
          pageNumber.isAcceptableOrUnknown(
              data['page_number']!, _pageNumberMeta));
    } else if (isInserting) {
      context.missing(_pageNumberMeta);
    }
    if (data.containsKey('chapter_title')) {
      context.handle(
          _chapterTitleMeta,
          chapterTitle.isAcceptableOrUnknown(
              data['chapter_title']!, _chapterTitleMeta));
    }
    if (data.containsKey('chunk_index')) {
      context.handle(
          _chunkIndexMeta,
          chunkIndex.isAcceptableOrUnknown(
              data['chunk_index']!, _chunkIndexMeta));
    } else if (isInserting) {
      context.missing(_chunkIndexMeta);
    }
    if (data.containsKey('content')) {
      context.handle(_contentMeta,
          content.isAcceptableOrUnknown(data['content']!, _contentMeta));
    } else if (isInserting) {
      context.missing(_contentMeta);
    }
    if (data.containsKey('embedding_blob')) {
      context.handle(
          _embeddingBlobMeta,
          embeddingBlob.isAcceptableOrUnknown(
              data['embedding_blob']!, _embeddingBlobMeta));
    }
    if (data.containsKey('embedding_model')) {
      context.handle(
          _embeddingModelMeta,
          embeddingModel.isAcceptableOrUnknown(
              data['embedding_model']!, _embeddingModelMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DocumentChunk map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DocumentChunk(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      bookId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}book_id'])!,
      pageNumber: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}page_number'])!,
      chapterTitle: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}chapter_title']),
      chunkIndex: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}chunk_index'])!,
      content: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}content'])!,
      embeddingBlob: attachedDatabase.typeMapping
          .read(DriftSqlType.blob, data['${effectivePrefix}embedding_blob']),
      embeddingModel: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}embedding_model']),
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}created_at'])!,
    );
  }

  @override
  $DocumentChunksTable createAlias(String alias) {
    return $DocumentChunksTable(attachedDatabase, alias);
  }
}

class DocumentChunk extends DataClass implements Insertable<DocumentChunk> {
  final int id;
  final String bookId;
  final int pageNumber;
  final String? chapterTitle;
  final int chunkIndex;
  final String content;
  final Uint8List? embeddingBlob;
  final String? embeddingModel;
  final int createdAt;
  const DocumentChunk(
      {required this.id,
      required this.bookId,
      required this.pageNumber,
      this.chapterTitle,
      required this.chunkIndex,
      required this.content,
      this.embeddingBlob,
      this.embeddingModel,
      required this.createdAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['book_id'] = Variable<String>(bookId);
    map['page_number'] = Variable<int>(pageNumber);
    if (!nullToAbsent || chapterTitle != null) {
      map['chapter_title'] = Variable<String>(chapterTitle);
    }
    map['chunk_index'] = Variable<int>(chunkIndex);
    map['content'] = Variable<String>(content);
    if (!nullToAbsent || embeddingBlob != null) {
      map['embedding_blob'] = Variable<Uint8List>(embeddingBlob);
    }
    if (!nullToAbsent || embeddingModel != null) {
      map['embedding_model'] = Variable<String>(embeddingModel);
    }
    map['created_at'] = Variable<int>(createdAt);
    return map;
  }

  DocumentChunksCompanion toCompanion(bool nullToAbsent) {
    return DocumentChunksCompanion(
      id: Value(id),
      bookId: Value(bookId),
      pageNumber: Value(pageNumber),
      chapterTitle: chapterTitle == null && nullToAbsent
          ? const Value.absent()
          : Value(chapterTitle),
      chunkIndex: Value(chunkIndex),
      content: Value(content),
      embeddingBlob: embeddingBlob == null && nullToAbsent
          ? const Value.absent()
          : Value(embeddingBlob),
      embeddingModel: embeddingModel == null && nullToAbsent
          ? const Value.absent()
          : Value(embeddingModel),
      createdAt: Value(createdAt),
    );
  }

  factory DocumentChunk.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DocumentChunk(
      id: serializer.fromJson<int>(json['id']),
      bookId: serializer.fromJson<String>(json['bookId']),
      pageNumber: serializer.fromJson<int>(json['pageNumber']),
      chapterTitle: serializer.fromJson<String?>(json['chapterTitle']),
      chunkIndex: serializer.fromJson<int>(json['chunkIndex']),
      content: serializer.fromJson<String>(json['content']),
      embeddingBlob: serializer.fromJson<Uint8List?>(json['embeddingBlob']),
      embeddingModel: serializer.fromJson<String?>(json['embeddingModel']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'bookId': serializer.toJson<String>(bookId),
      'pageNumber': serializer.toJson<int>(pageNumber),
      'chapterTitle': serializer.toJson<String?>(chapterTitle),
      'chunkIndex': serializer.toJson<int>(chunkIndex),
      'content': serializer.toJson<String>(content),
      'embeddingBlob': serializer.toJson<Uint8List?>(embeddingBlob),
      'embeddingModel': serializer.toJson<String?>(embeddingModel),
      'createdAt': serializer.toJson<int>(createdAt),
    };
  }

  DocumentChunk copyWith(
          {int? id,
          String? bookId,
          int? pageNumber,
          Value<String?> chapterTitle = const Value.absent(),
          int? chunkIndex,
          String? content,
          Value<Uint8List?> embeddingBlob = const Value.absent(),
          Value<String?> embeddingModel = const Value.absent(),
          int? createdAt}) =>
      DocumentChunk(
        id: id ?? this.id,
        bookId: bookId ?? this.bookId,
        pageNumber: pageNumber ?? this.pageNumber,
        chapterTitle:
            chapterTitle.present ? chapterTitle.value : this.chapterTitle,
        chunkIndex: chunkIndex ?? this.chunkIndex,
        content: content ?? this.content,
        embeddingBlob:
            embeddingBlob.present ? embeddingBlob.value : this.embeddingBlob,
        embeddingModel:
            embeddingModel.present ? embeddingModel.value : this.embeddingModel,
        createdAt: createdAt ?? this.createdAt,
      );
  DocumentChunk copyWithCompanion(DocumentChunksCompanion data) {
    return DocumentChunk(
      id: data.id.present ? data.id.value : this.id,
      bookId: data.bookId.present ? data.bookId.value : this.bookId,
      pageNumber:
          data.pageNumber.present ? data.pageNumber.value : this.pageNumber,
      chapterTitle: data.chapterTitle.present
          ? data.chapterTitle.value
          : this.chapterTitle,
      chunkIndex:
          data.chunkIndex.present ? data.chunkIndex.value : this.chunkIndex,
      content: data.content.present ? data.content.value : this.content,
      embeddingBlob: data.embeddingBlob.present
          ? data.embeddingBlob.value
          : this.embeddingBlob,
      embeddingModel: data.embeddingModel.present
          ? data.embeddingModel.value
          : this.embeddingModel,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DocumentChunk(')
          ..write('id: $id, ')
          ..write('bookId: $bookId, ')
          ..write('pageNumber: $pageNumber, ')
          ..write('chapterTitle: $chapterTitle, ')
          ..write('chunkIndex: $chunkIndex, ')
          ..write('content: $content, ')
          ..write('embeddingBlob: $embeddingBlob, ')
          ..write('embeddingModel: $embeddingModel, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      bookId,
      pageNumber,
      chapterTitle,
      chunkIndex,
      content,
      $driftBlobEquality.hash(embeddingBlob),
      embeddingModel,
      createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DocumentChunk &&
          other.id == this.id &&
          other.bookId == this.bookId &&
          other.pageNumber == this.pageNumber &&
          other.chapterTitle == this.chapterTitle &&
          other.chunkIndex == this.chunkIndex &&
          other.content == this.content &&
          $driftBlobEquality.equals(other.embeddingBlob, this.embeddingBlob) &&
          other.embeddingModel == this.embeddingModel &&
          other.createdAt == this.createdAt);
}

class DocumentChunksCompanion extends UpdateCompanion<DocumentChunk> {
  final Value<int> id;
  final Value<String> bookId;
  final Value<int> pageNumber;
  final Value<String?> chapterTitle;
  final Value<int> chunkIndex;
  final Value<String> content;
  final Value<Uint8List?> embeddingBlob;
  final Value<String?> embeddingModel;
  final Value<int> createdAt;
  const DocumentChunksCompanion({
    this.id = const Value.absent(),
    this.bookId = const Value.absent(),
    this.pageNumber = const Value.absent(),
    this.chapterTitle = const Value.absent(),
    this.chunkIndex = const Value.absent(),
    this.content = const Value.absent(),
    this.embeddingBlob = const Value.absent(),
    this.embeddingModel = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  DocumentChunksCompanion.insert({
    this.id = const Value.absent(),
    required String bookId,
    required int pageNumber,
    this.chapterTitle = const Value.absent(),
    required int chunkIndex,
    required String content,
    this.embeddingBlob = const Value.absent(),
    this.embeddingModel = const Value.absent(),
    required int createdAt,
  })  : bookId = Value(bookId),
        pageNumber = Value(pageNumber),
        chunkIndex = Value(chunkIndex),
        content = Value(content),
        createdAt = Value(createdAt);
  static Insertable<DocumentChunk> custom({
    Expression<int>? id,
    Expression<String>? bookId,
    Expression<int>? pageNumber,
    Expression<String>? chapterTitle,
    Expression<int>? chunkIndex,
    Expression<String>? content,
    Expression<Uint8List>? embeddingBlob,
    Expression<String>? embeddingModel,
    Expression<int>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (bookId != null) 'book_id': bookId,
      if (pageNumber != null) 'page_number': pageNumber,
      if (chapterTitle != null) 'chapter_title': chapterTitle,
      if (chunkIndex != null) 'chunk_index': chunkIndex,
      if (content != null) 'content': content,
      if (embeddingBlob != null) 'embedding_blob': embeddingBlob,
      if (embeddingModel != null) 'embedding_model': embeddingModel,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  DocumentChunksCompanion copyWith(
      {Value<int>? id,
      Value<String>? bookId,
      Value<int>? pageNumber,
      Value<String?>? chapterTitle,
      Value<int>? chunkIndex,
      Value<String>? content,
      Value<Uint8List?>? embeddingBlob,
      Value<String?>? embeddingModel,
      Value<int>? createdAt}) {
    return DocumentChunksCompanion(
      id: id ?? this.id,
      bookId: bookId ?? this.bookId,
      pageNumber: pageNumber ?? this.pageNumber,
      chapterTitle: chapterTitle ?? this.chapterTitle,
      chunkIndex: chunkIndex ?? this.chunkIndex,
      content: content ?? this.content,
      embeddingBlob: embeddingBlob ?? this.embeddingBlob,
      embeddingModel: embeddingModel ?? this.embeddingModel,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (bookId.present) {
      map['book_id'] = Variable<String>(bookId.value);
    }
    if (pageNumber.present) {
      map['page_number'] = Variable<int>(pageNumber.value);
    }
    if (chapterTitle.present) {
      map['chapter_title'] = Variable<String>(chapterTitle.value);
    }
    if (chunkIndex.present) {
      map['chunk_index'] = Variable<int>(chunkIndex.value);
    }
    if (content.present) {
      map['content'] = Variable<String>(content.value);
    }
    if (embeddingBlob.present) {
      map['embedding_blob'] = Variable<Uint8List>(embeddingBlob.value);
    }
    if (embeddingModel.present) {
      map['embedding_model'] = Variable<String>(embeddingModel.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DocumentChunksCompanion(')
          ..write('id: $id, ')
          ..write('bookId: $bookId, ')
          ..write('pageNumber: $pageNumber, ')
          ..write('chapterTitle: $chapterTitle, ')
          ..write('chunkIndex: $chunkIndex, ')
          ..write('content: $content, ')
          ..write('embeddingBlob: $embeddingBlob, ')
          ..write('embeddingModel: $embeddingModel, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $BookTagsTable extends BookTags with TableInfo<$BookTagsTable, BookTag> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BookTagsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _bookIdMeta = const VerificationMeta('bookId');
  @override
  late final GeneratedColumn<String> bookId = GeneratedColumn<String>(
      'book_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES books (id) ON DELETE CASCADE'));
  static const VerificationMeta _tagMeta = const VerificationMeta('tag');
  @override
  late final GeneratedColumn<String> tag = GeneratedColumn<String>(
      'tag', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
      'source', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [bookId, tag, source];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'book_tags';
  @override
  VerificationContext validateIntegrity(Insertable<BookTag> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('book_id')) {
      context.handle(_bookIdMeta,
          bookId.isAcceptableOrUnknown(data['book_id']!, _bookIdMeta));
    } else if (isInserting) {
      context.missing(_bookIdMeta);
    }
    if (data.containsKey('tag')) {
      context.handle(
          _tagMeta, tag.isAcceptableOrUnknown(data['tag']!, _tagMeta));
    } else if (isInserting) {
      context.missing(_tagMeta);
    }
    if (data.containsKey('source')) {
      context.handle(_sourceMeta,
          source.isAcceptableOrUnknown(data['source']!, _sourceMeta));
    } else if (isInserting) {
      context.missing(_sourceMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {bookId, tag};
  @override
  BookTag map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BookTag(
      bookId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}book_id'])!,
      tag: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}tag'])!,
      source: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}source'])!,
    );
  }

  @override
  $BookTagsTable createAlias(String alias) {
    return $BookTagsTable(attachedDatabase, alias);
  }
}

class BookTag extends DataClass implements Insertable<BookTag> {
  final String bookId;
  final String tag;
  final String source;
  const BookTag(
      {required this.bookId, required this.tag, required this.source});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['book_id'] = Variable<String>(bookId);
    map['tag'] = Variable<String>(tag);
    map['source'] = Variable<String>(source);
    return map;
  }

  BookTagsCompanion toCompanion(bool nullToAbsent) {
    return BookTagsCompanion(
      bookId: Value(bookId),
      tag: Value(tag),
      source: Value(source),
    );
  }

  factory BookTag.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BookTag(
      bookId: serializer.fromJson<String>(json['bookId']),
      tag: serializer.fromJson<String>(json['tag']),
      source: serializer.fromJson<String>(json['source']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'bookId': serializer.toJson<String>(bookId),
      'tag': serializer.toJson<String>(tag),
      'source': serializer.toJson<String>(source),
    };
  }

  BookTag copyWith({String? bookId, String? tag, String? source}) => BookTag(
        bookId: bookId ?? this.bookId,
        tag: tag ?? this.tag,
        source: source ?? this.source,
      );
  BookTag copyWithCompanion(BookTagsCompanion data) {
    return BookTag(
      bookId: data.bookId.present ? data.bookId.value : this.bookId,
      tag: data.tag.present ? data.tag.value : this.tag,
      source: data.source.present ? data.source.value : this.source,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BookTag(')
          ..write('bookId: $bookId, ')
          ..write('tag: $tag, ')
          ..write('source: $source')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(bookId, tag, source);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BookTag &&
          other.bookId == this.bookId &&
          other.tag == this.tag &&
          other.source == this.source);
}

class BookTagsCompanion extends UpdateCompanion<BookTag> {
  final Value<String> bookId;
  final Value<String> tag;
  final Value<String> source;
  final Value<int> rowid;
  const BookTagsCompanion({
    this.bookId = const Value.absent(),
    this.tag = const Value.absent(),
    this.source = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BookTagsCompanion.insert({
    required String bookId,
    required String tag,
    required String source,
    this.rowid = const Value.absent(),
  })  : bookId = Value(bookId),
        tag = Value(tag),
        source = Value(source);
  static Insertable<BookTag> custom({
    Expression<String>? bookId,
    Expression<String>? tag,
    Expression<String>? source,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (bookId != null) 'book_id': bookId,
      if (tag != null) 'tag': tag,
      if (source != null) 'source': source,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BookTagsCompanion copyWith(
      {Value<String>? bookId,
      Value<String>? tag,
      Value<String>? source,
      Value<int>? rowid}) {
    return BookTagsCompanion(
      bookId: bookId ?? this.bookId,
      tag: tag ?? this.tag,
      source: source ?? this.source,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (bookId.present) {
      map['book_id'] = Variable<String>(bookId.value);
    }
    if (tag.present) {
      map['tag'] = Variable<String>(tag.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BookTagsCompanion(')
          ..write('bookId: $bookId, ')
          ..write('tag: $tag, ')
          ..write('source: $source, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TtsAudioCachesTable extends TtsAudioCaches
    with TableInfo<$TtsAudioCachesTable, TtsAudioCache> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TtsAudioCachesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _cacheKeyMeta =
      const VerificationMeta('cacheKey');
  @override
  late final GeneratedColumn<String> cacheKey = GeneratedColumn<String>(
      'cache_key', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _bookIdMeta = const VerificationMeta('bookId');
  @override
  late final GeneratedColumn<String> bookId = GeneratedColumn<String>(
      'book_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES books (id) ON DELETE CASCADE'));
  static const VerificationMeta _pageNumberMeta =
      const VerificationMeta('pageNumber');
  @override
  late final GeneratedColumn<int> pageNumber = GeneratedColumn<int>(
      'page_number', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _voiceProfileIdMeta =
      const VerificationMeta('voiceProfileId');
  @override
  late final GeneratedColumn<String> voiceProfileId = GeneratedColumn<String>(
      'voice_profile_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _localAudioPathMeta =
      const VerificationMeta('localAudioPath');
  @override
  late final GeneratedColumn<String> localAudioPath = GeneratedColumn<String>(
      'local_audio_path', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _durationMsMeta =
      const VerificationMeta('durationMs');
  @override
  late final GeneratedColumn<int> durationMs = GeneratedColumn<int>(
      'duration_ms', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _lastAccessedAtMeta =
      const VerificationMeta('lastAccessedAt');
  @override
  late final GeneratedColumn<int> lastAccessedAt = GeneratedColumn<int>(
      'last_accessed_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [
        cacheKey,
        bookId,
        pageNumber,
        voiceProfileId,
        localAudioPath,
        durationMs,
        lastAccessedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'tts_audio_caches';
  @override
  VerificationContext validateIntegrity(Insertable<TtsAudioCache> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('cache_key')) {
      context.handle(_cacheKeyMeta,
          cacheKey.isAcceptableOrUnknown(data['cache_key']!, _cacheKeyMeta));
    } else if (isInserting) {
      context.missing(_cacheKeyMeta);
    }
    if (data.containsKey('book_id')) {
      context.handle(_bookIdMeta,
          bookId.isAcceptableOrUnknown(data['book_id']!, _bookIdMeta));
    } else if (isInserting) {
      context.missing(_bookIdMeta);
    }
    if (data.containsKey('page_number')) {
      context.handle(
          _pageNumberMeta,
          pageNumber.isAcceptableOrUnknown(
              data['page_number']!, _pageNumberMeta));
    } else if (isInserting) {
      context.missing(_pageNumberMeta);
    }
    if (data.containsKey('voice_profile_id')) {
      context.handle(
          _voiceProfileIdMeta,
          voiceProfileId.isAcceptableOrUnknown(
              data['voice_profile_id']!, _voiceProfileIdMeta));
    } else if (isInserting) {
      context.missing(_voiceProfileIdMeta);
    }
    if (data.containsKey('local_audio_path')) {
      context.handle(
          _localAudioPathMeta,
          localAudioPath.isAcceptableOrUnknown(
              data['local_audio_path']!, _localAudioPathMeta));
    } else if (isInserting) {
      context.missing(_localAudioPathMeta);
    }
    if (data.containsKey('duration_ms')) {
      context.handle(
          _durationMsMeta,
          durationMs.isAcceptableOrUnknown(
              data['duration_ms']!, _durationMsMeta));
    } else if (isInserting) {
      context.missing(_durationMsMeta);
    }
    if (data.containsKey('last_accessed_at')) {
      context.handle(
          _lastAccessedAtMeta,
          lastAccessedAt.isAcceptableOrUnknown(
              data['last_accessed_at']!, _lastAccessedAtMeta));
    } else if (isInserting) {
      context.missing(_lastAccessedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {cacheKey};
  @override
  TtsAudioCache map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TtsAudioCache(
      cacheKey: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}cache_key'])!,
      bookId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}book_id'])!,
      pageNumber: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}page_number'])!,
      voiceProfileId: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}voice_profile_id'])!,
      localAudioPath: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}local_audio_path'])!,
      durationMs: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}duration_ms'])!,
      lastAccessedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}last_accessed_at'])!,
    );
  }

  @override
  $TtsAudioCachesTable createAlias(String alias) {
    return $TtsAudioCachesTable(attachedDatabase, alias);
  }
}

class TtsAudioCache extends DataClass implements Insertable<TtsAudioCache> {
  final String cacheKey;
  final String bookId;
  final int pageNumber;
  final String voiceProfileId;
  final String localAudioPath;
  final int durationMs;
  final int lastAccessedAt;
  const TtsAudioCache(
      {required this.cacheKey,
      required this.bookId,
      required this.pageNumber,
      required this.voiceProfileId,
      required this.localAudioPath,
      required this.durationMs,
      required this.lastAccessedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['cache_key'] = Variable<String>(cacheKey);
    map['book_id'] = Variable<String>(bookId);
    map['page_number'] = Variable<int>(pageNumber);
    map['voice_profile_id'] = Variable<String>(voiceProfileId);
    map['local_audio_path'] = Variable<String>(localAudioPath);
    map['duration_ms'] = Variable<int>(durationMs);
    map['last_accessed_at'] = Variable<int>(lastAccessedAt);
    return map;
  }

  TtsAudioCachesCompanion toCompanion(bool nullToAbsent) {
    return TtsAudioCachesCompanion(
      cacheKey: Value(cacheKey),
      bookId: Value(bookId),
      pageNumber: Value(pageNumber),
      voiceProfileId: Value(voiceProfileId),
      localAudioPath: Value(localAudioPath),
      durationMs: Value(durationMs),
      lastAccessedAt: Value(lastAccessedAt),
    );
  }

  factory TtsAudioCache.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TtsAudioCache(
      cacheKey: serializer.fromJson<String>(json['cacheKey']),
      bookId: serializer.fromJson<String>(json['bookId']),
      pageNumber: serializer.fromJson<int>(json['pageNumber']),
      voiceProfileId: serializer.fromJson<String>(json['voiceProfileId']),
      localAudioPath: serializer.fromJson<String>(json['localAudioPath']),
      durationMs: serializer.fromJson<int>(json['durationMs']),
      lastAccessedAt: serializer.fromJson<int>(json['lastAccessedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'cacheKey': serializer.toJson<String>(cacheKey),
      'bookId': serializer.toJson<String>(bookId),
      'pageNumber': serializer.toJson<int>(pageNumber),
      'voiceProfileId': serializer.toJson<String>(voiceProfileId),
      'localAudioPath': serializer.toJson<String>(localAudioPath),
      'durationMs': serializer.toJson<int>(durationMs),
      'lastAccessedAt': serializer.toJson<int>(lastAccessedAt),
    };
  }

  TtsAudioCache copyWith(
          {String? cacheKey,
          String? bookId,
          int? pageNumber,
          String? voiceProfileId,
          String? localAudioPath,
          int? durationMs,
          int? lastAccessedAt}) =>
      TtsAudioCache(
        cacheKey: cacheKey ?? this.cacheKey,
        bookId: bookId ?? this.bookId,
        pageNumber: pageNumber ?? this.pageNumber,
        voiceProfileId: voiceProfileId ?? this.voiceProfileId,
        localAudioPath: localAudioPath ?? this.localAudioPath,
        durationMs: durationMs ?? this.durationMs,
        lastAccessedAt: lastAccessedAt ?? this.lastAccessedAt,
      );
  TtsAudioCache copyWithCompanion(TtsAudioCachesCompanion data) {
    return TtsAudioCache(
      cacheKey: data.cacheKey.present ? data.cacheKey.value : this.cacheKey,
      bookId: data.bookId.present ? data.bookId.value : this.bookId,
      pageNumber:
          data.pageNumber.present ? data.pageNumber.value : this.pageNumber,
      voiceProfileId: data.voiceProfileId.present
          ? data.voiceProfileId.value
          : this.voiceProfileId,
      localAudioPath: data.localAudioPath.present
          ? data.localAudioPath.value
          : this.localAudioPath,
      durationMs:
          data.durationMs.present ? data.durationMs.value : this.durationMs,
      lastAccessedAt: data.lastAccessedAt.present
          ? data.lastAccessedAt.value
          : this.lastAccessedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TtsAudioCache(')
          ..write('cacheKey: $cacheKey, ')
          ..write('bookId: $bookId, ')
          ..write('pageNumber: $pageNumber, ')
          ..write('voiceProfileId: $voiceProfileId, ')
          ..write('localAudioPath: $localAudioPath, ')
          ..write('durationMs: $durationMs, ')
          ..write('lastAccessedAt: $lastAccessedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(cacheKey, bookId, pageNumber, voiceProfileId,
      localAudioPath, durationMs, lastAccessedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TtsAudioCache &&
          other.cacheKey == this.cacheKey &&
          other.bookId == this.bookId &&
          other.pageNumber == this.pageNumber &&
          other.voiceProfileId == this.voiceProfileId &&
          other.localAudioPath == this.localAudioPath &&
          other.durationMs == this.durationMs &&
          other.lastAccessedAt == this.lastAccessedAt);
}

class TtsAudioCachesCompanion extends UpdateCompanion<TtsAudioCache> {
  final Value<String> cacheKey;
  final Value<String> bookId;
  final Value<int> pageNumber;
  final Value<String> voiceProfileId;
  final Value<String> localAudioPath;
  final Value<int> durationMs;
  final Value<int> lastAccessedAt;
  final Value<int> rowid;
  const TtsAudioCachesCompanion({
    this.cacheKey = const Value.absent(),
    this.bookId = const Value.absent(),
    this.pageNumber = const Value.absent(),
    this.voiceProfileId = const Value.absent(),
    this.localAudioPath = const Value.absent(),
    this.durationMs = const Value.absent(),
    this.lastAccessedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TtsAudioCachesCompanion.insert({
    required String cacheKey,
    required String bookId,
    required int pageNumber,
    required String voiceProfileId,
    required String localAudioPath,
    required int durationMs,
    required int lastAccessedAt,
    this.rowid = const Value.absent(),
  })  : cacheKey = Value(cacheKey),
        bookId = Value(bookId),
        pageNumber = Value(pageNumber),
        voiceProfileId = Value(voiceProfileId),
        localAudioPath = Value(localAudioPath),
        durationMs = Value(durationMs),
        lastAccessedAt = Value(lastAccessedAt);
  static Insertable<TtsAudioCache> custom({
    Expression<String>? cacheKey,
    Expression<String>? bookId,
    Expression<int>? pageNumber,
    Expression<String>? voiceProfileId,
    Expression<String>? localAudioPath,
    Expression<int>? durationMs,
    Expression<int>? lastAccessedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (cacheKey != null) 'cache_key': cacheKey,
      if (bookId != null) 'book_id': bookId,
      if (pageNumber != null) 'page_number': pageNumber,
      if (voiceProfileId != null) 'voice_profile_id': voiceProfileId,
      if (localAudioPath != null) 'local_audio_path': localAudioPath,
      if (durationMs != null) 'duration_ms': durationMs,
      if (lastAccessedAt != null) 'last_accessed_at': lastAccessedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TtsAudioCachesCompanion copyWith(
      {Value<String>? cacheKey,
      Value<String>? bookId,
      Value<int>? pageNumber,
      Value<String>? voiceProfileId,
      Value<String>? localAudioPath,
      Value<int>? durationMs,
      Value<int>? lastAccessedAt,
      Value<int>? rowid}) {
    return TtsAudioCachesCompanion(
      cacheKey: cacheKey ?? this.cacheKey,
      bookId: bookId ?? this.bookId,
      pageNumber: pageNumber ?? this.pageNumber,
      voiceProfileId: voiceProfileId ?? this.voiceProfileId,
      localAudioPath: localAudioPath ?? this.localAudioPath,
      durationMs: durationMs ?? this.durationMs,
      lastAccessedAt: lastAccessedAt ?? this.lastAccessedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (cacheKey.present) {
      map['cache_key'] = Variable<String>(cacheKey.value);
    }
    if (bookId.present) {
      map['book_id'] = Variable<String>(bookId.value);
    }
    if (pageNumber.present) {
      map['page_number'] = Variable<int>(pageNumber.value);
    }
    if (voiceProfileId.present) {
      map['voice_profile_id'] = Variable<String>(voiceProfileId.value);
    }
    if (localAudioPath.present) {
      map['local_audio_path'] = Variable<String>(localAudioPath.value);
    }
    if (durationMs.present) {
      map['duration_ms'] = Variable<int>(durationMs.value);
    }
    if (lastAccessedAt.present) {
      map['last_accessed_at'] = Variable<int>(lastAccessedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TtsAudioCachesCompanion(')
          ..write('cacheKey: $cacheKey, ')
          ..write('bookId: $bookId, ')
          ..write('pageNumber: $pageNumber, ')
          ..write('voiceProfileId: $voiceProfileId, ')
          ..write('localAudioPath: $localAudioPath, ')
          ..write('durationMs: $durationMs, ')
          ..write('lastAccessedAt: $lastAccessedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CuratorProfilesTable extends CuratorProfiles
    with TableInfo<$CuratorProfilesTable, CuratorProfile> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CuratorProfilesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('default'));
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('Curador'));
  static const VerificationMeta _avatarConfigJsonMeta =
      const VerificationMeta('avatarConfigJson');
  @override
  late final GeneratedColumn<String> avatarConfigJson = GeneratedColumn<String>(
      'avatar_config_json', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _voiceToneMeta =
      const VerificationMeta('voiceTone');
  @override
  late final GeneratedColumn<String> voiceTone = GeneratedColumn<String>(
      'voice_tone', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('friendly'));
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns =>
      [id, name, avatarConfigJson, voiceTone, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'curator_profiles';
  @override
  VerificationContext validateIntegrity(Insertable<CuratorProfile> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
          _nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    }
    if (data.containsKey('avatar_config_json')) {
      context.handle(
          _avatarConfigJsonMeta,
          avatarConfigJson.isAcceptableOrUnknown(
              data['avatar_config_json']!, _avatarConfigJsonMeta));
    } else if (isInserting) {
      context.missing(_avatarConfigJsonMeta);
    }
    if (data.containsKey('voice_tone')) {
      context.handle(_voiceToneMeta,
          voiceTone.isAcceptableOrUnknown(data['voice_tone']!, _voiceToneMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CuratorProfile map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CuratorProfile(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      avatarConfigJson: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}avatar_config_json'])!,
      voiceTone: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}voice_tone'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $CuratorProfilesTable createAlias(String alias) {
    return $CuratorProfilesTable(attachedDatabase, alias);
  }
}

class CuratorProfile extends DataClass implements Insertable<CuratorProfile> {
  final String id;
  final String name;
  final String avatarConfigJson;
  final String voiceTone;
  final int updatedAt;
  const CuratorProfile(
      {required this.id,
      required this.name,
      required this.avatarConfigJson,
      required this.voiceTone,
      required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['avatar_config_json'] = Variable<String>(avatarConfigJson);
    map['voice_tone'] = Variable<String>(voiceTone);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  CuratorProfilesCompanion toCompanion(bool nullToAbsent) {
    return CuratorProfilesCompanion(
      id: Value(id),
      name: Value(name),
      avatarConfigJson: Value(avatarConfigJson),
      voiceTone: Value(voiceTone),
      updatedAt: Value(updatedAt),
    );
  }

  factory CuratorProfile.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CuratorProfile(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      avatarConfigJson: serializer.fromJson<String>(json['avatarConfigJson']),
      voiceTone: serializer.fromJson<String>(json['voiceTone']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'avatarConfigJson': serializer.toJson<String>(avatarConfigJson),
      'voiceTone': serializer.toJson<String>(voiceTone),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  CuratorProfile copyWith(
          {String? id,
          String? name,
          String? avatarConfigJson,
          String? voiceTone,
          int? updatedAt}) =>
      CuratorProfile(
        id: id ?? this.id,
        name: name ?? this.name,
        avatarConfigJson: avatarConfigJson ?? this.avatarConfigJson,
        voiceTone: voiceTone ?? this.voiceTone,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  CuratorProfile copyWithCompanion(CuratorProfilesCompanion data) {
    return CuratorProfile(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      avatarConfigJson: data.avatarConfigJson.present
          ? data.avatarConfigJson.value
          : this.avatarConfigJson,
      voiceTone: data.voiceTone.present ? data.voiceTone.value : this.voiceTone,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CuratorProfile(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('avatarConfigJson: $avatarConfigJson, ')
          ..write('voiceTone: $voiceTone, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, name, avatarConfigJson, voiceTone, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CuratorProfile &&
          other.id == this.id &&
          other.name == this.name &&
          other.avatarConfigJson == this.avatarConfigJson &&
          other.voiceTone == this.voiceTone &&
          other.updatedAt == this.updatedAt);
}

class CuratorProfilesCompanion extends UpdateCompanion<CuratorProfile> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> avatarConfigJson;
  final Value<String> voiceTone;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const CuratorProfilesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.avatarConfigJson = const Value.absent(),
    this.voiceTone = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CuratorProfilesCompanion.insert({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    required String avatarConfigJson,
    this.voiceTone = const Value.absent(),
    required int updatedAt,
    this.rowid = const Value.absent(),
  })  : avatarConfigJson = Value(avatarConfigJson),
        updatedAt = Value(updatedAt);
  static Insertable<CuratorProfile> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? avatarConfigJson,
    Expression<String>? voiceTone,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (avatarConfigJson != null) 'avatar_config_json': avatarConfigJson,
      if (voiceTone != null) 'voice_tone': voiceTone,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CuratorProfilesCompanion copyWith(
      {Value<String>? id,
      Value<String>? name,
      Value<String>? avatarConfigJson,
      Value<String>? voiceTone,
      Value<int>? updatedAt,
      Value<int>? rowid}) {
    return CuratorProfilesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      avatarConfigJson: avatarConfigJson ?? this.avatarConfigJson,
      voiceTone: voiceTone ?? this.voiceTone,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (avatarConfigJson.present) {
      map['avatar_config_json'] = Variable<String>(avatarConfigJson.value);
    }
    if (voiceTone.present) {
      map['voice_tone'] = Variable<String>(voiceTone.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CuratorProfilesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('avatarConfigJson: $avatarConfigJson, ')
          ..write('voiceTone: $voiceTone, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $FocusSessionsTable extends FocusSessions
    with TableInfo<$FocusSessionsTable, FocusSession> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FocusSessionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _bookIdMeta = const VerificationMeta('bookId');
  @override
  late final GeneratedColumn<String> bookId = GeneratedColumn<String>(
      'book_id', aliasedName, true,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES books (id) ON DELETE SET NULL'));
  static const VerificationMeta _plannedMinutesMeta =
      const VerificationMeta('plannedMinutes');
  @override
  late final GeneratedColumn<int> plannedMinutes = GeneratedColumn<int>(
      'planned_minutes', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _completedSecondsMeta =
      const VerificationMeta('completedSeconds');
  @override
  late final GeneratedColumn<int> completedSeconds = GeneratedColumn<int>(
      'completed_seconds', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _startedAtMeta =
      const VerificationMeta('startedAt');
  @override
  late final GeneratedColumn<int> startedAt = GeneratedColumn<int>(
      'started_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _endedAtMeta =
      const VerificationMeta('endedAt');
  @override
  late final GeneratedColumn<int> endedAt = GeneratedColumn<int>(
      'ended_at', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns =>
      [id, bookId, plannedMinutes, completedSeconds, startedAt, endedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'focus_sessions';
  @override
  VerificationContext validateIntegrity(Insertable<FocusSession> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('book_id')) {
      context.handle(_bookIdMeta,
          bookId.isAcceptableOrUnknown(data['book_id']!, _bookIdMeta));
    }
    if (data.containsKey('planned_minutes')) {
      context.handle(
          _plannedMinutesMeta,
          plannedMinutes.isAcceptableOrUnknown(
              data['planned_minutes']!, _plannedMinutesMeta));
    } else if (isInserting) {
      context.missing(_plannedMinutesMeta);
    }
    if (data.containsKey('completed_seconds')) {
      context.handle(
          _completedSecondsMeta,
          completedSeconds.isAcceptableOrUnknown(
              data['completed_seconds']!, _completedSecondsMeta));
    } else if (isInserting) {
      context.missing(_completedSecondsMeta);
    }
    if (data.containsKey('started_at')) {
      context.handle(_startedAtMeta,
          startedAt.isAcceptableOrUnknown(data['started_at']!, _startedAtMeta));
    } else if (isInserting) {
      context.missing(_startedAtMeta);
    }
    if (data.containsKey('ended_at')) {
      context.handle(_endedAtMeta,
          endedAt.isAcceptableOrUnknown(data['ended_at']!, _endedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FocusSession map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FocusSession(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      bookId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}book_id']),
      plannedMinutes: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}planned_minutes'])!,
      completedSeconds: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}completed_seconds'])!,
      startedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}started_at'])!,
      endedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}ended_at']),
    );
  }

  @override
  $FocusSessionsTable createAlias(String alias) {
    return $FocusSessionsTable(attachedDatabase, alias);
  }
}

class FocusSession extends DataClass implements Insertable<FocusSession> {
  final String id;
  final String? bookId;
  final int plannedMinutes;
  final int completedSeconds;
  final int startedAt;
  final int? endedAt;
  const FocusSession(
      {required this.id,
      this.bookId,
      required this.plannedMinutes,
      required this.completedSeconds,
      required this.startedAt,
      this.endedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || bookId != null) {
      map['book_id'] = Variable<String>(bookId);
    }
    map['planned_minutes'] = Variable<int>(plannedMinutes);
    map['completed_seconds'] = Variable<int>(completedSeconds);
    map['started_at'] = Variable<int>(startedAt);
    if (!nullToAbsent || endedAt != null) {
      map['ended_at'] = Variable<int>(endedAt);
    }
    return map;
  }

  FocusSessionsCompanion toCompanion(bool nullToAbsent) {
    return FocusSessionsCompanion(
      id: Value(id),
      bookId:
          bookId == null && nullToAbsent ? const Value.absent() : Value(bookId),
      plannedMinutes: Value(plannedMinutes),
      completedSeconds: Value(completedSeconds),
      startedAt: Value(startedAt),
      endedAt: endedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(endedAt),
    );
  }

  factory FocusSession.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FocusSession(
      id: serializer.fromJson<String>(json['id']),
      bookId: serializer.fromJson<String?>(json['bookId']),
      plannedMinutes: serializer.fromJson<int>(json['plannedMinutes']),
      completedSeconds: serializer.fromJson<int>(json['completedSeconds']),
      startedAt: serializer.fromJson<int>(json['startedAt']),
      endedAt: serializer.fromJson<int?>(json['endedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'bookId': serializer.toJson<String?>(bookId),
      'plannedMinutes': serializer.toJson<int>(plannedMinutes),
      'completedSeconds': serializer.toJson<int>(completedSeconds),
      'startedAt': serializer.toJson<int>(startedAt),
      'endedAt': serializer.toJson<int?>(endedAt),
    };
  }

  FocusSession copyWith(
          {String? id,
          Value<String?> bookId = const Value.absent(),
          int? plannedMinutes,
          int? completedSeconds,
          int? startedAt,
          Value<int?> endedAt = const Value.absent()}) =>
      FocusSession(
        id: id ?? this.id,
        bookId: bookId.present ? bookId.value : this.bookId,
        plannedMinutes: plannedMinutes ?? this.plannedMinutes,
        completedSeconds: completedSeconds ?? this.completedSeconds,
        startedAt: startedAt ?? this.startedAt,
        endedAt: endedAt.present ? endedAt.value : this.endedAt,
      );
  FocusSession copyWithCompanion(FocusSessionsCompanion data) {
    return FocusSession(
      id: data.id.present ? data.id.value : this.id,
      bookId: data.bookId.present ? data.bookId.value : this.bookId,
      plannedMinutes: data.plannedMinutes.present
          ? data.plannedMinutes.value
          : this.plannedMinutes,
      completedSeconds: data.completedSeconds.present
          ? data.completedSeconds.value
          : this.completedSeconds,
      startedAt: data.startedAt.present ? data.startedAt.value : this.startedAt,
      endedAt: data.endedAt.present ? data.endedAt.value : this.endedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FocusSession(')
          ..write('id: $id, ')
          ..write('bookId: $bookId, ')
          ..write('plannedMinutes: $plannedMinutes, ')
          ..write('completedSeconds: $completedSeconds, ')
          ..write('startedAt: $startedAt, ')
          ..write('endedAt: $endedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id, bookId, plannedMinutes, completedSeconds, startedAt, endedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FocusSession &&
          other.id == this.id &&
          other.bookId == this.bookId &&
          other.plannedMinutes == this.plannedMinutes &&
          other.completedSeconds == this.completedSeconds &&
          other.startedAt == this.startedAt &&
          other.endedAt == this.endedAt);
}

class FocusSessionsCompanion extends UpdateCompanion<FocusSession> {
  final Value<String> id;
  final Value<String?> bookId;
  final Value<int> plannedMinutes;
  final Value<int> completedSeconds;
  final Value<int> startedAt;
  final Value<int?> endedAt;
  final Value<int> rowid;
  const FocusSessionsCompanion({
    this.id = const Value.absent(),
    this.bookId = const Value.absent(),
    this.plannedMinutes = const Value.absent(),
    this.completedSeconds = const Value.absent(),
    this.startedAt = const Value.absent(),
    this.endedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FocusSessionsCompanion.insert({
    required String id,
    this.bookId = const Value.absent(),
    required int plannedMinutes,
    required int completedSeconds,
    required int startedAt,
    this.endedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        plannedMinutes = Value(plannedMinutes),
        completedSeconds = Value(completedSeconds),
        startedAt = Value(startedAt);
  static Insertable<FocusSession> custom({
    Expression<String>? id,
    Expression<String>? bookId,
    Expression<int>? plannedMinutes,
    Expression<int>? completedSeconds,
    Expression<int>? startedAt,
    Expression<int>? endedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (bookId != null) 'book_id': bookId,
      if (plannedMinutes != null) 'planned_minutes': plannedMinutes,
      if (completedSeconds != null) 'completed_seconds': completedSeconds,
      if (startedAt != null) 'started_at': startedAt,
      if (endedAt != null) 'ended_at': endedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FocusSessionsCompanion copyWith(
      {Value<String>? id,
      Value<String?>? bookId,
      Value<int>? plannedMinutes,
      Value<int>? completedSeconds,
      Value<int>? startedAt,
      Value<int?>? endedAt,
      Value<int>? rowid}) {
    return FocusSessionsCompanion(
      id: id ?? this.id,
      bookId: bookId ?? this.bookId,
      plannedMinutes: plannedMinutes ?? this.plannedMinutes,
      completedSeconds: completedSeconds ?? this.completedSeconds,
      startedAt: startedAt ?? this.startedAt,
      endedAt: endedAt ?? this.endedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (bookId.present) {
      map['book_id'] = Variable<String>(bookId.value);
    }
    if (plannedMinutes.present) {
      map['planned_minutes'] = Variable<int>(plannedMinutes.value);
    }
    if (completedSeconds.present) {
      map['completed_seconds'] = Variable<int>(completedSeconds.value);
    }
    if (startedAt.present) {
      map['started_at'] = Variable<int>(startedAt.value);
    }
    if (endedAt.present) {
      map['ended_at'] = Variable<int>(endedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FocusSessionsCompanion(')
          ..write('id: $id, ')
          ..write('bookId: $bookId, ')
          ..write('plannedMinutes: $plannedMinutes, ')
          ..write('completedSeconds: $completedSeconds, ')
          ..write('startedAt: $startedAt, ')
          ..write('endedAt: $endedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SyncQueueEntriesTable extends SyncQueueEntries
    with TableInfo<$SyncQueueEntriesTable, SyncQueueEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncQueueEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _entityTypeMeta =
      const VerificationMeta('entityType');
  @override
  late final GeneratedColumn<String> entityType = GeneratedColumn<String>(
      'entity_type', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _entityIdMeta =
      const VerificationMeta('entityId');
  @override
  late final GeneratedColumn<String> entityId = GeneratedColumn<String>(
      'entity_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _operationMeta =
      const VerificationMeta('operation');
  @override
  late final GeneratedColumn<String> operation = GeneratedColumn<String>(
      'operation', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _payloadJsonMeta =
      const VerificationMeta('payloadJson');
  @override
  late final GeneratedColumn<String> payloadJson = GeneratedColumn<String>(
      'payload_json', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _retryCountMeta =
      const VerificationMeta('retryCount');
  @override
  late final GeneratedColumn<int> retryCount = GeneratedColumn<int>(
      'retry_count', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _lastErrorMeta =
      const VerificationMeta('lastError');
  @override
  late final GeneratedColumn<String> lastError = GeneratedColumn<String>(
      'last_error', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
      'created_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        entityType,
        entityId,
        operation,
        payloadJson,
        retryCount,
        lastError,
        createdAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_queue_entries';
  @override
  VerificationContext validateIntegrity(Insertable<SyncQueueEntry> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('entity_type')) {
      context.handle(
          _entityTypeMeta,
          entityType.isAcceptableOrUnknown(
              data['entity_type']!, _entityTypeMeta));
    } else if (isInserting) {
      context.missing(_entityTypeMeta);
    }
    if (data.containsKey('entity_id')) {
      context.handle(_entityIdMeta,
          entityId.isAcceptableOrUnknown(data['entity_id']!, _entityIdMeta));
    } else if (isInserting) {
      context.missing(_entityIdMeta);
    }
    if (data.containsKey('operation')) {
      context.handle(_operationMeta,
          operation.isAcceptableOrUnknown(data['operation']!, _operationMeta));
    } else if (isInserting) {
      context.missing(_operationMeta);
    }
    if (data.containsKey('payload_json')) {
      context.handle(
          _payloadJsonMeta,
          payloadJson.isAcceptableOrUnknown(
              data['payload_json']!, _payloadJsonMeta));
    } else if (isInserting) {
      context.missing(_payloadJsonMeta);
    }
    if (data.containsKey('retry_count')) {
      context.handle(
          _retryCountMeta,
          retryCount.isAcceptableOrUnknown(
              data['retry_count']!, _retryCountMeta));
    }
    if (data.containsKey('last_error')) {
      context.handle(_lastErrorMeta,
          lastError.isAcceptableOrUnknown(data['last_error']!, _lastErrorMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SyncQueueEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncQueueEntry(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      entityType: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}entity_type'])!,
      entityId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}entity_id'])!,
      operation: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}operation'])!,
      payloadJson: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}payload_json'])!,
      retryCount: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}retry_count'])!,
      lastError: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}last_error']),
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}created_at'])!,
    );
  }

  @override
  $SyncQueueEntriesTable createAlias(String alias) {
    return $SyncQueueEntriesTable(attachedDatabase, alias);
  }
}

class SyncQueueEntry extends DataClass implements Insertable<SyncQueueEntry> {
  final int id;
  final String entityType;
  final String entityId;
  final String operation;
  final String payloadJson;
  final int retryCount;
  final String? lastError;
  final int createdAt;
  const SyncQueueEntry(
      {required this.id,
      required this.entityType,
      required this.entityId,
      required this.operation,
      required this.payloadJson,
      required this.retryCount,
      this.lastError,
      required this.createdAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['entity_type'] = Variable<String>(entityType);
    map['entity_id'] = Variable<String>(entityId);
    map['operation'] = Variable<String>(operation);
    map['payload_json'] = Variable<String>(payloadJson);
    map['retry_count'] = Variable<int>(retryCount);
    if (!nullToAbsent || lastError != null) {
      map['last_error'] = Variable<String>(lastError);
    }
    map['created_at'] = Variable<int>(createdAt);
    return map;
  }

  SyncQueueEntriesCompanion toCompanion(bool nullToAbsent) {
    return SyncQueueEntriesCompanion(
      id: Value(id),
      entityType: Value(entityType),
      entityId: Value(entityId),
      operation: Value(operation),
      payloadJson: Value(payloadJson),
      retryCount: Value(retryCount),
      lastError: lastError == null && nullToAbsent
          ? const Value.absent()
          : Value(lastError),
      createdAt: Value(createdAt),
    );
  }

  factory SyncQueueEntry.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncQueueEntry(
      id: serializer.fromJson<int>(json['id']),
      entityType: serializer.fromJson<String>(json['entityType']),
      entityId: serializer.fromJson<String>(json['entityId']),
      operation: serializer.fromJson<String>(json['operation']),
      payloadJson: serializer.fromJson<String>(json['payloadJson']),
      retryCount: serializer.fromJson<int>(json['retryCount']),
      lastError: serializer.fromJson<String?>(json['lastError']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'entityType': serializer.toJson<String>(entityType),
      'entityId': serializer.toJson<String>(entityId),
      'operation': serializer.toJson<String>(operation),
      'payloadJson': serializer.toJson<String>(payloadJson),
      'retryCount': serializer.toJson<int>(retryCount),
      'lastError': serializer.toJson<String?>(lastError),
      'createdAt': serializer.toJson<int>(createdAt),
    };
  }

  SyncQueueEntry copyWith(
          {int? id,
          String? entityType,
          String? entityId,
          String? operation,
          String? payloadJson,
          int? retryCount,
          Value<String?> lastError = const Value.absent(),
          int? createdAt}) =>
      SyncQueueEntry(
        id: id ?? this.id,
        entityType: entityType ?? this.entityType,
        entityId: entityId ?? this.entityId,
        operation: operation ?? this.operation,
        payloadJson: payloadJson ?? this.payloadJson,
        retryCount: retryCount ?? this.retryCount,
        lastError: lastError.present ? lastError.value : this.lastError,
        createdAt: createdAt ?? this.createdAt,
      );
  SyncQueueEntry copyWithCompanion(SyncQueueEntriesCompanion data) {
    return SyncQueueEntry(
      id: data.id.present ? data.id.value : this.id,
      entityType:
          data.entityType.present ? data.entityType.value : this.entityType,
      entityId: data.entityId.present ? data.entityId.value : this.entityId,
      operation: data.operation.present ? data.operation.value : this.operation,
      payloadJson:
          data.payloadJson.present ? data.payloadJson.value : this.payloadJson,
      retryCount:
          data.retryCount.present ? data.retryCount.value : this.retryCount,
      lastError: data.lastError.present ? data.lastError.value : this.lastError,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncQueueEntry(')
          ..write('id: $id, ')
          ..write('entityType: $entityType, ')
          ..write('entityId: $entityId, ')
          ..write('operation: $operation, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('retryCount: $retryCount, ')
          ..write('lastError: $lastError, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, entityType, entityId, operation,
      payloadJson, retryCount, lastError, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncQueueEntry &&
          other.id == this.id &&
          other.entityType == this.entityType &&
          other.entityId == this.entityId &&
          other.operation == this.operation &&
          other.payloadJson == this.payloadJson &&
          other.retryCount == this.retryCount &&
          other.lastError == this.lastError &&
          other.createdAt == this.createdAt);
}

class SyncQueueEntriesCompanion extends UpdateCompanion<SyncQueueEntry> {
  final Value<int> id;
  final Value<String> entityType;
  final Value<String> entityId;
  final Value<String> operation;
  final Value<String> payloadJson;
  final Value<int> retryCount;
  final Value<String?> lastError;
  final Value<int> createdAt;
  const SyncQueueEntriesCompanion({
    this.id = const Value.absent(),
    this.entityType = const Value.absent(),
    this.entityId = const Value.absent(),
    this.operation = const Value.absent(),
    this.payloadJson = const Value.absent(),
    this.retryCount = const Value.absent(),
    this.lastError = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  SyncQueueEntriesCompanion.insert({
    this.id = const Value.absent(),
    required String entityType,
    required String entityId,
    required String operation,
    required String payloadJson,
    this.retryCount = const Value.absent(),
    this.lastError = const Value.absent(),
    required int createdAt,
  })  : entityType = Value(entityType),
        entityId = Value(entityId),
        operation = Value(operation),
        payloadJson = Value(payloadJson),
        createdAt = Value(createdAt);
  static Insertable<SyncQueueEntry> custom({
    Expression<int>? id,
    Expression<String>? entityType,
    Expression<String>? entityId,
    Expression<String>? operation,
    Expression<String>? payloadJson,
    Expression<int>? retryCount,
    Expression<String>? lastError,
    Expression<int>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (entityType != null) 'entity_type': entityType,
      if (entityId != null) 'entity_id': entityId,
      if (operation != null) 'operation': operation,
      if (payloadJson != null) 'payload_json': payloadJson,
      if (retryCount != null) 'retry_count': retryCount,
      if (lastError != null) 'last_error': lastError,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  SyncQueueEntriesCompanion copyWith(
      {Value<int>? id,
      Value<String>? entityType,
      Value<String>? entityId,
      Value<String>? operation,
      Value<String>? payloadJson,
      Value<int>? retryCount,
      Value<String?>? lastError,
      Value<int>? createdAt}) {
    return SyncQueueEntriesCompanion(
      id: id ?? this.id,
      entityType: entityType ?? this.entityType,
      entityId: entityId ?? this.entityId,
      operation: operation ?? this.operation,
      payloadJson: payloadJson ?? this.payloadJson,
      retryCount: retryCount ?? this.retryCount,
      lastError: lastError ?? this.lastError,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (entityType.present) {
      map['entity_type'] = Variable<String>(entityType.value);
    }
    if (entityId.present) {
      map['entity_id'] = Variable<String>(entityId.value);
    }
    if (operation.present) {
      map['operation'] = Variable<String>(operation.value);
    }
    if (payloadJson.present) {
      map['payload_json'] = Variable<String>(payloadJson.value);
    }
    if (retryCount.present) {
      map['retry_count'] = Variable<int>(retryCount.value);
    }
    if (lastError.present) {
      map['last_error'] = Variable<String>(lastError.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncQueueEntriesCompanion(')
          ..write('id: $id, ')
          ..write('entityType: $entityType, ')
          ..write('entityId: $entityId, ')
          ..write('operation: $operation, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('retryCount: $retryCount, ')
          ..write('lastError: $lastError, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $BooksTable books = $BooksTable(this);
  late final $ShelvesTable shelves = $ShelvesTable(this);
  late final $BookShelvesTable bookShelves = $BookShelvesTable(this);
  late final $ReadingProgressesTable readingProgresses =
      $ReadingProgressesTable(this);
  late final $AnnotationsTable annotations = $AnnotationsTable(this);
  late final $StickyNotesTable stickyNotes = $StickyNotesTable(this);
  late final $BookmarksTable bookmarks = $BookmarksTable(this);
  late final $DocumentChunksTable documentChunks = $DocumentChunksTable(this);
  late final $BookTagsTable bookTags = $BookTagsTable(this);
  late final $TtsAudioCachesTable ttsAudioCaches = $TtsAudioCachesTable(this);
  late final $CuratorProfilesTable curatorProfiles =
      $CuratorProfilesTable(this);
  late final $FocusSessionsTable focusSessions = $FocusSessionsTable(this);
  late final $SyncQueueEntriesTable syncQueueEntries =
      $SyncQueueEntriesTable(this);
  late final BooksDao booksDao = BooksDao(this as AppDatabase);
  late final AnnotationsDao annotationsDao =
      AnnotationsDao(this as AppDatabase);
  late final BookmarksDao bookmarksDao = BookmarksDao(this as AppDatabase);
  late final SearchDao searchDao = SearchDao(this as AppDatabase);
  late final CuratorDao curatorDao = CuratorDao(this as AppDatabase);
  late final TtsCacheDao ttsCacheDao = TtsCacheDao(this as AppDatabase);
  late final FocusDao focusDao = FocusDao(this as AppDatabase);
  late final SyncDao syncDao = SyncDao(this as AppDatabase);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
        books,
        shelves,
        bookShelves,
        readingProgresses,
        annotations,
        stickyNotes,
        bookmarks,
        documentChunks,
        bookTags,
        ttsAudioCaches,
        curatorProfiles,
        focusSessions,
        syncQueueEntries
      ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules(
        [
          WritePropagation(
            on: TableUpdateQuery.onTableName('books',
                limitUpdateKind: UpdateKind.delete),
            result: [
              TableUpdate('book_shelves', kind: UpdateKind.delete),
            ],
          ),
          WritePropagation(
            on: TableUpdateQuery.onTableName('shelves',
                limitUpdateKind: UpdateKind.delete),
            result: [
              TableUpdate('book_shelves', kind: UpdateKind.delete),
            ],
          ),
          WritePropagation(
            on: TableUpdateQuery.onTableName('books',
                limitUpdateKind: UpdateKind.delete),
            result: [
              TableUpdate('reading_progresses', kind: UpdateKind.delete),
            ],
          ),
          WritePropagation(
            on: TableUpdateQuery.onTableName('books',
                limitUpdateKind: UpdateKind.delete),
            result: [
              TableUpdate('annotations', kind: UpdateKind.delete),
            ],
          ),
          WritePropagation(
            on: TableUpdateQuery.onTableName('books',
                limitUpdateKind: UpdateKind.delete),
            result: [
              TableUpdate('sticky_notes', kind: UpdateKind.delete),
            ],
          ),
          WritePropagation(
            on: TableUpdateQuery.onTableName('annotations',
                limitUpdateKind: UpdateKind.delete),
            result: [
              TableUpdate('sticky_notes', kind: UpdateKind.update),
            ],
          ),
          WritePropagation(
            on: TableUpdateQuery.onTableName('books',
                limitUpdateKind: UpdateKind.delete),
            result: [
              TableUpdate('bookmarks', kind: UpdateKind.delete),
            ],
          ),
          WritePropagation(
            on: TableUpdateQuery.onTableName('books',
                limitUpdateKind: UpdateKind.delete),
            result: [
              TableUpdate('document_chunks', kind: UpdateKind.delete),
            ],
          ),
          WritePropagation(
            on: TableUpdateQuery.onTableName('books',
                limitUpdateKind: UpdateKind.delete),
            result: [
              TableUpdate('book_tags', kind: UpdateKind.delete),
            ],
          ),
          WritePropagation(
            on: TableUpdateQuery.onTableName('books',
                limitUpdateKind: UpdateKind.delete),
            result: [
              TableUpdate('tts_audio_caches', kind: UpdateKind.delete),
            ],
          ),
          WritePropagation(
            on: TableUpdateQuery.onTableName('books',
                limitUpdateKind: UpdateKind.delete),
            result: [
              TableUpdate('focus_sessions', kind: UpdateKind.update),
            ],
          ),
        ],
      );
}

typedef $$BooksTableCreateCompanionBuilder = BooksCompanion Function({
  required String id,
  required String title,
  Value<String?> author,
  required String fileHash,
  Value<String?> localPdfPath,
  Value<String?> coverImagePath,
  required String spineColorHex,
  Value<int> pageCount,
  Value<String> readingStatus,
  Value<String?> aiSummary,
  Value<String> indexingStatus,
  Value<String?> cloudProvider,
  Value<String?> cloudFileId,
  Value<String?> seriesName,
  Value<int?> seriesIndex,
  Value<bool> isFavorite,
  Value<bool> isToRead,
  Value<String?> preferredTtsLanguage,
  Value<bool> isDownloaded,
  required int addedAt,
  required int updatedAt,
  Value<int?> deletedAt,
  Value<int> rowid,
});
typedef $$BooksTableUpdateCompanionBuilder = BooksCompanion Function({
  Value<String> id,
  Value<String> title,
  Value<String?> author,
  Value<String> fileHash,
  Value<String?> localPdfPath,
  Value<String?> coverImagePath,
  Value<String> spineColorHex,
  Value<int> pageCount,
  Value<String> readingStatus,
  Value<String?> aiSummary,
  Value<String> indexingStatus,
  Value<String?> cloudProvider,
  Value<String?> cloudFileId,
  Value<String?> seriesName,
  Value<int?> seriesIndex,
  Value<bool> isFavorite,
  Value<bool> isToRead,
  Value<String?> preferredTtsLanguage,
  Value<bool> isDownloaded,
  Value<int> addedAt,
  Value<int> updatedAt,
  Value<int?> deletedAt,
  Value<int> rowid,
});

final class $$BooksTableReferences
    extends BaseReferences<_$AppDatabase, $BooksTable, Book> {
  $$BooksTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$BookShelvesTable, List<BookShelf>>
      _bookShelvesRefsTable(_$AppDatabase db) =>
          MultiTypedResultKey.fromTable(db.bookShelves,
              aliasName: 'books__id__book_shelves__book_id');

  $$BookShelvesTableProcessedTableManager get bookShelvesRefs {
    final manager = $$BookShelvesTableTableManager($_db, $_db.bookShelves)
        .filter((f) => f.bookId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_bookShelvesRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$ReadingProgressesTable, List<ReadingProgress>>
      _readingProgressesRefsTable(_$AppDatabase db) =>
          MultiTypedResultKey.fromTable(db.readingProgresses,
              aliasName: 'books__id__reading_progresses__book_id');

  $$ReadingProgressesTableProcessedTableManager get readingProgressesRefs {
    final manager =
        $$ReadingProgressesTableTableManager($_db, $_db.readingProgresses)
            .filter((f) => f.bookId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache =
        $_typedResult.readTableOrNull(_readingProgressesRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$AnnotationsTable, List<Annotation>>
      _annotationsRefsTable(_$AppDatabase db) =>
          MultiTypedResultKey.fromTable(db.annotations,
              aliasName: 'books__id__annotations__book_id');

  $$AnnotationsTableProcessedTableManager get annotationsRefs {
    final manager = $$AnnotationsTableTableManager($_db, $_db.annotations)
        .filter((f) => f.bookId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_annotationsRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$StickyNotesTable, List<StickyNote>>
      _stickyNotesRefsTable(_$AppDatabase db) =>
          MultiTypedResultKey.fromTable(db.stickyNotes,
              aliasName: 'books__id__sticky_notes__book_id');

  $$StickyNotesTableProcessedTableManager get stickyNotesRefs {
    final manager = $$StickyNotesTableTableManager($_db, $_db.stickyNotes)
        .filter((f) => f.bookId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_stickyNotesRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$BookmarksTable, List<Bookmark>>
      _bookmarksRefsTable(_$AppDatabase db) =>
          MultiTypedResultKey.fromTable(db.bookmarks,
              aliasName: 'books__id__bookmarks__book_id');

  $$BookmarksTableProcessedTableManager get bookmarksRefs {
    final manager = $$BookmarksTableTableManager($_db, $_db.bookmarks)
        .filter((f) => f.bookId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_bookmarksRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$DocumentChunksTable, List<DocumentChunk>>
      _documentChunksRefsTable(_$AppDatabase db) =>
          MultiTypedResultKey.fromTable(db.documentChunks,
              aliasName: 'books__id__document_chunks__book_id');

  $$DocumentChunksTableProcessedTableManager get documentChunksRefs {
    final manager = $$DocumentChunksTableTableManager($_db, $_db.documentChunks)
        .filter((f) => f.bookId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_documentChunksRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$BookTagsTable, List<BookTag>> _bookTagsRefsTable(
          _$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.bookTags,
          aliasName: 'books__id__book_tags__book_id');

  $$BookTagsTableProcessedTableManager get bookTagsRefs {
    final manager = $$BookTagsTableTableManager($_db, $_db.bookTags)
        .filter((f) => f.bookId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_bookTagsRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$TtsAudioCachesTable, List<TtsAudioCache>>
      _ttsAudioCachesRefsTable(_$AppDatabase db) =>
          MultiTypedResultKey.fromTable(db.ttsAudioCaches,
              aliasName: 'books__id__tts_audio_caches__book_id');

  $$TtsAudioCachesTableProcessedTableManager get ttsAudioCachesRefs {
    final manager = $$TtsAudioCachesTableTableManager($_db, $_db.ttsAudioCaches)
        .filter((f) => f.bookId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_ttsAudioCachesRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$FocusSessionsTable, List<FocusSession>>
      _focusSessionsRefsTable(_$AppDatabase db) =>
          MultiTypedResultKey.fromTable(db.focusSessions,
              aliasName: 'books__id__focus_sessions__book_id');

  $$FocusSessionsTableProcessedTableManager get focusSessionsRefs {
    final manager = $$FocusSessionsTableTableManager($_db, $_db.focusSessions)
        .filter((f) => f.bookId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_focusSessionsRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$BooksTableFilterComposer extends Composer<_$AppDatabase, $BooksTable> {
  $$BooksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get title => $composableBuilder(
      column: $table.title, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get author => $composableBuilder(
      column: $table.author, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get fileHash => $composableBuilder(
      column: $table.fileHash, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get localPdfPath => $composableBuilder(
      column: $table.localPdfPath, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get coverImagePath => $composableBuilder(
      column: $table.coverImagePath,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get spineColorHex => $composableBuilder(
      column: $table.spineColorHex, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get pageCount => $composableBuilder(
      column: $table.pageCount, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get readingStatus => $composableBuilder(
      column: $table.readingStatus, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get aiSummary => $composableBuilder(
      column: $table.aiSummary, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get indexingStatus => $composableBuilder(
      column: $table.indexingStatus,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get cloudProvider => $composableBuilder(
      column: $table.cloudProvider, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get cloudFileId => $composableBuilder(
      column: $table.cloudFileId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get seriesName => $composableBuilder(
      column: $table.seriesName, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get seriesIndex => $composableBuilder(
      column: $table.seriesIndex, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isFavorite => $composableBuilder(
      column: $table.isFavorite, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isToRead => $composableBuilder(
      column: $table.isToRead, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get preferredTtsLanguage => $composableBuilder(
      column: $table.preferredTtsLanguage,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isDownloaded => $composableBuilder(
      column: $table.isDownloaded, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get addedAt => $composableBuilder(
      column: $table.addedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get deletedAt => $composableBuilder(
      column: $table.deletedAt, builder: (column) => ColumnFilters(column));

  Expression<bool> bookShelvesRefs(
      Expression<bool> Function($$BookShelvesTableFilterComposer f) f) {
    final $$BookShelvesTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.bookShelves,
        getReferencedColumn: (t) => t.bookId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$BookShelvesTableFilterComposer(
              $db: $db,
              $table: $db.bookShelves,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<bool> readingProgressesRefs(
      Expression<bool> Function($$ReadingProgressesTableFilterComposer f) f) {
    final $$ReadingProgressesTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.readingProgresses,
        getReferencedColumn: (t) => t.bookId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$ReadingProgressesTableFilterComposer(
              $db: $db,
              $table: $db.readingProgresses,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<bool> annotationsRefs(
      Expression<bool> Function($$AnnotationsTableFilterComposer f) f) {
    final $$AnnotationsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.annotations,
        getReferencedColumn: (t) => t.bookId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$AnnotationsTableFilterComposer(
              $db: $db,
              $table: $db.annotations,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<bool> stickyNotesRefs(
      Expression<bool> Function($$StickyNotesTableFilterComposer f) f) {
    final $$StickyNotesTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.stickyNotes,
        getReferencedColumn: (t) => t.bookId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$StickyNotesTableFilterComposer(
              $db: $db,
              $table: $db.stickyNotes,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<bool> bookmarksRefs(
      Expression<bool> Function($$BookmarksTableFilterComposer f) f) {
    final $$BookmarksTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.bookmarks,
        getReferencedColumn: (t) => t.bookId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$BookmarksTableFilterComposer(
              $db: $db,
              $table: $db.bookmarks,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<bool> documentChunksRefs(
      Expression<bool> Function($$DocumentChunksTableFilterComposer f) f) {
    final $$DocumentChunksTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.documentChunks,
        getReferencedColumn: (t) => t.bookId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$DocumentChunksTableFilterComposer(
              $db: $db,
              $table: $db.documentChunks,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<bool> bookTagsRefs(
      Expression<bool> Function($$BookTagsTableFilterComposer f) f) {
    final $$BookTagsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.bookTags,
        getReferencedColumn: (t) => t.bookId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$BookTagsTableFilterComposer(
              $db: $db,
              $table: $db.bookTags,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<bool> ttsAudioCachesRefs(
      Expression<bool> Function($$TtsAudioCachesTableFilterComposer f) f) {
    final $$TtsAudioCachesTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.ttsAudioCaches,
        getReferencedColumn: (t) => t.bookId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$TtsAudioCachesTableFilterComposer(
              $db: $db,
              $table: $db.ttsAudioCaches,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<bool> focusSessionsRefs(
      Expression<bool> Function($$FocusSessionsTableFilterComposer f) f) {
    final $$FocusSessionsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.focusSessions,
        getReferencedColumn: (t) => t.bookId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$FocusSessionsTableFilterComposer(
              $db: $db,
              $table: $db.focusSessions,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$BooksTableOrderingComposer
    extends Composer<_$AppDatabase, $BooksTable> {
  $$BooksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get title => $composableBuilder(
      column: $table.title, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get author => $composableBuilder(
      column: $table.author, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get fileHash => $composableBuilder(
      column: $table.fileHash, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get localPdfPath => $composableBuilder(
      column: $table.localPdfPath,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get coverImagePath => $composableBuilder(
      column: $table.coverImagePath,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get spineColorHex => $composableBuilder(
      column: $table.spineColorHex,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get pageCount => $composableBuilder(
      column: $table.pageCount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get readingStatus => $composableBuilder(
      column: $table.readingStatus,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get aiSummary => $composableBuilder(
      column: $table.aiSummary, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get indexingStatus => $composableBuilder(
      column: $table.indexingStatus,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get cloudProvider => $composableBuilder(
      column: $table.cloudProvider,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get cloudFileId => $composableBuilder(
      column: $table.cloudFileId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get seriesName => $composableBuilder(
      column: $table.seriesName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get seriesIndex => $composableBuilder(
      column: $table.seriesIndex, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isFavorite => $composableBuilder(
      column: $table.isFavorite, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isToRead => $composableBuilder(
      column: $table.isToRead, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get preferredTtsLanguage => $composableBuilder(
      column: $table.preferredTtsLanguage,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isDownloaded => $composableBuilder(
      column: $table.isDownloaded,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get addedAt => $composableBuilder(
      column: $table.addedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get deletedAt => $composableBuilder(
      column: $table.deletedAt, builder: (column) => ColumnOrderings(column));
}

class $$BooksTableAnnotationComposer
    extends Composer<_$AppDatabase, $BooksTable> {
  $$BooksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get author =>
      $composableBuilder(column: $table.author, builder: (column) => column);

  GeneratedColumn<String> get fileHash =>
      $composableBuilder(column: $table.fileHash, builder: (column) => column);

  GeneratedColumn<String> get localPdfPath => $composableBuilder(
      column: $table.localPdfPath, builder: (column) => column);

  GeneratedColumn<String> get coverImagePath => $composableBuilder(
      column: $table.coverImagePath, builder: (column) => column);

  GeneratedColumn<String> get spineColorHex => $composableBuilder(
      column: $table.spineColorHex, builder: (column) => column);

  GeneratedColumn<int> get pageCount =>
      $composableBuilder(column: $table.pageCount, builder: (column) => column);

  GeneratedColumn<String> get readingStatus => $composableBuilder(
      column: $table.readingStatus, builder: (column) => column);

  GeneratedColumn<String> get aiSummary =>
      $composableBuilder(column: $table.aiSummary, builder: (column) => column);

  GeneratedColumn<String> get indexingStatus => $composableBuilder(
      column: $table.indexingStatus, builder: (column) => column);

  GeneratedColumn<String> get cloudProvider => $composableBuilder(
      column: $table.cloudProvider, builder: (column) => column);

  GeneratedColumn<String> get cloudFileId => $composableBuilder(
      column: $table.cloudFileId, builder: (column) => column);

  GeneratedColumn<String> get seriesName => $composableBuilder(
      column: $table.seriesName, builder: (column) => column);

  GeneratedColumn<int> get seriesIndex => $composableBuilder(
      column: $table.seriesIndex, builder: (column) => column);

  GeneratedColumn<bool> get isFavorite => $composableBuilder(
      column: $table.isFavorite, builder: (column) => column);

  GeneratedColumn<bool> get isToRead =>
      $composableBuilder(column: $table.isToRead, builder: (column) => column);

  GeneratedColumn<String> get preferredTtsLanguage => $composableBuilder(
      column: $table.preferredTtsLanguage, builder: (column) => column);

  GeneratedColumn<bool> get isDownloaded => $composableBuilder(
      column: $table.isDownloaded, builder: (column) => column);

  GeneratedColumn<int> get addedAt =>
      $composableBuilder(column: $table.addedAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  Expression<T> bookShelvesRefs<T extends Object>(
      Expression<T> Function($$BookShelvesTableAnnotationComposer a) f) {
    final $$BookShelvesTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.bookShelves,
        getReferencedColumn: (t) => t.bookId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$BookShelvesTableAnnotationComposer(
              $db: $db,
              $table: $db.bookShelves,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<T> readingProgressesRefs<T extends Object>(
      Expression<T> Function($$ReadingProgressesTableAnnotationComposer a) f) {
    final $$ReadingProgressesTableAnnotationComposer composer =
        $composerBuilder(
            composer: this,
            getCurrentColumn: (t) => t.id,
            referencedTable: $db.readingProgresses,
            getReferencedColumn: (t) => t.bookId,
            builder: (joinBuilder,
                    {$addJoinBuilderToRootComposer,
                    $removeJoinBuilderFromRootComposer}) =>
                $$ReadingProgressesTableAnnotationComposer(
                  $db: $db,
                  $table: $db.readingProgresses,
                  $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                  joinBuilder: joinBuilder,
                  $removeJoinBuilderFromRootComposer:
                      $removeJoinBuilderFromRootComposer,
                ));
    return f(composer);
  }

  Expression<T> annotationsRefs<T extends Object>(
      Expression<T> Function($$AnnotationsTableAnnotationComposer a) f) {
    final $$AnnotationsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.annotations,
        getReferencedColumn: (t) => t.bookId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$AnnotationsTableAnnotationComposer(
              $db: $db,
              $table: $db.annotations,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<T> stickyNotesRefs<T extends Object>(
      Expression<T> Function($$StickyNotesTableAnnotationComposer a) f) {
    final $$StickyNotesTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.stickyNotes,
        getReferencedColumn: (t) => t.bookId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$StickyNotesTableAnnotationComposer(
              $db: $db,
              $table: $db.stickyNotes,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<T> bookmarksRefs<T extends Object>(
      Expression<T> Function($$BookmarksTableAnnotationComposer a) f) {
    final $$BookmarksTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.bookmarks,
        getReferencedColumn: (t) => t.bookId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$BookmarksTableAnnotationComposer(
              $db: $db,
              $table: $db.bookmarks,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<T> documentChunksRefs<T extends Object>(
      Expression<T> Function($$DocumentChunksTableAnnotationComposer a) f) {
    final $$DocumentChunksTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.documentChunks,
        getReferencedColumn: (t) => t.bookId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$DocumentChunksTableAnnotationComposer(
              $db: $db,
              $table: $db.documentChunks,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<T> bookTagsRefs<T extends Object>(
      Expression<T> Function($$BookTagsTableAnnotationComposer a) f) {
    final $$BookTagsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.bookTags,
        getReferencedColumn: (t) => t.bookId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$BookTagsTableAnnotationComposer(
              $db: $db,
              $table: $db.bookTags,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<T> ttsAudioCachesRefs<T extends Object>(
      Expression<T> Function($$TtsAudioCachesTableAnnotationComposer a) f) {
    final $$TtsAudioCachesTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.ttsAudioCaches,
        getReferencedColumn: (t) => t.bookId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$TtsAudioCachesTableAnnotationComposer(
              $db: $db,
              $table: $db.ttsAudioCaches,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<T> focusSessionsRefs<T extends Object>(
      Expression<T> Function($$FocusSessionsTableAnnotationComposer a) f) {
    final $$FocusSessionsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.focusSessions,
        getReferencedColumn: (t) => t.bookId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$FocusSessionsTableAnnotationComposer(
              $db: $db,
              $table: $db.focusSessions,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$BooksTableTableManager extends RootTableManager<
    _$AppDatabase,
    $BooksTable,
    Book,
    $$BooksTableFilterComposer,
    $$BooksTableOrderingComposer,
    $$BooksTableAnnotationComposer,
    $$BooksTableCreateCompanionBuilder,
    $$BooksTableUpdateCompanionBuilder,
    (Book, $$BooksTableReferences),
    Book,
    PrefetchHooks Function(
        {bool bookShelvesRefs,
        bool readingProgressesRefs,
        bool annotationsRefs,
        bool stickyNotesRefs,
        bool bookmarksRefs,
        bool documentChunksRefs,
        bool bookTagsRefs,
        bool ttsAudioCachesRefs,
        bool focusSessionsRefs})> {
  $$BooksTableTableManager(_$AppDatabase db, $BooksTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BooksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BooksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BooksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> title = const Value.absent(),
            Value<String?> author = const Value.absent(),
            Value<String> fileHash = const Value.absent(),
            Value<String?> localPdfPath = const Value.absent(),
            Value<String?> coverImagePath = const Value.absent(),
            Value<String> spineColorHex = const Value.absent(),
            Value<int> pageCount = const Value.absent(),
            Value<String> readingStatus = const Value.absent(),
            Value<String?> aiSummary = const Value.absent(),
            Value<String> indexingStatus = const Value.absent(),
            Value<String?> cloudProvider = const Value.absent(),
            Value<String?> cloudFileId = const Value.absent(),
            Value<String?> seriesName = const Value.absent(),
            Value<int?> seriesIndex = const Value.absent(),
            Value<bool> isFavorite = const Value.absent(),
            Value<bool> isToRead = const Value.absent(),
            Value<String?> preferredTtsLanguage = const Value.absent(),
            Value<bool> isDownloaded = const Value.absent(),
            Value<int> addedAt = const Value.absent(),
            Value<int> updatedAt = const Value.absent(),
            Value<int?> deletedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              BooksCompanion(
            id: id,
            title: title,
            author: author,
            fileHash: fileHash,
            localPdfPath: localPdfPath,
            coverImagePath: coverImagePath,
            spineColorHex: spineColorHex,
            pageCount: pageCount,
            readingStatus: readingStatus,
            aiSummary: aiSummary,
            indexingStatus: indexingStatus,
            cloudProvider: cloudProvider,
            cloudFileId: cloudFileId,
            seriesName: seriesName,
            seriesIndex: seriesIndex,
            isFavorite: isFavorite,
            isToRead: isToRead,
            preferredTtsLanguage: preferredTtsLanguage,
            isDownloaded: isDownloaded,
            addedAt: addedAt,
            updatedAt: updatedAt,
            deletedAt: deletedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String title,
            Value<String?> author = const Value.absent(),
            required String fileHash,
            Value<String?> localPdfPath = const Value.absent(),
            Value<String?> coverImagePath = const Value.absent(),
            required String spineColorHex,
            Value<int> pageCount = const Value.absent(),
            Value<String> readingStatus = const Value.absent(),
            Value<String?> aiSummary = const Value.absent(),
            Value<String> indexingStatus = const Value.absent(),
            Value<String?> cloudProvider = const Value.absent(),
            Value<String?> cloudFileId = const Value.absent(),
            Value<String?> seriesName = const Value.absent(),
            Value<int?> seriesIndex = const Value.absent(),
            Value<bool> isFavorite = const Value.absent(),
            Value<bool> isToRead = const Value.absent(),
            Value<String?> preferredTtsLanguage = const Value.absent(),
            Value<bool> isDownloaded = const Value.absent(),
            required int addedAt,
            required int updatedAt,
            Value<int?> deletedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              BooksCompanion.insert(
            id: id,
            title: title,
            author: author,
            fileHash: fileHash,
            localPdfPath: localPdfPath,
            coverImagePath: coverImagePath,
            spineColorHex: spineColorHex,
            pageCount: pageCount,
            readingStatus: readingStatus,
            aiSummary: aiSummary,
            indexingStatus: indexingStatus,
            cloudProvider: cloudProvider,
            cloudFileId: cloudFileId,
            seriesName: seriesName,
            seriesIndex: seriesIndex,
            isFavorite: isFavorite,
            isToRead: isToRead,
            preferredTtsLanguage: preferredTtsLanguage,
            isDownloaded: isDownloaded,
            addedAt: addedAt,
            updatedAt: updatedAt,
            deletedAt: deletedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$BooksTable, Book>(table),
                    $$BooksTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: (
              {bookShelvesRefs = false,
              readingProgressesRefs = false,
              annotationsRefs = false,
              stickyNotesRefs = false,
              bookmarksRefs = false,
              documentChunksRefs = false,
              bookTagsRefs = false,
              ttsAudioCachesRefs = false,
              focusSessionsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (bookShelvesRefs) db.bookShelves,
                if (readingProgressesRefs) db.readingProgresses,
                if (annotationsRefs) db.annotations,
                if (stickyNotesRefs) db.stickyNotes,
                if (bookmarksRefs) db.bookmarks,
                if (documentChunksRefs) db.documentChunks,
                if (bookTagsRefs) db.bookTags,
                if (ttsAudioCachesRefs) db.ttsAudioCaches,
                if (focusSessionsRefs) db.focusSessions
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (bookShelvesRefs)
                    await $_getPrefetchedDataByColumns<Book, $BooksTable,
                            BookShelf, $BookShelvesTable>(
                        currentTable: table,
                        referencedTable:
                            $$BooksTableReferences._bookShelvesRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$BooksTableReferences(db, table, p0)
                                .bookShelvesRefs,
                        currentColumn: 'id',
                        referencedColumn: 'book_id',
                        typedResults: items),
                  if (readingProgressesRefs)
                    await $_getPrefetchedDataByColumns<Book, $BooksTable,
                            ReadingProgress, $ReadingProgressesTable>(
                        currentTable: table,
                        referencedTable: $$BooksTableReferences
                            ._readingProgressesRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$BooksTableReferences(db, table, p0)
                                .readingProgressesRefs,
                        currentColumn: 'id',
                        referencedColumn: 'book_id',
                        typedResults: items),
                  if (annotationsRefs)
                    await $_getPrefetchedDataByColumns<Book, $BooksTable,
                            Annotation, $AnnotationsTable>(
                        currentTable: table,
                        referencedTable:
                            $$BooksTableReferences._annotationsRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$BooksTableReferences(db, table, p0)
                                .annotationsRefs,
                        currentColumn: 'id',
                        referencedColumn: 'book_id',
                        typedResults: items),
                  if (stickyNotesRefs)
                    await $_getPrefetchedDataByColumns<Book, $BooksTable,
                            StickyNote, $StickyNotesTable>(
                        currentTable: table,
                        referencedTable:
                            $$BooksTableReferences._stickyNotesRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$BooksTableReferences(db, table, p0)
                                .stickyNotesRefs,
                        currentColumn: 'id',
                        referencedColumn: 'book_id',
                        typedResults: items),
                  if (bookmarksRefs)
                    await $_getPrefetchedDataByColumns<Book, $BooksTable,
                            Bookmark, $BookmarksTable>(
                        currentTable: table,
                        referencedTable:
                            $$BooksTableReferences._bookmarksRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$BooksTableReferences(db, table, p0).bookmarksRefs,
                        currentColumn: 'id',
                        referencedColumn: 'book_id',
                        typedResults: items),
                  if (documentChunksRefs)
                    await $_getPrefetchedDataByColumns<Book, $BooksTable,
                            DocumentChunk, $DocumentChunksTable>(
                        currentTable: table,
                        referencedTable:
                            $$BooksTableReferences._documentChunksRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$BooksTableReferences(db, table, p0)
                                .documentChunksRefs,
                        currentColumn: 'id',
                        referencedColumn: 'book_id',
                        typedResults: items),
                  if (bookTagsRefs)
                    await $_getPrefetchedDataByColumns<Book, $BooksTable,
                            BookTag, $BookTagsTable>(
                        currentTable: table,
                        referencedTable:
                            $$BooksTableReferences._bookTagsRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$BooksTableReferences(db, table, p0).bookTagsRefs,
                        currentColumn: 'id',
                        referencedColumn: 'book_id',
                        typedResults: items),
                  if (ttsAudioCachesRefs)
                    await $_getPrefetchedDataByColumns<Book, $BooksTable,
                            TtsAudioCache, $TtsAudioCachesTable>(
                        currentTable: table,
                        referencedTable:
                            $$BooksTableReferences._ttsAudioCachesRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$BooksTableReferences(db, table, p0)
                                .ttsAudioCachesRefs,
                        currentColumn: 'id',
                        referencedColumn: 'book_id',
                        typedResults: items),
                  if (focusSessionsRefs)
                    await $_getPrefetchedDataByColumns<Book, $BooksTable,
                            FocusSession, $FocusSessionsTable>(
                        currentTable: table,
                        referencedTable:
                            $$BooksTableReferences._focusSessionsRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$BooksTableReferences(db, table, p0)
                                .focusSessionsRefs,
                        currentColumn: 'id',
                        referencedColumn: 'book_id',
                        typedResults: items)
                ];
              },
            );
          },
        ));
}

typedef $$BooksTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $BooksTable,
    Book,
    $$BooksTableFilterComposer,
    $$BooksTableOrderingComposer,
    $$BooksTableAnnotationComposer,
    $$BooksTableCreateCompanionBuilder,
    $$BooksTableUpdateCompanionBuilder,
    (Book, $$BooksTableReferences),
    Book,
    PrefetchHooks Function(
        {bool bookShelvesRefs,
        bool readingProgressesRefs,
        bool annotationsRefs,
        bool stickyNotesRefs,
        bool bookmarksRefs,
        bool documentChunksRefs,
        bool bookTagsRefs,
        bool ttsAudioCachesRefs,
        bool focusSessionsRefs})>;
typedef $$ShelvesTableCreateCompanionBuilder = ShelvesCompanion Function({
  required String id,
  required String name,
  Value<bool> isAiGenerated,
  Value<int> sortOrder,
  required int updatedAt,
  Value<int> rowid,
});
typedef $$ShelvesTableUpdateCompanionBuilder = ShelvesCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<bool> isAiGenerated,
  Value<int> sortOrder,
  Value<int> updatedAt,
  Value<int> rowid,
});

final class $$ShelvesTableReferences
    extends BaseReferences<_$AppDatabase, $ShelvesTable, Shelf> {
  $$ShelvesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$BookShelvesTable, List<BookShelf>>
      _bookShelvesRefsTable(_$AppDatabase db) =>
          MultiTypedResultKey.fromTable(db.bookShelves,
              aliasName: 'shelves__id__book_shelves__shelf_id');

  $$BookShelvesTableProcessedTableManager get bookShelvesRefs {
    final manager = $$BookShelvesTableTableManager($_db, $_db.bookShelves)
        .filter((f) => f.shelfId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_bookShelvesRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$ShelvesTableFilterComposer
    extends Composer<_$AppDatabase, $ShelvesTable> {
  $$ShelvesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isAiGenerated => $composableBuilder(
      column: $table.isAiGenerated, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get sortOrder => $composableBuilder(
      column: $table.sortOrder, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));

  Expression<bool> bookShelvesRefs(
      Expression<bool> Function($$BookShelvesTableFilterComposer f) f) {
    final $$BookShelvesTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.bookShelves,
        getReferencedColumn: (t) => t.shelfId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$BookShelvesTableFilterComposer(
              $db: $db,
              $table: $db.bookShelves,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$ShelvesTableOrderingComposer
    extends Composer<_$AppDatabase, $ShelvesTable> {
  $$ShelvesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isAiGenerated => $composableBuilder(
      column: $table.isAiGenerated,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get sortOrder => $composableBuilder(
      column: $table.sortOrder, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$ShelvesTableAnnotationComposer
    extends Composer<_$AppDatabase, $ShelvesTable> {
  $$ShelvesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<bool> get isAiGenerated => $composableBuilder(
      column: $table.isAiGenerated, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  Expression<T> bookShelvesRefs<T extends Object>(
      Expression<T> Function($$BookShelvesTableAnnotationComposer a) f) {
    final $$BookShelvesTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.bookShelves,
        getReferencedColumn: (t) => t.shelfId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$BookShelvesTableAnnotationComposer(
              $db: $db,
              $table: $db.bookShelves,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$ShelvesTableTableManager extends RootTableManager<
    _$AppDatabase,
    $ShelvesTable,
    Shelf,
    $$ShelvesTableFilterComposer,
    $$ShelvesTableOrderingComposer,
    $$ShelvesTableAnnotationComposer,
    $$ShelvesTableCreateCompanionBuilder,
    $$ShelvesTableUpdateCompanionBuilder,
    (Shelf, $$ShelvesTableReferences),
    Shelf,
    PrefetchHooks Function({bool bookShelvesRefs})> {
  $$ShelvesTableTableManager(_$AppDatabase db, $ShelvesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ShelvesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ShelvesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ShelvesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<bool> isAiGenerated = const Value.absent(),
            Value<int> sortOrder = const Value.absent(),
            Value<int> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              ShelvesCompanion(
            id: id,
            name: name,
            isAiGenerated: isAiGenerated,
            sortOrder: sortOrder,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String name,
            Value<bool> isAiGenerated = const Value.absent(),
            Value<int> sortOrder = const Value.absent(),
            required int updatedAt,
            Value<int> rowid = const Value.absent(),
          }) =>
              ShelvesCompanion.insert(
            id: id,
            name: name,
            isAiGenerated: isAiGenerated,
            sortOrder: sortOrder,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$ShelvesTable, Shelf>(table),
                    $$ShelvesTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({bookShelvesRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (bookShelvesRefs) db.bookShelves],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (bookShelvesRefs)
                    await $_getPrefetchedDataByColumns<Shelf, $ShelvesTable,
                            BookShelf, $BookShelvesTable>(
                        currentTable: table,
                        referencedTable:
                            $$ShelvesTableReferences._bookShelvesRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$ShelvesTableReferences(db, table, p0)
                                .bookShelvesRefs,
                        currentColumn: 'id',
                        referencedColumn: 'shelf_id',
                        typedResults: items)
                ];
              },
            );
          },
        ));
}

typedef $$ShelvesTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $ShelvesTable,
    Shelf,
    $$ShelvesTableFilterComposer,
    $$ShelvesTableOrderingComposer,
    $$ShelvesTableAnnotationComposer,
    $$ShelvesTableCreateCompanionBuilder,
    $$ShelvesTableUpdateCompanionBuilder,
    (Shelf, $$ShelvesTableReferences),
    Shelf,
    PrefetchHooks Function({bool bookShelvesRefs})>;
typedef $$BookShelvesTableCreateCompanionBuilder = BookShelvesCompanion
    Function({
  required String bookId,
  required String shelfId,
  Value<double> confidence,
  Value<int> rowid,
});
typedef $$BookShelvesTableUpdateCompanionBuilder = BookShelvesCompanion
    Function({
  Value<String> bookId,
  Value<String> shelfId,
  Value<double> confidence,
  Value<int> rowid,
});

final class $$BookShelvesTableReferences
    extends BaseReferences<_$AppDatabase, $BookShelvesTable, BookShelf> {
  $$BookShelvesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $BooksTable _bookIdTable(_$AppDatabase db) =>
      db.books.createAlias('book_shelves__book_id__books__id');

  $$BooksTableProcessedTableManager get bookId {
    final $_column = $_itemColumn<String>('book_id')!;

    final manager = $$BooksTableTableManager($_db, $_db.books)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_bookIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }

  static $ShelvesTable _shelfIdTable(_$AppDatabase db) =>
      db.shelves.createAlias('book_shelves__shelf_id__shelves__id');

  $$ShelvesTableProcessedTableManager get shelfId {
    final $_column = $_itemColumn<String>('shelf_id')!;

    final manager = $$ShelvesTableTableManager($_db, $_db.shelves)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_shelfIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$BookShelvesTableFilterComposer
    extends Composer<_$AppDatabase, $BookShelvesTable> {
  $$BookShelvesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<double> get confidence => $composableBuilder(
      column: $table.confidence, builder: (column) => ColumnFilters(column));

  $$BooksTableFilterComposer get bookId {
    final $$BooksTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.bookId,
        referencedTable: $db.books,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$BooksTableFilterComposer(
              $db: $db,
              $table: $db.books,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $$ShelvesTableFilterComposer get shelfId {
    final $$ShelvesTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.shelfId,
        referencedTable: $db.shelves,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$ShelvesTableFilterComposer(
              $db: $db,
              $table: $db.shelves,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$BookShelvesTableOrderingComposer
    extends Composer<_$AppDatabase, $BookShelvesTable> {
  $$BookShelvesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<double> get confidence => $composableBuilder(
      column: $table.confidence, builder: (column) => ColumnOrderings(column));

  $$BooksTableOrderingComposer get bookId {
    final $$BooksTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.bookId,
        referencedTable: $db.books,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$BooksTableOrderingComposer(
              $db: $db,
              $table: $db.books,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $$ShelvesTableOrderingComposer get shelfId {
    final $$ShelvesTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.shelfId,
        referencedTable: $db.shelves,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$ShelvesTableOrderingComposer(
              $db: $db,
              $table: $db.shelves,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$BookShelvesTableAnnotationComposer
    extends Composer<_$AppDatabase, $BookShelvesTable> {
  $$BookShelvesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<double> get confidence => $composableBuilder(
      column: $table.confidence, builder: (column) => column);

  $$BooksTableAnnotationComposer get bookId {
    final $$BooksTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.bookId,
        referencedTable: $db.books,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$BooksTableAnnotationComposer(
              $db: $db,
              $table: $db.books,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $$ShelvesTableAnnotationComposer get shelfId {
    final $$ShelvesTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.shelfId,
        referencedTable: $db.shelves,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$ShelvesTableAnnotationComposer(
              $db: $db,
              $table: $db.shelves,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$BookShelvesTableTableManager extends RootTableManager<
    _$AppDatabase,
    $BookShelvesTable,
    BookShelf,
    $$BookShelvesTableFilterComposer,
    $$BookShelvesTableOrderingComposer,
    $$BookShelvesTableAnnotationComposer,
    $$BookShelvesTableCreateCompanionBuilder,
    $$BookShelvesTableUpdateCompanionBuilder,
    (BookShelf, $$BookShelvesTableReferences),
    BookShelf,
    PrefetchHooks Function({bool bookId, bool shelfId})> {
  $$BookShelvesTableTableManager(_$AppDatabase db, $BookShelvesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BookShelvesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BookShelvesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BookShelvesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> bookId = const Value.absent(),
            Value<String> shelfId = const Value.absent(),
            Value<double> confidence = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              BookShelvesCompanion(
            bookId: bookId,
            shelfId: shelfId,
            confidence: confidence,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String bookId,
            required String shelfId,
            Value<double> confidence = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              BookShelvesCompanion.insert(
            bookId: bookId,
            shelfId: shelfId,
            confidence: confidence,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$BookShelvesTable, BookShelf>(table),
                    $$BookShelvesTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({bookId = false, shelfId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins: <
                  T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic>>(state) {
                if (bookId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.bookId,
                    referencedTable:
                        $$BookShelvesTableReferences._bookIdTable(db),
                    referencedColumn:
                        $$BookShelvesTableReferences._bookIdTable(db).id,
                  ) as T;
                }
                if (shelfId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.shelfId,
                    referencedTable:
                        $$BookShelvesTableReferences._shelfIdTable(db),
                    referencedColumn:
                        $$BookShelvesTableReferences._shelfIdTable(db).id,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ));
}

typedef $$BookShelvesTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $BookShelvesTable,
    BookShelf,
    $$BookShelvesTableFilterComposer,
    $$BookShelvesTableOrderingComposer,
    $$BookShelvesTableAnnotationComposer,
    $$BookShelvesTableCreateCompanionBuilder,
    $$BookShelvesTableUpdateCompanionBuilder,
    (BookShelf, $$BookShelvesTableReferences),
    BookShelf,
    PrefetchHooks Function({bool bookId, bool shelfId})>;
typedef $$ReadingProgressesTableCreateCompanionBuilder
    = ReadingProgressesCompanion Function({
  required String bookId,
  Value<int> currentPage,
  Value<int> furthestPage,
  Value<double> zoomScale,
  Value<double> viewportOffsetX,
  Value<double> viewportOffsetY,
  Value<int> totalReadingSeconds,
  Value<int?> lastTtsPage,
  Value<int?> lastTtsSegmentIndex,
  required int lastReadAt,
  required int updatedAt,
  Value<int> rowid,
});
typedef $$ReadingProgressesTableUpdateCompanionBuilder
    = ReadingProgressesCompanion Function({
  Value<String> bookId,
  Value<int> currentPage,
  Value<int> furthestPage,
  Value<double> zoomScale,
  Value<double> viewportOffsetX,
  Value<double> viewportOffsetY,
  Value<int> totalReadingSeconds,
  Value<int?> lastTtsPage,
  Value<int?> lastTtsSegmentIndex,
  Value<int> lastReadAt,
  Value<int> updatedAt,
  Value<int> rowid,
});

final class $$ReadingProgressesTableReferences extends BaseReferences<
    _$AppDatabase, $ReadingProgressesTable, ReadingProgress> {
  $$ReadingProgressesTableReferences(
      super.$_db, super.$_table, super.$_typedResult);

  static $BooksTable _bookIdTable(_$AppDatabase db) =>
      db.books.createAlias('reading_progresses__book_id__books__id');

  $$BooksTableProcessedTableManager get bookId {
    final $_column = $_itemColumn<String>('book_id')!;

    final manager = $$BooksTableTableManager($_db, $_db.books)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_bookIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$ReadingProgressesTableFilterComposer
    extends Composer<_$AppDatabase, $ReadingProgressesTable> {
  $$ReadingProgressesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get currentPage => $composableBuilder(
      column: $table.currentPage, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get furthestPage => $composableBuilder(
      column: $table.furthestPage, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get zoomScale => $composableBuilder(
      column: $table.zoomScale, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get viewportOffsetX => $composableBuilder(
      column: $table.viewportOffsetX,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get viewportOffsetY => $composableBuilder(
      column: $table.viewportOffsetY,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get totalReadingSeconds => $composableBuilder(
      column: $table.totalReadingSeconds,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get lastTtsPage => $composableBuilder(
      column: $table.lastTtsPage, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get lastTtsSegmentIndex => $composableBuilder(
      column: $table.lastTtsSegmentIndex,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get lastReadAt => $composableBuilder(
      column: $table.lastReadAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));

  $$BooksTableFilterComposer get bookId {
    final $$BooksTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.bookId,
        referencedTable: $db.books,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$BooksTableFilterComposer(
              $db: $db,
              $table: $db.books,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$ReadingProgressesTableOrderingComposer
    extends Composer<_$AppDatabase, $ReadingProgressesTable> {
  $$ReadingProgressesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get currentPage => $composableBuilder(
      column: $table.currentPage, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get furthestPage => $composableBuilder(
      column: $table.furthestPage,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get zoomScale => $composableBuilder(
      column: $table.zoomScale, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get viewportOffsetX => $composableBuilder(
      column: $table.viewportOffsetX,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get viewportOffsetY => $composableBuilder(
      column: $table.viewportOffsetY,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get totalReadingSeconds => $composableBuilder(
      column: $table.totalReadingSeconds,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get lastTtsPage => $composableBuilder(
      column: $table.lastTtsPage, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get lastTtsSegmentIndex => $composableBuilder(
      column: $table.lastTtsSegmentIndex,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get lastReadAt => $composableBuilder(
      column: $table.lastReadAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));

  $$BooksTableOrderingComposer get bookId {
    final $$BooksTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.bookId,
        referencedTable: $db.books,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$BooksTableOrderingComposer(
              $db: $db,
              $table: $db.books,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$ReadingProgressesTableAnnotationComposer
    extends Composer<_$AppDatabase, $ReadingProgressesTable> {
  $$ReadingProgressesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get currentPage => $composableBuilder(
      column: $table.currentPage, builder: (column) => column);

  GeneratedColumn<int> get furthestPage => $composableBuilder(
      column: $table.furthestPage, builder: (column) => column);

  GeneratedColumn<double> get zoomScale =>
      $composableBuilder(column: $table.zoomScale, builder: (column) => column);

  GeneratedColumn<double> get viewportOffsetX => $composableBuilder(
      column: $table.viewportOffsetX, builder: (column) => column);

  GeneratedColumn<double> get viewportOffsetY => $composableBuilder(
      column: $table.viewportOffsetY, builder: (column) => column);

  GeneratedColumn<int> get totalReadingSeconds => $composableBuilder(
      column: $table.totalReadingSeconds, builder: (column) => column);

  GeneratedColumn<int> get lastTtsPage => $composableBuilder(
      column: $table.lastTtsPage, builder: (column) => column);

  GeneratedColumn<int> get lastTtsSegmentIndex => $composableBuilder(
      column: $table.lastTtsSegmentIndex, builder: (column) => column);

  GeneratedColumn<int> get lastReadAt => $composableBuilder(
      column: $table.lastReadAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$BooksTableAnnotationComposer get bookId {
    final $$BooksTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.bookId,
        referencedTable: $db.books,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$BooksTableAnnotationComposer(
              $db: $db,
              $table: $db.books,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$ReadingProgressesTableTableManager extends RootTableManager<
    _$AppDatabase,
    $ReadingProgressesTable,
    ReadingProgress,
    $$ReadingProgressesTableFilterComposer,
    $$ReadingProgressesTableOrderingComposer,
    $$ReadingProgressesTableAnnotationComposer,
    $$ReadingProgressesTableCreateCompanionBuilder,
    $$ReadingProgressesTableUpdateCompanionBuilder,
    (ReadingProgress, $$ReadingProgressesTableReferences),
    ReadingProgress,
    PrefetchHooks Function({bool bookId})> {
  $$ReadingProgressesTableTableManager(
      _$AppDatabase db, $ReadingProgressesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ReadingProgressesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ReadingProgressesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ReadingProgressesTableAnnotationComposer(
                  $db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> bookId = const Value.absent(),
            Value<int> currentPage = const Value.absent(),
            Value<int> furthestPage = const Value.absent(),
            Value<double> zoomScale = const Value.absent(),
            Value<double> viewportOffsetX = const Value.absent(),
            Value<double> viewportOffsetY = const Value.absent(),
            Value<int> totalReadingSeconds = const Value.absent(),
            Value<int?> lastTtsPage = const Value.absent(),
            Value<int?> lastTtsSegmentIndex = const Value.absent(),
            Value<int> lastReadAt = const Value.absent(),
            Value<int> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              ReadingProgressesCompanion(
            bookId: bookId,
            currentPage: currentPage,
            furthestPage: furthestPage,
            zoomScale: zoomScale,
            viewportOffsetX: viewportOffsetX,
            viewportOffsetY: viewportOffsetY,
            totalReadingSeconds: totalReadingSeconds,
            lastTtsPage: lastTtsPage,
            lastTtsSegmentIndex: lastTtsSegmentIndex,
            lastReadAt: lastReadAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String bookId,
            Value<int> currentPage = const Value.absent(),
            Value<int> furthestPage = const Value.absent(),
            Value<double> zoomScale = const Value.absent(),
            Value<double> viewportOffsetX = const Value.absent(),
            Value<double> viewportOffsetY = const Value.absent(),
            Value<int> totalReadingSeconds = const Value.absent(),
            Value<int?> lastTtsPage = const Value.absent(),
            Value<int?> lastTtsSegmentIndex = const Value.absent(),
            required int lastReadAt,
            required int updatedAt,
            Value<int> rowid = const Value.absent(),
          }) =>
              ReadingProgressesCompanion.insert(
            bookId: bookId,
            currentPage: currentPage,
            furthestPage: furthestPage,
            zoomScale: zoomScale,
            viewportOffsetX: viewportOffsetX,
            viewportOffsetY: viewportOffsetY,
            totalReadingSeconds: totalReadingSeconds,
            lastTtsPage: lastTtsPage,
            lastTtsSegmentIndex: lastTtsSegmentIndex,
            lastReadAt: lastReadAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$ReadingProgressesTable, ReadingProgress>(
                        table),
                    $$ReadingProgressesTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({bookId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins: <
                  T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic>>(state) {
                if (bookId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.bookId,
                    referencedTable:
                        $$ReadingProgressesTableReferences._bookIdTable(db),
                    referencedColumn:
                        $$ReadingProgressesTableReferences._bookIdTable(db).id,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ));
}

typedef $$ReadingProgressesTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $ReadingProgressesTable,
    ReadingProgress,
    $$ReadingProgressesTableFilterComposer,
    $$ReadingProgressesTableOrderingComposer,
    $$ReadingProgressesTableAnnotationComposer,
    $$ReadingProgressesTableCreateCompanionBuilder,
    $$ReadingProgressesTableUpdateCompanionBuilder,
    (ReadingProgress, $$ReadingProgressesTableReferences),
    ReadingProgress,
    PrefetchHooks Function({bool bookId})>;
typedef $$AnnotationsTableCreateCompanionBuilder = AnnotationsCompanion
    Function({
  required String id,
  required String bookId,
  required int pageNumber,
  required String kind,
  required String colorHex,
  required double strokeWidth,
  Value<double> opacity,
  required String geometryJson,
  required double boundsMinX,
  required double boundsMinY,
  required double boundsMaxX,
  required double boundsMaxY,
  Value<String?> extractedText,
  required int createdAt,
  required int updatedAt,
  Value<int?> deletedAt,
  Value<int> rowid,
});
typedef $$AnnotationsTableUpdateCompanionBuilder = AnnotationsCompanion
    Function({
  Value<String> id,
  Value<String> bookId,
  Value<int> pageNumber,
  Value<String> kind,
  Value<String> colorHex,
  Value<double> strokeWidth,
  Value<double> opacity,
  Value<String> geometryJson,
  Value<double> boundsMinX,
  Value<double> boundsMinY,
  Value<double> boundsMaxX,
  Value<double> boundsMaxY,
  Value<String?> extractedText,
  Value<int> createdAt,
  Value<int> updatedAt,
  Value<int?> deletedAt,
  Value<int> rowid,
});

final class $$AnnotationsTableReferences
    extends BaseReferences<_$AppDatabase, $AnnotationsTable, Annotation> {
  $$AnnotationsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $BooksTable _bookIdTable(_$AppDatabase db) =>
      db.books.createAlias('annotations__book_id__books__id');

  $$BooksTableProcessedTableManager get bookId {
    final $_column = $_itemColumn<String>('book_id')!;

    final manager = $$BooksTableTableManager($_db, $_db.books)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_bookIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }

  static MultiTypedResultKey<$StickyNotesTable, List<StickyNote>>
      _stickyNotesRefsTable(_$AppDatabase db) =>
          MultiTypedResultKey.fromTable(db.stickyNotes,
              aliasName: 'annotations__id__sticky_notes__anchor_annotation_id');

  $$StickyNotesTableProcessedTableManager get stickyNotesRefs {
    final manager = $$StickyNotesTableTableManager($_db, $_db.stickyNotes)
        .filter((f) =>
            f.anchorAnnotationId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_stickyNotesRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$AnnotationsTableFilterComposer
    extends Composer<_$AppDatabase, $AnnotationsTable> {
  $$AnnotationsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get pageNumber => $composableBuilder(
      column: $table.pageNumber, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get kind => $composableBuilder(
      column: $table.kind, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get colorHex => $composableBuilder(
      column: $table.colorHex, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get strokeWidth => $composableBuilder(
      column: $table.strokeWidth, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get opacity => $composableBuilder(
      column: $table.opacity, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get geometryJson => $composableBuilder(
      column: $table.geometryJson, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get boundsMinX => $composableBuilder(
      column: $table.boundsMinX, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get boundsMinY => $composableBuilder(
      column: $table.boundsMinY, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get boundsMaxX => $composableBuilder(
      column: $table.boundsMaxX, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get boundsMaxY => $composableBuilder(
      column: $table.boundsMaxY, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get extractedText => $composableBuilder(
      column: $table.extractedText, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get deletedAt => $composableBuilder(
      column: $table.deletedAt, builder: (column) => ColumnFilters(column));

  $$BooksTableFilterComposer get bookId {
    final $$BooksTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.bookId,
        referencedTable: $db.books,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$BooksTableFilterComposer(
              $db: $db,
              $table: $db.books,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  Expression<bool> stickyNotesRefs(
      Expression<bool> Function($$StickyNotesTableFilterComposer f) f) {
    final $$StickyNotesTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.stickyNotes,
        getReferencedColumn: (t) => t.anchorAnnotationId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$StickyNotesTableFilterComposer(
              $db: $db,
              $table: $db.stickyNotes,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$AnnotationsTableOrderingComposer
    extends Composer<_$AppDatabase, $AnnotationsTable> {
  $$AnnotationsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get pageNumber => $composableBuilder(
      column: $table.pageNumber, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get kind => $composableBuilder(
      column: $table.kind, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get colorHex => $composableBuilder(
      column: $table.colorHex, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get strokeWidth => $composableBuilder(
      column: $table.strokeWidth, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get opacity => $composableBuilder(
      column: $table.opacity, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get geometryJson => $composableBuilder(
      column: $table.geometryJson,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get boundsMinX => $composableBuilder(
      column: $table.boundsMinX, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get boundsMinY => $composableBuilder(
      column: $table.boundsMinY, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get boundsMaxX => $composableBuilder(
      column: $table.boundsMaxX, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get boundsMaxY => $composableBuilder(
      column: $table.boundsMaxY, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get extractedText => $composableBuilder(
      column: $table.extractedText,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get deletedAt => $composableBuilder(
      column: $table.deletedAt, builder: (column) => ColumnOrderings(column));

  $$BooksTableOrderingComposer get bookId {
    final $$BooksTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.bookId,
        referencedTable: $db.books,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$BooksTableOrderingComposer(
              $db: $db,
              $table: $db.books,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$AnnotationsTableAnnotationComposer
    extends Composer<_$AppDatabase, $AnnotationsTable> {
  $$AnnotationsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get pageNumber => $composableBuilder(
      column: $table.pageNumber, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get colorHex =>
      $composableBuilder(column: $table.colorHex, builder: (column) => column);

  GeneratedColumn<double> get strokeWidth => $composableBuilder(
      column: $table.strokeWidth, builder: (column) => column);

  GeneratedColumn<double> get opacity =>
      $composableBuilder(column: $table.opacity, builder: (column) => column);

  GeneratedColumn<String> get geometryJson => $composableBuilder(
      column: $table.geometryJson, builder: (column) => column);

  GeneratedColumn<double> get boundsMinX => $composableBuilder(
      column: $table.boundsMinX, builder: (column) => column);

  GeneratedColumn<double> get boundsMinY => $composableBuilder(
      column: $table.boundsMinY, builder: (column) => column);

  GeneratedColumn<double> get boundsMaxX => $composableBuilder(
      column: $table.boundsMaxX, builder: (column) => column);

  GeneratedColumn<double> get boundsMaxY => $composableBuilder(
      column: $table.boundsMaxY, builder: (column) => column);

  GeneratedColumn<String> get extractedText => $composableBuilder(
      column: $table.extractedText, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  $$BooksTableAnnotationComposer get bookId {
    final $$BooksTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.bookId,
        referencedTable: $db.books,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$BooksTableAnnotationComposer(
              $db: $db,
              $table: $db.books,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  Expression<T> stickyNotesRefs<T extends Object>(
      Expression<T> Function($$StickyNotesTableAnnotationComposer a) f) {
    final $$StickyNotesTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.stickyNotes,
        getReferencedColumn: (t) => t.anchorAnnotationId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$StickyNotesTableAnnotationComposer(
              $db: $db,
              $table: $db.stickyNotes,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$AnnotationsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $AnnotationsTable,
    Annotation,
    $$AnnotationsTableFilterComposer,
    $$AnnotationsTableOrderingComposer,
    $$AnnotationsTableAnnotationComposer,
    $$AnnotationsTableCreateCompanionBuilder,
    $$AnnotationsTableUpdateCompanionBuilder,
    (Annotation, $$AnnotationsTableReferences),
    Annotation,
    PrefetchHooks Function({bool bookId, bool stickyNotesRefs})> {
  $$AnnotationsTableTableManager(_$AppDatabase db, $AnnotationsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AnnotationsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AnnotationsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AnnotationsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> bookId = const Value.absent(),
            Value<int> pageNumber = const Value.absent(),
            Value<String> kind = const Value.absent(),
            Value<String> colorHex = const Value.absent(),
            Value<double> strokeWidth = const Value.absent(),
            Value<double> opacity = const Value.absent(),
            Value<String> geometryJson = const Value.absent(),
            Value<double> boundsMinX = const Value.absent(),
            Value<double> boundsMinY = const Value.absent(),
            Value<double> boundsMaxX = const Value.absent(),
            Value<double> boundsMaxY = const Value.absent(),
            Value<String?> extractedText = const Value.absent(),
            Value<int> createdAt = const Value.absent(),
            Value<int> updatedAt = const Value.absent(),
            Value<int?> deletedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              AnnotationsCompanion(
            id: id,
            bookId: bookId,
            pageNumber: pageNumber,
            kind: kind,
            colorHex: colorHex,
            strokeWidth: strokeWidth,
            opacity: opacity,
            geometryJson: geometryJson,
            boundsMinX: boundsMinX,
            boundsMinY: boundsMinY,
            boundsMaxX: boundsMaxX,
            boundsMaxY: boundsMaxY,
            extractedText: extractedText,
            createdAt: createdAt,
            updatedAt: updatedAt,
            deletedAt: deletedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String bookId,
            required int pageNumber,
            required String kind,
            required String colorHex,
            required double strokeWidth,
            Value<double> opacity = const Value.absent(),
            required String geometryJson,
            required double boundsMinX,
            required double boundsMinY,
            required double boundsMaxX,
            required double boundsMaxY,
            Value<String?> extractedText = const Value.absent(),
            required int createdAt,
            required int updatedAt,
            Value<int?> deletedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              AnnotationsCompanion.insert(
            id: id,
            bookId: bookId,
            pageNumber: pageNumber,
            kind: kind,
            colorHex: colorHex,
            strokeWidth: strokeWidth,
            opacity: opacity,
            geometryJson: geometryJson,
            boundsMinX: boundsMinX,
            boundsMinY: boundsMinY,
            boundsMaxX: boundsMaxX,
            boundsMaxY: boundsMaxY,
            extractedText: extractedText,
            createdAt: createdAt,
            updatedAt: updatedAt,
            deletedAt: deletedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$AnnotationsTable, Annotation>(table),
                    $$AnnotationsTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({bookId = false, stickyNotesRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (stickyNotesRefs) db.stickyNotes],
              addJoins: <
                  T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic>>(state) {
                if (bookId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.bookId,
                    referencedTable:
                        $$AnnotationsTableReferences._bookIdTable(db),
                    referencedColumn:
                        $$AnnotationsTableReferences._bookIdTable(db).id,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [
                  if (stickyNotesRefs)
                    await $_getPrefetchedDataByColumns<Annotation,
                            $AnnotationsTable, StickyNote, $StickyNotesTable>(
                        currentTable: table,
                        referencedTable: $$AnnotationsTableReferences
                            ._stickyNotesRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$AnnotationsTableReferences(db, table, p0)
                                .stickyNotesRefs,
                        currentColumn: 'id',
                        referencedColumn: 'anchor_annotation_id',
                        typedResults: items)
                ];
              },
            );
          },
        ));
}

typedef $$AnnotationsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $AnnotationsTable,
    Annotation,
    $$AnnotationsTableFilterComposer,
    $$AnnotationsTableOrderingComposer,
    $$AnnotationsTableAnnotationComposer,
    $$AnnotationsTableCreateCompanionBuilder,
    $$AnnotationsTableUpdateCompanionBuilder,
    (Annotation, $$AnnotationsTableReferences),
    Annotation,
    PrefetchHooks Function({bool bookId, bool stickyNotesRefs})>;
typedef $$StickyNotesTableCreateCompanionBuilder = StickyNotesCompanion
    Function({
  required String id,
  required String bookId,
  required int pageNumber,
  Value<String?> anchorAnnotationId,
  required double relX,
  required double relY,
  required String colorHex,
  required String content,
  required int createdAt,
  required int updatedAt,
  Value<int?> deletedAt,
  Value<int> rowid,
});
typedef $$StickyNotesTableUpdateCompanionBuilder = StickyNotesCompanion
    Function({
  Value<String> id,
  Value<String> bookId,
  Value<int> pageNumber,
  Value<String?> anchorAnnotationId,
  Value<double> relX,
  Value<double> relY,
  Value<String> colorHex,
  Value<String> content,
  Value<int> createdAt,
  Value<int> updatedAt,
  Value<int?> deletedAt,
  Value<int> rowid,
});

final class $$StickyNotesTableReferences
    extends BaseReferences<_$AppDatabase, $StickyNotesTable, StickyNote> {
  $$StickyNotesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $BooksTable _bookIdTable(_$AppDatabase db) =>
      db.books.createAlias('sticky_notes__book_id__books__id');

  $$BooksTableProcessedTableManager get bookId {
    final $_column = $_itemColumn<String>('book_id')!;

    final manager = $$BooksTableTableManager($_db, $_db.books)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_bookIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }

  static $AnnotationsTable _anchorAnnotationIdTable(_$AppDatabase db) =>
      db.annotations
          .createAlias('sticky_notes__anchor_annotation_id__annotations__id');

  $$AnnotationsTableProcessedTableManager? get anchorAnnotationId {
    final $_column = $_itemColumn<String>('anchor_annotation_id');
    if ($_column == null) return null;
    final manager = $$AnnotationsTableTableManager($_db, $_db.annotations)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_anchorAnnotationIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$StickyNotesTableFilterComposer
    extends Composer<_$AppDatabase, $StickyNotesTable> {
  $$StickyNotesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get pageNumber => $composableBuilder(
      column: $table.pageNumber, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get relX => $composableBuilder(
      column: $table.relX, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get relY => $composableBuilder(
      column: $table.relY, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get colorHex => $composableBuilder(
      column: $table.colorHex, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get content => $composableBuilder(
      column: $table.content, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get deletedAt => $composableBuilder(
      column: $table.deletedAt, builder: (column) => ColumnFilters(column));

  $$BooksTableFilterComposer get bookId {
    final $$BooksTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.bookId,
        referencedTable: $db.books,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$BooksTableFilterComposer(
              $db: $db,
              $table: $db.books,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $$AnnotationsTableFilterComposer get anchorAnnotationId {
    final $$AnnotationsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.anchorAnnotationId,
        referencedTable: $db.annotations,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$AnnotationsTableFilterComposer(
              $db: $db,
              $table: $db.annotations,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$StickyNotesTableOrderingComposer
    extends Composer<_$AppDatabase, $StickyNotesTable> {
  $$StickyNotesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get pageNumber => $composableBuilder(
      column: $table.pageNumber, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get relX => $composableBuilder(
      column: $table.relX, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get relY => $composableBuilder(
      column: $table.relY, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get colorHex => $composableBuilder(
      column: $table.colorHex, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get content => $composableBuilder(
      column: $table.content, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get deletedAt => $composableBuilder(
      column: $table.deletedAt, builder: (column) => ColumnOrderings(column));

  $$BooksTableOrderingComposer get bookId {
    final $$BooksTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.bookId,
        referencedTable: $db.books,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$BooksTableOrderingComposer(
              $db: $db,
              $table: $db.books,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $$AnnotationsTableOrderingComposer get anchorAnnotationId {
    final $$AnnotationsTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.anchorAnnotationId,
        referencedTable: $db.annotations,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$AnnotationsTableOrderingComposer(
              $db: $db,
              $table: $db.annotations,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$StickyNotesTableAnnotationComposer
    extends Composer<_$AppDatabase, $StickyNotesTable> {
  $$StickyNotesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get pageNumber => $composableBuilder(
      column: $table.pageNumber, builder: (column) => column);

  GeneratedColumn<double> get relX =>
      $composableBuilder(column: $table.relX, builder: (column) => column);

  GeneratedColumn<double> get relY =>
      $composableBuilder(column: $table.relY, builder: (column) => column);

  GeneratedColumn<String> get colorHex =>
      $composableBuilder(column: $table.colorHex, builder: (column) => column);

  GeneratedColumn<String> get content =>
      $composableBuilder(column: $table.content, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  $$BooksTableAnnotationComposer get bookId {
    final $$BooksTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.bookId,
        referencedTable: $db.books,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$BooksTableAnnotationComposer(
              $db: $db,
              $table: $db.books,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $$AnnotationsTableAnnotationComposer get anchorAnnotationId {
    final $$AnnotationsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.anchorAnnotationId,
        referencedTable: $db.annotations,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$AnnotationsTableAnnotationComposer(
              $db: $db,
              $table: $db.annotations,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$StickyNotesTableTableManager extends RootTableManager<
    _$AppDatabase,
    $StickyNotesTable,
    StickyNote,
    $$StickyNotesTableFilterComposer,
    $$StickyNotesTableOrderingComposer,
    $$StickyNotesTableAnnotationComposer,
    $$StickyNotesTableCreateCompanionBuilder,
    $$StickyNotesTableUpdateCompanionBuilder,
    (StickyNote, $$StickyNotesTableReferences),
    StickyNote,
    PrefetchHooks Function({bool bookId, bool anchorAnnotationId})> {
  $$StickyNotesTableTableManager(_$AppDatabase db, $StickyNotesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StickyNotesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$StickyNotesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$StickyNotesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> bookId = const Value.absent(),
            Value<int> pageNumber = const Value.absent(),
            Value<String?> anchorAnnotationId = const Value.absent(),
            Value<double> relX = const Value.absent(),
            Value<double> relY = const Value.absent(),
            Value<String> colorHex = const Value.absent(),
            Value<String> content = const Value.absent(),
            Value<int> createdAt = const Value.absent(),
            Value<int> updatedAt = const Value.absent(),
            Value<int?> deletedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              StickyNotesCompanion(
            id: id,
            bookId: bookId,
            pageNumber: pageNumber,
            anchorAnnotationId: anchorAnnotationId,
            relX: relX,
            relY: relY,
            colorHex: colorHex,
            content: content,
            createdAt: createdAt,
            updatedAt: updatedAt,
            deletedAt: deletedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String bookId,
            required int pageNumber,
            Value<String?> anchorAnnotationId = const Value.absent(),
            required double relX,
            required double relY,
            required String colorHex,
            required String content,
            required int createdAt,
            required int updatedAt,
            Value<int?> deletedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              StickyNotesCompanion.insert(
            id: id,
            bookId: bookId,
            pageNumber: pageNumber,
            anchorAnnotationId: anchorAnnotationId,
            relX: relX,
            relY: relY,
            colorHex: colorHex,
            content: content,
            createdAt: createdAt,
            updatedAt: updatedAt,
            deletedAt: deletedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$StickyNotesTable, StickyNote>(table),
                    $$StickyNotesTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: (
              {bookId = false, anchorAnnotationId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins: <
                  T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic>>(state) {
                if (bookId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.bookId,
                    referencedTable:
                        $$StickyNotesTableReferences._bookIdTable(db),
                    referencedColumn:
                        $$StickyNotesTableReferences._bookIdTable(db).id,
                  ) as T;
                }
                if (anchorAnnotationId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.anchorAnnotationId,
                    referencedTable: $$StickyNotesTableReferences
                        ._anchorAnnotationIdTable(db),
                    referencedColumn: $$StickyNotesTableReferences
                        ._anchorAnnotationIdTable(db)
                        .id,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ));
}

typedef $$StickyNotesTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $StickyNotesTable,
    StickyNote,
    $$StickyNotesTableFilterComposer,
    $$StickyNotesTableOrderingComposer,
    $$StickyNotesTableAnnotationComposer,
    $$StickyNotesTableCreateCompanionBuilder,
    $$StickyNotesTableUpdateCompanionBuilder,
    (StickyNote, $$StickyNotesTableReferences),
    StickyNote,
    PrefetchHooks Function({bool bookId, bool anchorAnnotationId})>;
typedef $$BookmarksTableCreateCompanionBuilder = BookmarksCompanion Function({
  required String id,
  required String bookId,
  required int pageNumber,
  required String label,
  Value<String?> note,
  required int createdAt,
  required int updatedAt,
  Value<int?> deletedAt,
  Value<int> rowid,
});
typedef $$BookmarksTableUpdateCompanionBuilder = BookmarksCompanion Function({
  Value<String> id,
  Value<String> bookId,
  Value<int> pageNumber,
  Value<String> label,
  Value<String?> note,
  Value<int> createdAt,
  Value<int> updatedAt,
  Value<int?> deletedAt,
  Value<int> rowid,
});

final class $$BookmarksTableReferences
    extends BaseReferences<_$AppDatabase, $BookmarksTable, Bookmark> {
  $$BookmarksTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $BooksTable _bookIdTable(_$AppDatabase db) =>
      db.books.createAlias('bookmarks__book_id__books__id');

  $$BooksTableProcessedTableManager get bookId {
    final $_column = $_itemColumn<String>('book_id')!;

    final manager = $$BooksTableTableManager($_db, $_db.books)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_bookIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$BookmarksTableFilterComposer
    extends Composer<_$AppDatabase, $BookmarksTable> {
  $$BookmarksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get pageNumber => $composableBuilder(
      column: $table.pageNumber, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get label => $composableBuilder(
      column: $table.label, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get note => $composableBuilder(
      column: $table.note, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get deletedAt => $composableBuilder(
      column: $table.deletedAt, builder: (column) => ColumnFilters(column));

  $$BooksTableFilterComposer get bookId {
    final $$BooksTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.bookId,
        referencedTable: $db.books,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$BooksTableFilterComposer(
              $db: $db,
              $table: $db.books,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$BookmarksTableOrderingComposer
    extends Composer<_$AppDatabase, $BookmarksTable> {
  $$BookmarksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get pageNumber => $composableBuilder(
      column: $table.pageNumber, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get label => $composableBuilder(
      column: $table.label, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get note => $composableBuilder(
      column: $table.note, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get deletedAt => $composableBuilder(
      column: $table.deletedAt, builder: (column) => ColumnOrderings(column));

  $$BooksTableOrderingComposer get bookId {
    final $$BooksTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.bookId,
        referencedTable: $db.books,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$BooksTableOrderingComposer(
              $db: $db,
              $table: $db.books,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$BookmarksTableAnnotationComposer
    extends Composer<_$AppDatabase, $BookmarksTable> {
  $$BookmarksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get pageNumber => $composableBuilder(
      column: $table.pageNumber, builder: (column) => column);

  GeneratedColumn<String> get label =>
      $composableBuilder(column: $table.label, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  $$BooksTableAnnotationComposer get bookId {
    final $$BooksTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.bookId,
        referencedTable: $db.books,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$BooksTableAnnotationComposer(
              $db: $db,
              $table: $db.books,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$BookmarksTableTableManager extends RootTableManager<
    _$AppDatabase,
    $BookmarksTable,
    Bookmark,
    $$BookmarksTableFilterComposer,
    $$BookmarksTableOrderingComposer,
    $$BookmarksTableAnnotationComposer,
    $$BookmarksTableCreateCompanionBuilder,
    $$BookmarksTableUpdateCompanionBuilder,
    (Bookmark, $$BookmarksTableReferences),
    Bookmark,
    PrefetchHooks Function({bool bookId})> {
  $$BookmarksTableTableManager(_$AppDatabase db, $BookmarksTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BookmarksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BookmarksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BookmarksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> bookId = const Value.absent(),
            Value<int> pageNumber = const Value.absent(),
            Value<String> label = const Value.absent(),
            Value<String?> note = const Value.absent(),
            Value<int> createdAt = const Value.absent(),
            Value<int> updatedAt = const Value.absent(),
            Value<int?> deletedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              BookmarksCompanion(
            id: id,
            bookId: bookId,
            pageNumber: pageNumber,
            label: label,
            note: note,
            createdAt: createdAt,
            updatedAt: updatedAt,
            deletedAt: deletedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String bookId,
            required int pageNumber,
            required String label,
            Value<String?> note = const Value.absent(),
            required int createdAt,
            required int updatedAt,
            Value<int?> deletedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              BookmarksCompanion.insert(
            id: id,
            bookId: bookId,
            pageNumber: pageNumber,
            label: label,
            note: note,
            createdAt: createdAt,
            updatedAt: updatedAt,
            deletedAt: deletedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$BookmarksTable, Bookmark>(table),
                    $$BookmarksTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({bookId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins: <
                  T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic>>(state) {
                if (bookId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.bookId,
                    referencedTable:
                        $$BookmarksTableReferences._bookIdTable(db),
                    referencedColumn:
                        $$BookmarksTableReferences._bookIdTable(db).id,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ));
}

typedef $$BookmarksTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $BookmarksTable,
    Bookmark,
    $$BookmarksTableFilterComposer,
    $$BookmarksTableOrderingComposer,
    $$BookmarksTableAnnotationComposer,
    $$BookmarksTableCreateCompanionBuilder,
    $$BookmarksTableUpdateCompanionBuilder,
    (Bookmark, $$BookmarksTableReferences),
    Bookmark,
    PrefetchHooks Function({bool bookId})>;
typedef $$DocumentChunksTableCreateCompanionBuilder = DocumentChunksCompanion
    Function({
  Value<int> id,
  required String bookId,
  required int pageNumber,
  Value<String?> chapterTitle,
  required int chunkIndex,
  required String content,
  Value<Uint8List?> embeddingBlob,
  Value<String?> embeddingModel,
  required int createdAt,
});
typedef $$DocumentChunksTableUpdateCompanionBuilder = DocumentChunksCompanion
    Function({
  Value<int> id,
  Value<String> bookId,
  Value<int> pageNumber,
  Value<String?> chapterTitle,
  Value<int> chunkIndex,
  Value<String> content,
  Value<Uint8List?> embeddingBlob,
  Value<String?> embeddingModel,
  Value<int> createdAt,
});

final class $$DocumentChunksTableReferences
    extends BaseReferences<_$AppDatabase, $DocumentChunksTable, DocumentChunk> {
  $$DocumentChunksTableReferences(
      super.$_db, super.$_table, super.$_typedResult);

  static $BooksTable _bookIdTable(_$AppDatabase db) =>
      db.books.createAlias('document_chunks__book_id__books__id');

  $$BooksTableProcessedTableManager get bookId {
    final $_column = $_itemColumn<String>('book_id')!;

    final manager = $$BooksTableTableManager($_db, $_db.books)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_bookIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$DocumentChunksTableFilterComposer
    extends Composer<_$AppDatabase, $DocumentChunksTable> {
  $$DocumentChunksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get pageNumber => $composableBuilder(
      column: $table.pageNumber, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get chapterTitle => $composableBuilder(
      column: $table.chapterTitle, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get chunkIndex => $composableBuilder(
      column: $table.chunkIndex, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get content => $composableBuilder(
      column: $table.content, builder: (column) => ColumnFilters(column));

  ColumnFilters<Uint8List> get embeddingBlob => $composableBuilder(
      column: $table.embeddingBlob, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get embeddingModel => $composableBuilder(
      column: $table.embeddingModel,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  $$BooksTableFilterComposer get bookId {
    final $$BooksTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.bookId,
        referencedTable: $db.books,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$BooksTableFilterComposer(
              $db: $db,
              $table: $db.books,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$DocumentChunksTableOrderingComposer
    extends Composer<_$AppDatabase, $DocumentChunksTable> {
  $$DocumentChunksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get pageNumber => $composableBuilder(
      column: $table.pageNumber, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get chapterTitle => $composableBuilder(
      column: $table.chapterTitle,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get chunkIndex => $composableBuilder(
      column: $table.chunkIndex, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get content => $composableBuilder(
      column: $table.content, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<Uint8List> get embeddingBlob => $composableBuilder(
      column: $table.embeddingBlob,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get embeddingModel => $composableBuilder(
      column: $table.embeddingModel,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  $$BooksTableOrderingComposer get bookId {
    final $$BooksTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.bookId,
        referencedTable: $db.books,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$BooksTableOrderingComposer(
              $db: $db,
              $table: $db.books,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$DocumentChunksTableAnnotationComposer
    extends Composer<_$AppDatabase, $DocumentChunksTable> {
  $$DocumentChunksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get pageNumber => $composableBuilder(
      column: $table.pageNumber, builder: (column) => column);

  GeneratedColumn<String> get chapterTitle => $composableBuilder(
      column: $table.chapterTitle, builder: (column) => column);

  GeneratedColumn<int> get chunkIndex => $composableBuilder(
      column: $table.chunkIndex, builder: (column) => column);

  GeneratedColumn<String> get content =>
      $composableBuilder(column: $table.content, builder: (column) => column);

  GeneratedColumn<Uint8List> get embeddingBlob => $composableBuilder(
      column: $table.embeddingBlob, builder: (column) => column);

  GeneratedColumn<String> get embeddingModel => $composableBuilder(
      column: $table.embeddingModel, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$BooksTableAnnotationComposer get bookId {
    final $$BooksTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.bookId,
        referencedTable: $db.books,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$BooksTableAnnotationComposer(
              $db: $db,
              $table: $db.books,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$DocumentChunksTableTableManager extends RootTableManager<
    _$AppDatabase,
    $DocumentChunksTable,
    DocumentChunk,
    $$DocumentChunksTableFilterComposer,
    $$DocumentChunksTableOrderingComposer,
    $$DocumentChunksTableAnnotationComposer,
    $$DocumentChunksTableCreateCompanionBuilder,
    $$DocumentChunksTableUpdateCompanionBuilder,
    (DocumentChunk, $$DocumentChunksTableReferences),
    DocumentChunk,
    PrefetchHooks Function({bool bookId})> {
  $$DocumentChunksTableTableManager(
      _$AppDatabase db, $DocumentChunksTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DocumentChunksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DocumentChunksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DocumentChunksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> bookId = const Value.absent(),
            Value<int> pageNumber = const Value.absent(),
            Value<String?> chapterTitle = const Value.absent(),
            Value<int> chunkIndex = const Value.absent(),
            Value<String> content = const Value.absent(),
            Value<Uint8List?> embeddingBlob = const Value.absent(),
            Value<String?> embeddingModel = const Value.absent(),
            Value<int> createdAt = const Value.absent(),
          }) =>
              DocumentChunksCompanion(
            id: id,
            bookId: bookId,
            pageNumber: pageNumber,
            chapterTitle: chapterTitle,
            chunkIndex: chunkIndex,
            content: content,
            embeddingBlob: embeddingBlob,
            embeddingModel: embeddingModel,
            createdAt: createdAt,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String bookId,
            required int pageNumber,
            Value<String?> chapterTitle = const Value.absent(),
            required int chunkIndex,
            required String content,
            Value<Uint8List?> embeddingBlob = const Value.absent(),
            Value<String?> embeddingModel = const Value.absent(),
            required int createdAt,
          }) =>
              DocumentChunksCompanion.insert(
            id: id,
            bookId: bookId,
            pageNumber: pageNumber,
            chapterTitle: chapterTitle,
            chunkIndex: chunkIndex,
            content: content,
            embeddingBlob: embeddingBlob,
            embeddingModel: embeddingModel,
            createdAt: createdAt,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$DocumentChunksTable, DocumentChunk>(table),
                    $$DocumentChunksTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({bookId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins: <
                  T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic>>(state) {
                if (bookId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.bookId,
                    referencedTable:
                        $$DocumentChunksTableReferences._bookIdTable(db),
                    referencedColumn:
                        $$DocumentChunksTableReferences._bookIdTable(db).id,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ));
}

typedef $$DocumentChunksTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $DocumentChunksTable,
    DocumentChunk,
    $$DocumentChunksTableFilterComposer,
    $$DocumentChunksTableOrderingComposer,
    $$DocumentChunksTableAnnotationComposer,
    $$DocumentChunksTableCreateCompanionBuilder,
    $$DocumentChunksTableUpdateCompanionBuilder,
    (DocumentChunk, $$DocumentChunksTableReferences),
    DocumentChunk,
    PrefetchHooks Function({bool bookId})>;
typedef $$BookTagsTableCreateCompanionBuilder = BookTagsCompanion Function({
  required String bookId,
  required String tag,
  required String source,
  Value<int> rowid,
});
typedef $$BookTagsTableUpdateCompanionBuilder = BookTagsCompanion Function({
  Value<String> bookId,
  Value<String> tag,
  Value<String> source,
  Value<int> rowid,
});

final class $$BookTagsTableReferences
    extends BaseReferences<_$AppDatabase, $BookTagsTable, BookTag> {
  $$BookTagsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $BooksTable _bookIdTable(_$AppDatabase db) =>
      db.books.createAlias('book_tags__book_id__books__id');

  $$BooksTableProcessedTableManager get bookId {
    final $_column = $_itemColumn<String>('book_id')!;

    final manager = $$BooksTableTableManager($_db, $_db.books)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_bookIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$BookTagsTableFilterComposer
    extends Composer<_$AppDatabase, $BookTagsTable> {
  $$BookTagsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get tag => $composableBuilder(
      column: $table.tag, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get source => $composableBuilder(
      column: $table.source, builder: (column) => ColumnFilters(column));

  $$BooksTableFilterComposer get bookId {
    final $$BooksTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.bookId,
        referencedTable: $db.books,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$BooksTableFilterComposer(
              $db: $db,
              $table: $db.books,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$BookTagsTableOrderingComposer
    extends Composer<_$AppDatabase, $BookTagsTable> {
  $$BookTagsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get tag => $composableBuilder(
      column: $table.tag, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get source => $composableBuilder(
      column: $table.source, builder: (column) => ColumnOrderings(column));

  $$BooksTableOrderingComposer get bookId {
    final $$BooksTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.bookId,
        referencedTable: $db.books,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$BooksTableOrderingComposer(
              $db: $db,
              $table: $db.books,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$BookTagsTableAnnotationComposer
    extends Composer<_$AppDatabase, $BookTagsTable> {
  $$BookTagsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get tag =>
      $composableBuilder(column: $table.tag, builder: (column) => column);

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  $$BooksTableAnnotationComposer get bookId {
    final $$BooksTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.bookId,
        referencedTable: $db.books,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$BooksTableAnnotationComposer(
              $db: $db,
              $table: $db.books,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$BookTagsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $BookTagsTable,
    BookTag,
    $$BookTagsTableFilterComposer,
    $$BookTagsTableOrderingComposer,
    $$BookTagsTableAnnotationComposer,
    $$BookTagsTableCreateCompanionBuilder,
    $$BookTagsTableUpdateCompanionBuilder,
    (BookTag, $$BookTagsTableReferences),
    BookTag,
    PrefetchHooks Function({bool bookId})> {
  $$BookTagsTableTableManager(_$AppDatabase db, $BookTagsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BookTagsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BookTagsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BookTagsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> bookId = const Value.absent(),
            Value<String> tag = const Value.absent(),
            Value<String> source = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              BookTagsCompanion(
            bookId: bookId,
            tag: tag,
            source: source,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String bookId,
            required String tag,
            required String source,
            Value<int> rowid = const Value.absent(),
          }) =>
              BookTagsCompanion.insert(
            bookId: bookId,
            tag: tag,
            source: source,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$BookTagsTable, BookTag>(table),
                    $$BookTagsTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({bookId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins: <
                  T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic>>(state) {
                if (bookId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.bookId,
                    referencedTable: $$BookTagsTableReferences._bookIdTable(db),
                    referencedColumn:
                        $$BookTagsTableReferences._bookIdTable(db).id,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ));
}

typedef $$BookTagsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $BookTagsTable,
    BookTag,
    $$BookTagsTableFilterComposer,
    $$BookTagsTableOrderingComposer,
    $$BookTagsTableAnnotationComposer,
    $$BookTagsTableCreateCompanionBuilder,
    $$BookTagsTableUpdateCompanionBuilder,
    (BookTag, $$BookTagsTableReferences),
    BookTag,
    PrefetchHooks Function({bool bookId})>;
typedef $$TtsAudioCachesTableCreateCompanionBuilder = TtsAudioCachesCompanion
    Function({
  required String cacheKey,
  required String bookId,
  required int pageNumber,
  required String voiceProfileId,
  required String localAudioPath,
  required int durationMs,
  required int lastAccessedAt,
  Value<int> rowid,
});
typedef $$TtsAudioCachesTableUpdateCompanionBuilder = TtsAudioCachesCompanion
    Function({
  Value<String> cacheKey,
  Value<String> bookId,
  Value<int> pageNumber,
  Value<String> voiceProfileId,
  Value<String> localAudioPath,
  Value<int> durationMs,
  Value<int> lastAccessedAt,
  Value<int> rowid,
});

final class $$TtsAudioCachesTableReferences
    extends BaseReferences<_$AppDatabase, $TtsAudioCachesTable, TtsAudioCache> {
  $$TtsAudioCachesTableReferences(
      super.$_db, super.$_table, super.$_typedResult);

  static $BooksTable _bookIdTable(_$AppDatabase db) =>
      db.books.createAlias('tts_audio_caches__book_id__books__id');

  $$BooksTableProcessedTableManager get bookId {
    final $_column = $_itemColumn<String>('book_id')!;

    final manager = $$BooksTableTableManager($_db, $_db.books)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_bookIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$TtsAudioCachesTableFilterComposer
    extends Composer<_$AppDatabase, $TtsAudioCachesTable> {
  $$TtsAudioCachesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get cacheKey => $composableBuilder(
      column: $table.cacheKey, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get pageNumber => $composableBuilder(
      column: $table.pageNumber, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get voiceProfileId => $composableBuilder(
      column: $table.voiceProfileId,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get localAudioPath => $composableBuilder(
      column: $table.localAudioPath,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get durationMs => $composableBuilder(
      column: $table.durationMs, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get lastAccessedAt => $composableBuilder(
      column: $table.lastAccessedAt,
      builder: (column) => ColumnFilters(column));

  $$BooksTableFilterComposer get bookId {
    final $$BooksTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.bookId,
        referencedTable: $db.books,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$BooksTableFilterComposer(
              $db: $db,
              $table: $db.books,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$TtsAudioCachesTableOrderingComposer
    extends Composer<_$AppDatabase, $TtsAudioCachesTable> {
  $$TtsAudioCachesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get cacheKey => $composableBuilder(
      column: $table.cacheKey, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get pageNumber => $composableBuilder(
      column: $table.pageNumber, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get voiceProfileId => $composableBuilder(
      column: $table.voiceProfileId,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get localAudioPath => $composableBuilder(
      column: $table.localAudioPath,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get durationMs => $composableBuilder(
      column: $table.durationMs, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get lastAccessedAt => $composableBuilder(
      column: $table.lastAccessedAt,
      builder: (column) => ColumnOrderings(column));

  $$BooksTableOrderingComposer get bookId {
    final $$BooksTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.bookId,
        referencedTable: $db.books,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$BooksTableOrderingComposer(
              $db: $db,
              $table: $db.books,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$TtsAudioCachesTableAnnotationComposer
    extends Composer<_$AppDatabase, $TtsAudioCachesTable> {
  $$TtsAudioCachesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get cacheKey =>
      $composableBuilder(column: $table.cacheKey, builder: (column) => column);

  GeneratedColumn<int> get pageNumber => $composableBuilder(
      column: $table.pageNumber, builder: (column) => column);

  GeneratedColumn<String> get voiceProfileId => $composableBuilder(
      column: $table.voiceProfileId, builder: (column) => column);

  GeneratedColumn<String> get localAudioPath => $composableBuilder(
      column: $table.localAudioPath, builder: (column) => column);

  GeneratedColumn<int> get durationMs => $composableBuilder(
      column: $table.durationMs, builder: (column) => column);

  GeneratedColumn<int> get lastAccessedAt => $composableBuilder(
      column: $table.lastAccessedAt, builder: (column) => column);

  $$BooksTableAnnotationComposer get bookId {
    final $$BooksTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.bookId,
        referencedTable: $db.books,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$BooksTableAnnotationComposer(
              $db: $db,
              $table: $db.books,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$TtsAudioCachesTableTableManager extends RootTableManager<
    _$AppDatabase,
    $TtsAudioCachesTable,
    TtsAudioCache,
    $$TtsAudioCachesTableFilterComposer,
    $$TtsAudioCachesTableOrderingComposer,
    $$TtsAudioCachesTableAnnotationComposer,
    $$TtsAudioCachesTableCreateCompanionBuilder,
    $$TtsAudioCachesTableUpdateCompanionBuilder,
    (TtsAudioCache, $$TtsAudioCachesTableReferences),
    TtsAudioCache,
    PrefetchHooks Function({bool bookId})> {
  $$TtsAudioCachesTableTableManager(
      _$AppDatabase db, $TtsAudioCachesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TtsAudioCachesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TtsAudioCachesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TtsAudioCachesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> cacheKey = const Value.absent(),
            Value<String> bookId = const Value.absent(),
            Value<int> pageNumber = const Value.absent(),
            Value<String> voiceProfileId = const Value.absent(),
            Value<String> localAudioPath = const Value.absent(),
            Value<int> durationMs = const Value.absent(),
            Value<int> lastAccessedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              TtsAudioCachesCompanion(
            cacheKey: cacheKey,
            bookId: bookId,
            pageNumber: pageNumber,
            voiceProfileId: voiceProfileId,
            localAudioPath: localAudioPath,
            durationMs: durationMs,
            lastAccessedAt: lastAccessedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String cacheKey,
            required String bookId,
            required int pageNumber,
            required String voiceProfileId,
            required String localAudioPath,
            required int durationMs,
            required int lastAccessedAt,
            Value<int> rowid = const Value.absent(),
          }) =>
              TtsAudioCachesCompanion.insert(
            cacheKey: cacheKey,
            bookId: bookId,
            pageNumber: pageNumber,
            voiceProfileId: voiceProfileId,
            localAudioPath: localAudioPath,
            durationMs: durationMs,
            lastAccessedAt: lastAccessedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$TtsAudioCachesTable, TtsAudioCache>(table),
                    $$TtsAudioCachesTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({bookId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins: <
                  T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic>>(state) {
                if (bookId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.bookId,
                    referencedTable:
                        $$TtsAudioCachesTableReferences._bookIdTable(db),
                    referencedColumn:
                        $$TtsAudioCachesTableReferences._bookIdTable(db).id,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ));
}

typedef $$TtsAudioCachesTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $TtsAudioCachesTable,
    TtsAudioCache,
    $$TtsAudioCachesTableFilterComposer,
    $$TtsAudioCachesTableOrderingComposer,
    $$TtsAudioCachesTableAnnotationComposer,
    $$TtsAudioCachesTableCreateCompanionBuilder,
    $$TtsAudioCachesTableUpdateCompanionBuilder,
    (TtsAudioCache, $$TtsAudioCachesTableReferences),
    TtsAudioCache,
    PrefetchHooks Function({bool bookId})>;
typedef $$CuratorProfilesTableCreateCompanionBuilder = CuratorProfilesCompanion
    Function({
  Value<String> id,
  Value<String> name,
  required String avatarConfigJson,
  Value<String> voiceTone,
  required int updatedAt,
  Value<int> rowid,
});
typedef $$CuratorProfilesTableUpdateCompanionBuilder = CuratorProfilesCompanion
    Function({
  Value<String> id,
  Value<String> name,
  Value<String> avatarConfigJson,
  Value<String> voiceTone,
  Value<int> updatedAt,
  Value<int> rowid,
});

class $$CuratorProfilesTableFilterComposer
    extends Composer<_$AppDatabase, $CuratorProfilesTable> {
  $$CuratorProfilesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get avatarConfigJson => $composableBuilder(
      column: $table.avatarConfigJson,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get voiceTone => $composableBuilder(
      column: $table.voiceTone, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));
}

class $$CuratorProfilesTableOrderingComposer
    extends Composer<_$AppDatabase, $CuratorProfilesTable> {
  $$CuratorProfilesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get avatarConfigJson => $composableBuilder(
      column: $table.avatarConfigJson,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get voiceTone => $composableBuilder(
      column: $table.voiceTone, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$CuratorProfilesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CuratorProfilesTable> {
  $$CuratorProfilesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get avatarConfigJson => $composableBuilder(
      column: $table.avatarConfigJson, builder: (column) => column);

  GeneratedColumn<String> get voiceTone =>
      $composableBuilder(column: $table.voiceTone, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$CuratorProfilesTableTableManager extends RootTableManager<
    _$AppDatabase,
    $CuratorProfilesTable,
    CuratorProfile,
    $$CuratorProfilesTableFilterComposer,
    $$CuratorProfilesTableOrderingComposer,
    $$CuratorProfilesTableAnnotationComposer,
    $$CuratorProfilesTableCreateCompanionBuilder,
    $$CuratorProfilesTableUpdateCompanionBuilder,
    (
      CuratorProfile,
      BaseReferences<_$AppDatabase, $CuratorProfilesTable, CuratorProfile>
    ),
    CuratorProfile,
    PrefetchHooks Function()> {
  $$CuratorProfilesTableTableManager(
      _$AppDatabase db, $CuratorProfilesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CuratorProfilesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CuratorProfilesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CuratorProfilesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<String> avatarConfigJson = const Value.absent(),
            Value<String> voiceTone = const Value.absent(),
            Value<int> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              CuratorProfilesCompanion(
            id: id,
            name: name,
            avatarConfigJson: avatarConfigJson,
            voiceTone: voiceTone,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> name = const Value.absent(),
            required String avatarConfigJson,
            Value<String> voiceTone = const Value.absent(),
            required int updatedAt,
            Value<int> rowid = const Value.absent(),
          }) =>
              CuratorProfilesCompanion.insert(
            id: id,
            name: name,
            avatarConfigJson: avatarConfigJson,
            voiceTone: voiceTone,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$CuratorProfilesTable, CuratorProfile>(table),
                    BaseReferences<_$AppDatabase, $CuratorProfilesTable,
                        CuratorProfile>(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$CuratorProfilesTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $CuratorProfilesTable,
    CuratorProfile,
    $$CuratorProfilesTableFilterComposer,
    $$CuratorProfilesTableOrderingComposer,
    $$CuratorProfilesTableAnnotationComposer,
    $$CuratorProfilesTableCreateCompanionBuilder,
    $$CuratorProfilesTableUpdateCompanionBuilder,
    (
      CuratorProfile,
      BaseReferences<_$AppDatabase, $CuratorProfilesTable, CuratorProfile>
    ),
    CuratorProfile,
    PrefetchHooks Function()>;
typedef $$FocusSessionsTableCreateCompanionBuilder = FocusSessionsCompanion
    Function({
  required String id,
  Value<String?> bookId,
  required int plannedMinutes,
  required int completedSeconds,
  required int startedAt,
  Value<int?> endedAt,
  Value<int> rowid,
});
typedef $$FocusSessionsTableUpdateCompanionBuilder = FocusSessionsCompanion
    Function({
  Value<String> id,
  Value<String?> bookId,
  Value<int> plannedMinutes,
  Value<int> completedSeconds,
  Value<int> startedAt,
  Value<int?> endedAt,
  Value<int> rowid,
});

final class $$FocusSessionsTableReferences
    extends BaseReferences<_$AppDatabase, $FocusSessionsTable, FocusSession> {
  $$FocusSessionsTableReferences(
      super.$_db, super.$_table, super.$_typedResult);

  static $BooksTable _bookIdTable(_$AppDatabase db) =>
      db.books.createAlias('focus_sessions__book_id__books__id');

  $$BooksTableProcessedTableManager? get bookId {
    final $_column = $_itemColumn<String>('book_id');
    if ($_column == null) return null;
    final manager = $$BooksTableTableManager($_db, $_db.books)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_bookIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$FocusSessionsTableFilterComposer
    extends Composer<_$AppDatabase, $FocusSessionsTable> {
  $$FocusSessionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get plannedMinutes => $composableBuilder(
      column: $table.plannedMinutes,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get completedSeconds => $composableBuilder(
      column: $table.completedSeconds,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get startedAt => $composableBuilder(
      column: $table.startedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get endedAt => $composableBuilder(
      column: $table.endedAt, builder: (column) => ColumnFilters(column));

  $$BooksTableFilterComposer get bookId {
    final $$BooksTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.bookId,
        referencedTable: $db.books,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$BooksTableFilterComposer(
              $db: $db,
              $table: $db.books,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$FocusSessionsTableOrderingComposer
    extends Composer<_$AppDatabase, $FocusSessionsTable> {
  $$FocusSessionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get plannedMinutes => $composableBuilder(
      column: $table.plannedMinutes,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get completedSeconds => $composableBuilder(
      column: $table.completedSeconds,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get startedAt => $composableBuilder(
      column: $table.startedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get endedAt => $composableBuilder(
      column: $table.endedAt, builder: (column) => ColumnOrderings(column));

  $$BooksTableOrderingComposer get bookId {
    final $$BooksTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.bookId,
        referencedTable: $db.books,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$BooksTableOrderingComposer(
              $db: $db,
              $table: $db.books,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$FocusSessionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $FocusSessionsTable> {
  $$FocusSessionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get plannedMinutes => $composableBuilder(
      column: $table.plannedMinutes, builder: (column) => column);

  GeneratedColumn<int> get completedSeconds => $composableBuilder(
      column: $table.completedSeconds, builder: (column) => column);

  GeneratedColumn<int> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => column);

  GeneratedColumn<int> get endedAt =>
      $composableBuilder(column: $table.endedAt, builder: (column) => column);

  $$BooksTableAnnotationComposer get bookId {
    final $$BooksTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.bookId,
        referencedTable: $db.books,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$BooksTableAnnotationComposer(
              $db: $db,
              $table: $db.books,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$FocusSessionsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $FocusSessionsTable,
    FocusSession,
    $$FocusSessionsTableFilterComposer,
    $$FocusSessionsTableOrderingComposer,
    $$FocusSessionsTableAnnotationComposer,
    $$FocusSessionsTableCreateCompanionBuilder,
    $$FocusSessionsTableUpdateCompanionBuilder,
    (FocusSession, $$FocusSessionsTableReferences),
    FocusSession,
    PrefetchHooks Function({bool bookId})> {
  $$FocusSessionsTableTableManager(_$AppDatabase db, $FocusSessionsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FocusSessionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FocusSessionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FocusSessionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String?> bookId = const Value.absent(),
            Value<int> plannedMinutes = const Value.absent(),
            Value<int> completedSeconds = const Value.absent(),
            Value<int> startedAt = const Value.absent(),
            Value<int?> endedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              FocusSessionsCompanion(
            id: id,
            bookId: bookId,
            plannedMinutes: plannedMinutes,
            completedSeconds: completedSeconds,
            startedAt: startedAt,
            endedAt: endedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            Value<String?> bookId = const Value.absent(),
            required int plannedMinutes,
            required int completedSeconds,
            required int startedAt,
            Value<int?> endedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              FocusSessionsCompanion.insert(
            id: id,
            bookId: bookId,
            plannedMinutes: plannedMinutes,
            completedSeconds: completedSeconds,
            startedAt: startedAt,
            endedAt: endedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$FocusSessionsTable, FocusSession>(table),
                    $$FocusSessionsTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({bookId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins: <
                  T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic>>(state) {
                if (bookId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.bookId,
                    referencedTable:
                        $$FocusSessionsTableReferences._bookIdTable(db),
                    referencedColumn:
                        $$FocusSessionsTableReferences._bookIdTable(db).id,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ));
}

typedef $$FocusSessionsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $FocusSessionsTable,
    FocusSession,
    $$FocusSessionsTableFilterComposer,
    $$FocusSessionsTableOrderingComposer,
    $$FocusSessionsTableAnnotationComposer,
    $$FocusSessionsTableCreateCompanionBuilder,
    $$FocusSessionsTableUpdateCompanionBuilder,
    (FocusSession, $$FocusSessionsTableReferences),
    FocusSession,
    PrefetchHooks Function({bool bookId})>;
typedef $$SyncQueueEntriesTableCreateCompanionBuilder
    = SyncQueueEntriesCompanion Function({
  Value<int> id,
  required String entityType,
  required String entityId,
  required String operation,
  required String payloadJson,
  Value<int> retryCount,
  Value<String?> lastError,
  required int createdAt,
});
typedef $$SyncQueueEntriesTableUpdateCompanionBuilder
    = SyncQueueEntriesCompanion Function({
  Value<int> id,
  Value<String> entityType,
  Value<String> entityId,
  Value<String> operation,
  Value<String> payloadJson,
  Value<int> retryCount,
  Value<String?> lastError,
  Value<int> createdAt,
});

class $$SyncQueueEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $SyncQueueEntriesTable> {
  $$SyncQueueEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get entityType => $composableBuilder(
      column: $table.entityType, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get entityId => $composableBuilder(
      column: $table.entityId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get operation => $composableBuilder(
      column: $table.operation, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get payloadJson => $composableBuilder(
      column: $table.payloadJson, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get retryCount => $composableBuilder(
      column: $table.retryCount, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get lastError => $composableBuilder(
      column: $table.lastError, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));
}

class $$SyncQueueEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $SyncQueueEntriesTable> {
  $$SyncQueueEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get entityType => $composableBuilder(
      column: $table.entityType, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get entityId => $composableBuilder(
      column: $table.entityId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get operation => $composableBuilder(
      column: $table.operation, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get payloadJson => $composableBuilder(
      column: $table.payloadJson, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get retryCount => $composableBuilder(
      column: $table.retryCount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get lastError => $composableBuilder(
      column: $table.lastError, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));
}

class $$SyncQueueEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $SyncQueueEntriesTable> {
  $$SyncQueueEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get entityType => $composableBuilder(
      column: $table.entityType, builder: (column) => column);

  GeneratedColumn<String> get entityId =>
      $composableBuilder(column: $table.entityId, builder: (column) => column);

  GeneratedColumn<String> get operation =>
      $composableBuilder(column: $table.operation, builder: (column) => column);

  GeneratedColumn<String> get payloadJson => $composableBuilder(
      column: $table.payloadJson, builder: (column) => column);

  GeneratedColumn<int> get retryCount => $composableBuilder(
      column: $table.retryCount, builder: (column) => column);

  GeneratedColumn<String> get lastError =>
      $composableBuilder(column: $table.lastError, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$SyncQueueEntriesTableTableManager extends RootTableManager<
    _$AppDatabase,
    $SyncQueueEntriesTable,
    SyncQueueEntry,
    $$SyncQueueEntriesTableFilterComposer,
    $$SyncQueueEntriesTableOrderingComposer,
    $$SyncQueueEntriesTableAnnotationComposer,
    $$SyncQueueEntriesTableCreateCompanionBuilder,
    $$SyncQueueEntriesTableUpdateCompanionBuilder,
    (
      SyncQueueEntry,
      BaseReferences<_$AppDatabase, $SyncQueueEntriesTable, SyncQueueEntry>
    ),
    SyncQueueEntry,
    PrefetchHooks Function()> {
  $$SyncQueueEntriesTableTableManager(
      _$AppDatabase db, $SyncQueueEntriesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncQueueEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncQueueEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncQueueEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> entityType = const Value.absent(),
            Value<String> entityId = const Value.absent(),
            Value<String> operation = const Value.absent(),
            Value<String> payloadJson = const Value.absent(),
            Value<int> retryCount = const Value.absent(),
            Value<String?> lastError = const Value.absent(),
            Value<int> createdAt = const Value.absent(),
          }) =>
              SyncQueueEntriesCompanion(
            id: id,
            entityType: entityType,
            entityId: entityId,
            operation: operation,
            payloadJson: payloadJson,
            retryCount: retryCount,
            lastError: lastError,
            createdAt: createdAt,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String entityType,
            required String entityId,
            required String operation,
            required String payloadJson,
            Value<int> retryCount = const Value.absent(),
            Value<String?> lastError = const Value.absent(),
            required int createdAt,
          }) =>
              SyncQueueEntriesCompanion.insert(
            id: id,
            entityType: entityType,
            entityId: entityId,
            operation: operation,
            payloadJson: payloadJson,
            retryCount: retryCount,
            lastError: lastError,
            createdAt: createdAt,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$SyncQueueEntriesTable, SyncQueueEntry>(table),
                    BaseReferences<_$AppDatabase, $SyncQueueEntriesTable,
                        SyncQueueEntry>(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$SyncQueueEntriesTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $SyncQueueEntriesTable,
    SyncQueueEntry,
    $$SyncQueueEntriesTableFilterComposer,
    $$SyncQueueEntriesTableOrderingComposer,
    $$SyncQueueEntriesTableAnnotationComposer,
    $$SyncQueueEntriesTableCreateCompanionBuilder,
    $$SyncQueueEntriesTableUpdateCompanionBuilder,
    (
      SyncQueueEntry,
      BaseReferences<_$AppDatabase, $SyncQueueEntriesTable, SyncQueueEntry>
    ),
    SyncQueueEntry,
    PrefetchHooks Function()>;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$BooksTableTableManager get books =>
      $$BooksTableTableManager(_db, _db.books);
  $$ShelvesTableTableManager get shelves =>
      $$ShelvesTableTableManager(_db, _db.shelves);
  $$BookShelvesTableTableManager get bookShelves =>
      $$BookShelvesTableTableManager(_db, _db.bookShelves);
  $$ReadingProgressesTableTableManager get readingProgresses =>
      $$ReadingProgressesTableTableManager(_db, _db.readingProgresses);
  $$AnnotationsTableTableManager get annotations =>
      $$AnnotationsTableTableManager(_db, _db.annotations);
  $$StickyNotesTableTableManager get stickyNotes =>
      $$StickyNotesTableTableManager(_db, _db.stickyNotes);
  $$BookmarksTableTableManager get bookmarks =>
      $$BookmarksTableTableManager(_db, _db.bookmarks);
  $$DocumentChunksTableTableManager get documentChunks =>
      $$DocumentChunksTableTableManager(_db, _db.documentChunks);
  $$BookTagsTableTableManager get bookTags =>
      $$BookTagsTableTableManager(_db, _db.bookTags);
  $$TtsAudioCachesTableTableManager get ttsAudioCaches =>
      $$TtsAudioCachesTableTableManager(_db, _db.ttsAudioCaches);
  $$CuratorProfilesTableTableManager get curatorProfiles =>
      $$CuratorProfilesTableTableManager(_db, _db.curatorProfiles);
  $$FocusSessionsTableTableManager get focusSessions =>
      $$FocusSessionsTableTableManager(_db, _db.focusSessions);
  $$SyncQueueEntriesTableTableManager get syncQueueEntries =>
      $$SyncQueueEntriesTableTableManager(_db, _db.syncQueueEntries);
}
