import 'dart:async';
import 'dart:io';

import '../../../core/database/daos/books_dao.dart';
import '../../../core/storage/file_vault.dart';
import '../domain/cloud_storage_provider.dart';

enum PdfTransferPhase {
  idle,
  uploading,
  downloading,
  completed,
  waitingForWifi,
  error,
}

class PdfTransferState {
  const PdfTransferState({
    required this.bookId,
    required this.phase,
    this.message,
  });

  final String bookId;
  final PdfTransferPhase phase;
  final String? message;
}

enum CloudPdfTransferOutcome {
  uploaded,
  alreadyInCloud,
  downloaded,
  alreadyLocal,
  noProvider,
  offline,
  waitingForWifi,
  notFound,
  corrupt,
  error,
}

class CloudPdfTransferResult {
  const CloudPdfTransferResult({
    required this.outcome,
    required this.message,
    this.localPdfPath,
    this.remoteFileId,
    this.bytesTransferred = 0,
  });

  final CloudPdfTransferOutcome outcome;
  final String message;
  final String? localPdfPath;
  final String? remoteFileId;
  final int bytesTransferred;

  bool get isSuccess =>
      outcome == CloudPdfTransferOutcome.uploaded ||
      outcome == CloudPdfTransferOutcome.alreadyInCloud ||
      outcome == CloudPdfTransferOutcome.downloaded ||
      outcome == CloudPdfTransferOutcome.alreadyLocal;
}

class BatchPdfUploadReport {
  const BatchPdfUploadReport({
    required this.uploadedCount,
    required this.skippedAlreadyInCloud,
    required this.waitingForWifiCount,
    required this.failedCount,
    required this.message,
  });

  final int uploadedCount;
  final int skippedAlreadyInCloud;
  final int waitingForWifiCount;
  final int failedCount;
  final String message;
}

/// Manages on-demand upload and download of encrypted/hidden `pdfs/<sha256>.pdf`
/// binaries inside the connected [CloudStorageProvider] (`appDataFolder` /
/// `Approot` / `App Folder`), honoring Wi-Fi-only settings and SHA-256 checks.
class CloudPdfTransferService {
  CloudPdfTransferService({
    required BooksDao booksDao,
    required FileVault fileVault,
    CloudStorageProvider? Function()? providerResolver,
    Future<bool> Function()? isOnline,
    Future<bool> Function()? isUnmeteredConnection,
    bool Function()? isWifiOnlyEnabled,
  })  : _booksDao = booksDao,
        _fileVault = fileVault,
        _providerResolver = providerResolver ?? (() => null),
        _isOnline = isOnline ?? (() async => true),
        _isUnmeteredConnection = isUnmeteredConnection ?? (() async => true),
        _isWifiOnlyEnabled = isWifiOnlyEnabled ?? (() => false);

  final BooksDao _booksDao;
  final FileVault _fileVault;
  final CloudStorageProvider? Function() _providerResolver;
  final Future<bool> Function() _isOnline;
  final Future<bool> Function() _isUnmeteredConnection;
  final bool Function() _isWifiOnlyEnabled;

  final StreamController<Map<String, PdfTransferState>> _controller =
      StreamController<Map<String, PdfTransferState>>.broadcast();
  final Map<String, PdfTransferState> _states = {};
  final Map<String, Future<CloudPdfTransferResult>> _inFlight = {};

  Map<String, PdfTransferState> get statesSnapshot => Map.unmodifiable(_states);

  Stream<Map<String, PdfTransferState>> get states async* {
    yield statesSnapshot;
    yield* _controller.stream;
  }

  /// Canonical content-addressed remote path for a book's binary PDF.
  static String remotePdfPathForHash(String fileHash) {
    final safeHash = FileVault.assertSafeFileKey(fileHash);
    return CloudPathSanitizer.sanitizeRelativePath('pdfs/$safeHash.pdf');
  }

  void _setState(String bookId, PdfTransferPhase phase, [String? message]) {
    _states[bookId] = PdfTransferState(
      bookId: bookId,
      phase: phase,
      message: message,
    );
    if (!_controller.isClosed) {
      _controller.add(statesSnapshot);
    }
  }

  /// Uploads a locally available PDF for [bookId] into the user's cloud app
  /// storage, deduplicating against an existing remote file with the same hash.
  Future<CloudPdfTransferResult> uploadBookPdf(
    String bookId, {
    bool bypassWifiOnly = false,
  }) {
    final key = 'up:$bookId';
    final existing = _inFlight[key];
    if (existing != null) return existing;

    final future = _runUpload(bookId, bypassWifiOnly: bypassWifiOnly);
    _inFlight[key] = future;
    return future.whenComplete(() => unawaited(_inFlight.remove(key)));
  }

  Future<CloudPdfTransferResult> _runUpload(
    String bookId, {
    required bool bypassWifiOnly,
  }) async {
    final provider = _providerResolver();
    if (provider == null) {
      return const CloudPdfTransferResult(
        outcome: CloudPdfTransferOutcome.noProvider,
        message: 'Conecte Google Drive, OneDrive ou Dropbox antes de enviar PDFs.',
      );
    }
    if (!await _isOnline()) {
      return const CloudPdfTransferResult(
        outcome: CloudPdfTransferOutcome.offline,
        message: 'Sem internet — o PDF permanece seguro no cofre offline.',
      );
    }
    if (!bypassWifiOnly &&
        _isWifiOnlyEnabled() &&
        !await _isUnmeteredConnection()) {
      const msg =
          'Aguardando Wi-Fi para enviar PDF (economia de dados ativa nas Configurações).';
      _setState(bookId, PdfTransferPhase.waitingForWifi, msg);
      return const CloudPdfTransferResult(
        outcome: CloudPdfTransferOutcome.waitingForWifi,
        message: msg,
      );
    }

    final book = await _booksDao.findById(bookId);
    final localPath = book?.localPdfPath;
    if (book == null ||
        localPath == null ||
        !await File(localPath).exists()) {
      return const CloudPdfTransferResult(
        outcome: CloudPdfTransferOutcome.notFound,
        message: 'Arquivo PDF local não encontrado neste dispositivo.',
      );
    }

    _setState(bookId, PdfTransferPhase.uploading);
    try {
      final remotePath = remotePdfPathForHash(book.fileHash);
      final existingRemote = await provider.listAppFiles(prefix: remotePath);
      CloudFileMetadata? match;
      for (final file in existingRemote) {
        if (file.name == remotePath) {
          match = file;
          break;
        }
      }
      if (match != null) {
        await _booksDao.updateCloudBackupInfo(
          bookId: bookId,
          cloudProvider: provider.type.id,
          cloudFileId: match.id,
        );
        const msg = 'PDF já sincronizado na nuvem.';
        _setState(bookId, PdfTransferPhase.completed, msg);
        return CloudPdfTransferResult(
          outcome: CloudPdfTransferOutcome.alreadyInCloud,
          message: msg,
          localPdfPath: localPath,
          remoteFileId: match.id,
        );
      }

      final bytes = await File(localPath).readAsBytes();
      final uploaded = await provider.uploadFile(
        remoteName: remotePath,
        bytes: bytes,
        contentType: 'application/pdf',
      );
      await _booksDao.updateCloudBackupInfo(
        bookId: bookId,
        cloudProvider: provider.type.id,
        cloudFileId: uploaded.id,
      );
      final msg =
          'PDF enviado para ${provider.type.label} (${_formatMb(bytes.length)}).';
      _setState(bookId, PdfTransferPhase.completed, msg);
      return CloudPdfTransferResult(
        outcome: CloudPdfTransferOutcome.uploaded,
        message: msg,
        localPdfPath: localPath,
        remoteFileId: uploaded.id,
        bytesTransferred: bytes.length,
      );
    } on CloudStorageException catch (e) {
      _setState(bookId, PdfTransferPhase.error, e.message);
      return CloudPdfTransferResult(
        outcome: CloudPdfTransferOutcome.error,
        message: e.message,
      );
    } catch (e) {
      final msg = 'Erro ao enviar PDF para a nuvem: $e';
      _setState(bookId, PdfTransferPhase.error, msg);
      return CloudPdfTransferResult(
        outcome: CloudPdfTransferOutcome.error,
        message: msg,
      );
    }
  }

  /// Downloads [bookId]'s PDF binary on demand, validates SHA-256 integrity,
  /// stores it in [FileVault], and updates [BooksDao.markBookDownloaded].
  Future<CloudPdfTransferResult> downloadBookPdf(
    String bookId, {
    bool bypassWifiOnly = false,
  }) {
    final key = 'down:$bookId';
    final existing = _inFlight[key];
    if (existing != null) return existing;

    final future = _runDownload(bookId, bypassWifiOnly: bypassWifiOnly);
    _inFlight[key] = future;
    return future.whenComplete(() => unawaited(_inFlight.remove(key)));
  }

  Future<CloudPdfTransferResult> _runDownload(
    String bookId, {
    required bool bypassWifiOnly,
  }) async {
    final book = await _booksDao.findById(bookId);
    if (book == null || book.deletedAt != null) {
      return const CloudPdfTransferResult(
        outcome: CloudPdfTransferOutcome.notFound,
        message: 'Livro não encontrado na biblioteca local.',
      );
    }

    final existingPath = book.localPdfPath;
    if (book.isDownloaded &&
        existingPath != null &&
        await File(existingPath).exists()) {
      return CloudPdfTransferResult(
        outcome: CloudPdfTransferOutcome.alreadyLocal,
        message: 'PDF já disponível offline no dispositivo.',
        localPdfPath: existingPath,
      );
    }

    final provider = _providerResolver();
    if (provider == null) {
      return const CloudPdfTransferResult(
        outcome: CloudPdfTransferOutcome.noProvider,
        message: 'Conecte sua conta na nuvem em Sincronização para baixar este PDF.',
      );
    }
    if (!await _isOnline()) {
      return const CloudPdfTransferResult(
        outcome: CloudPdfTransferOutcome.offline,
        message: 'Sem internet no momento para baixar o PDF.',
      );
    }
    if (!bypassWifiOnly &&
        _isWifiOnlyEnabled() &&
        !await _isUnmeteredConnection()) {
      const msg =
          'Aguardando Wi-Fi para baixar PDF (economia de dados ativa nas Configurações).';
      _setState(bookId, PdfTransferPhase.waitingForWifi, msg);
      return const CloudPdfTransferResult(
        outcome: CloudPdfTransferOutcome.waitingForWifi,
        message: msg,
      );
    }

    _setState(bookId, PdfTransferPhase.downloading);
    try {
      final remotePath = remotePdfPathForHash(book.fileHash);
      var bytes = await provider.downloadFile(remotePath);
      if (bytes == null &&
          book.cloudFileId != null &&
          book.cloudFileId!.trim().isNotEmpty) {
        bytes = await provider.downloadFile(book.cloudFileId!);
      }
      if (bytes == null || bytes.isEmpty) {
        const msg = 'PDF ainda não enviado para a nuvem por outro dispositivo.';
        _setState(bookId, PdfTransferPhase.error, msg);
        return const CloudPdfTransferResult(
          outcome: CloudPdfTransferOutcome.notFound,
          message: msg,
        );
      }

      final storedPath = await _fileVault.storePdfBytes(
        bytes: bytes,
        fileHash: book.fileHash,
        verifySha256: true,
      );
      await _booksDao.markBookDownloaded(
        bookId: bookId,
        localPdfPath: storedPath,
      );
      final msg =
          'PDF baixado com integridade SHA-256 (${_formatMb(bytes.length)}).';
      _setState(bookId, PdfTransferPhase.completed, msg);
      return CloudPdfTransferResult(
        outcome: CloudPdfTransferOutcome.downloaded,
        message: msg,
        localPdfPath: storedPath,
        bytesTransferred: bytes.length,
      );
    } on FileIntegrityException catch (e) {
      _setState(bookId, PdfTransferPhase.error, e.message);
      return CloudPdfTransferResult(
        outcome: CloudPdfTransferOutcome.corrupt,
        message: e.message,
      );
    } on CloudStorageException catch (e) {
      _setState(bookId, PdfTransferPhase.error, e.message);
      return CloudPdfTransferResult(
        outcome: CloudPdfTransferOutcome.error,
        message: e.message,
      );
    } catch (e) {
      final msg = 'Erro ao baixar PDF da nuvem: $e';
      _setState(bookId, PdfTransferPhase.error, msg);
      return CloudPdfTransferResult(
        outcome: CloudPdfTransferOutcome.error,
        message: msg,
      );
    }
  }

  /// Uploads all locally stored active books not yet recorded on the active cloud provider.
  Future<BatchPdfUploadReport> uploadPendingLocalBooks({
    bool bypassWifiOnly = false,
  }) async {
    final provider = _providerResolver();
    if (provider == null) {
      return const BatchPdfUploadReport(
        uploadedCount: 0,
        skippedAlreadyInCloud: 0,
        waitingForWifiCount: 0,
        failedCount: 0,
        message: 'Conecte uma nuvem antes de enviar os PDFs.',
      );
    }

    final pending = await _booksDao.listBooksPendingCloudUpload(
      providerId: provider.type.id,
    );
    if (pending.isEmpty) {
      return const BatchPdfUploadReport(
        uploadedCount: 0,
        skippedAlreadyInCloud: 0,
        waitingForWifiCount: 0,
        failedCount: 0,
        message: 'Todos os PDFs locais já possuem backup na nuvem.',
      );
    }

    var uploaded = 0;
    var already = 0;
    var waitingWifi = 0;
    var failed = 0;

    for (var i = 0; i < pending.length; i++) {
      final res = await uploadBookPdf(
        pending[i].id,
        bypassWifiOnly: bypassWifiOnly,
      );
      switch (res.outcome) {
        case CloudPdfTransferOutcome.uploaded:
          uploaded++;
        case CloudPdfTransferOutcome.alreadyInCloud:
        case CloudPdfTransferOutcome.alreadyLocal:
          already++;
        case CloudPdfTransferOutcome.waitingForWifi:
          waitingWifi = pending.length - i;
          return BatchPdfUploadReport(
            uploadedCount: uploaded,
            skippedAlreadyInCloud: already,
            waitingForWifiCount: waitingWifi,
            failedCount: failed,
            message: 'Aguardando Wi-Fi para enviar $waitingWifi PDF(s).',
          );
        case CloudPdfTransferOutcome.offline:
          return BatchPdfUploadReport(
            uploadedCount: uploaded,
            skippedAlreadyInCloud: already,
            waitingForWifiCount: 0,
            failedCount: failed + (pending.length - i),
            message: res.message,
          );
        default:
          failed++;
      }
    }

    return BatchPdfUploadReport(
      uploadedCount: uploaded,
      skippedAlreadyInCloud: already,
      waitingForWifiCount: waitingWifi,
      failedCount: failed,
      message:
          'Backup concluído: $uploaded enviado(s), $already já na nuvem'
          '${failed > 0 ? ', $failed falha(s)' : ''}.',
    );
  }

  static String _formatMb(int bytes) {
    final mb = bytes / (1024 * 1024);
    if (mb < 0.1) {
      return '${(bytes / 1024).toStringAsFixed(0)} KB';
    }
    return '${mb.toStringAsFixed(1)} MB';
  }

  Future<void> dispose() async {
    await _controller.close();
  }
}
