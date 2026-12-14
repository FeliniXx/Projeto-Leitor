import 'dart:async';
import 'dart:collection';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/reading_themes.dart';
import '../../../annotations/domain/text_line_index.dart';
import '../../domain/pdf_page_image_region_detector.dart';
import '../../domain/reader_color_filter.dart';

/// Renders a rasterized PDF page image while preserving original colors inside
/// detected images, illustrations, charts, and dark-background decorative pages
/// when night or high-contrast reading profiles are active.
class NightSafePdfPageImage extends StatefulWidget {
  const NightSafePdfPageImage({
    super.key,
    required this.pageImage,
    required this.colorProfile,
    required this.pageWidthPt,
    required this.pageHeightPt,
    this.lineIndex,
  });

  final RawImage pageImage;
  final ReadingColorProfile colorProfile;
  final TextLineIndex? lineIndex;
  final double pageWidthPt;
  final double pageHeightPt;

  @override
  State<NightSafePdfPageImage> createState() => _NightSafePdfPageImageState();
}

class _NightSafePdfPageImageState extends State<NightSafePdfPageImage> {
  static const int _maxCacheEntries = 24;
  static final LinkedHashMap<int, PageVisualAnalysis> _analysisCache =
      LinkedHashMap<int, PageVisualAnalysis>();

  PageVisualAnalysis? _analysis;
  int? _pendingKey;

  @override
  void initState() {
    super.initState();
    _maybeAnalyze();
  }

  @override
  void didUpdateWidget(covariant NightSafePdfPageImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.pageImage.image, widget.pageImage.image) ||
        oldWidget.colorProfile != widget.colorProfile ||
        (oldWidget.lineIndex?.lines.length ?? 0) !=
            (widget.lineIndex?.lines.length ?? 0)) {
      _maybeAnalyze();
    }
  }

  int? _cacheKeyForCurrentImage() {
    final image = widget.pageImage.image;
    if (image == null) return null;
    final hasLines = (widget.lineIndex?.lines.isNotEmpty ?? false);
    return Object.hash(identityHashCode(image), hasLines);
  }

  void _maybeAnalyze() {
    if (!ReaderColorFilter.isDarkProfile(widget.colorProfile)) {
      _analysis = null;
      _pendingKey = null;
      return;
    }

    final key = _cacheKeyForCurrentImage();
    final uiImage = widget.pageImage.image;
    if (key == null || uiImage == null) {
      _analysis = null;
      _pendingKey = null;
      return;
    }

    final cached = _analysisCache[key];
    if (cached != null) {
      // Touch LRU entry.
      _analysisCache.remove(key);
      _analysisCache[key] = cached;
      _analysis = cached;
      _pendingKey = null;
      return;
    }

    if (_pendingKey == key) return;
    _pendingKey = key;
    unawaited(_runAnalysis(key, uiImage));
  }

  List<Rect> _normalizedTextRects() {
    final index = widget.lineIndex;
    final w = widget.pageWidthPt;
    final h = widget.pageHeightPt;
    if (index == null || index.lines.isEmpty || w <= 0 || h <= 0) {
      return const [];
    }

    final rects = <Rect>[];
    for (final line in index.lines) {
      final b = line.lineBounds;
      if (b.isEmpty) continue;
      final l = (b.left / w).clamp(0.0, 1.0);
      final r = (b.right / w).clamp(0.0, 1.0);
      final yTop = (1.0 - (b.top / h)).clamp(0.0, 1.0);
      final yBottom = (1.0 - (b.bottom / h)).clamp(0.0, 1.0);
      final left = math.min(l, r);
      final right = math.max(l, r);
      final top = math.min(yTop, yBottom);
      final bottom = math.max(yTop, yBottom);
      if (right <= left || bottom <= top) continue;
      rects.add(Rect.fromLTRB(left, top, right, bottom));
    }
    return rects;
  }

  Future<void> _runAnalysis(int cacheKey, ui.Image sourceImage) async {
    const sampleW = 96;
    const sampleH = 128;
    ui.PictureRecorder? recorder;
    ui.Picture? picture;
    ui.Image? scaled;

    try {
      recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      final src = Rect.fromLTWH(
        0,
        0,
        sourceImage.width.toDouble(),
        sourceImage.height.toDouble(),
      );
      final dst = Rect.fromLTWH(0, 0, sampleW.toDouble(), sampleH.toDouble());
      canvas.drawImageRect(
        sourceImage,
        src,
        dst,
        Paint()..filterQuality = FilterQuality.low,
      );
      picture = recorder.endRecording();
      scaled = await picture.toImage(sampleW, sampleH);
      final byteData =
          await scaled.toByteData(format: ui.ImageByteFormat.rawRgba);
      if (byteData == null) return;

      final result = PdfPageImageRegionDetector.detectFromRgba(
        rgbaBytes: byteData.buffer.asUint8List(),
        width: sampleW,
        height: sampleH,
        normalizedTextLineRects: _normalizedTextRects(),
      );

      if (_analysisCache.length >= _maxCacheEntries) {
        _analysisCache.remove(_analysisCache.keys.first);
      }
      _analysisCache[cacheKey] = result;

      if (!mounted) return;
      if (_cacheKeyForCurrentImage() == cacheKey) {
        setState(() {
          _analysis = result;
          _pendingKey = null;
        });
      }
    } catch (_) {
      if (mounted && _pendingKey == cacheKey) {
        _pendingKey = null;
      }
    } finally {
      scaled?.dispose();
      picture?.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final filter = ReaderColorFilter.forProfile(widget.colorProfile);
    final uiImage = widget.pageImage.image;

    if (!ReaderColorFilter.isDarkProfile(widget.colorProfile) ||
        uiImage == null) {
      return filter == null
          ? widget.pageImage
          : ColorFiltered(colorFilter: filter, child: widget.pageImage);
    }

    return SizedBox.expand(
      child: CustomPaint(
        painter: _NightSafePagePainter(
          image: uiImage,
          profile: widget.colorProfile,
          analysis: _analysis,
        ),
      ),
    );
  }
}

class _NightSafePagePainter extends CustomPainter {
  const _NightSafePagePainter({
    required this.image,
    required this.profile,
    required this.analysis,
  });

  final ui.Image image;
  final ReadingColorProfile profile;
  final PageVisualAnalysis? analysis;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final srcFull = Rect.fromLTWH(
      0,
      0,
      image.width.toDouble(),
      image.height.toDouble(),
    );
    final dstFull = Offset.zero & size;
    final preservedFilter = ReaderColorFilter.preservedImageFilterFor(profile);

    if (analysis?.isAlreadyDarkPage == true) {
      final paint = Paint()
        ..filterQuality = FilterQuality.medium
        ..colorFilter = preservedFilter;
      canvas.drawImageRect(image, srcFull, dstFull, paint);
      return;
    }

    final invertedPaint = Paint()
      ..filterQuality = FilterQuality.medium
      ..colorFilter = ReaderColorFilter.forProfile(profile);
    canvas.drawImageRect(image, srcFull, dstFull, invertedPaint);

    final regions = analysis?.imageRegions;
    if (regions == null || regions.isEmpty) return;

    final preservedPaint = Paint()
      ..filterQuality = FilterQuality.medium
      ..colorFilter = preservedFilter;

    for (final norm in regions) {
      final src = Rect.fromLTRB(
        norm.left * srcFull.width,
        norm.top * srcFull.height,
        norm.right * srcFull.width,
        norm.bottom * srcFull.height,
      );
      final dst = Rect.fromLTRB(
        norm.left * dstFull.width,
        norm.top * dstFull.height,
        norm.right * dstFull.width,
        norm.bottom * dstFull.height,
      );
      if (src.isEmpty || dst.isEmpty) continue;

      canvas.save();
      canvas.clipRRect(
        RRect.fromRectAndRadius(dst, const Radius.circular(4)),
      );
      canvas.drawImageRect(image, src, dst, preservedPaint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _NightSafePagePainter oldDelegate) {
    return !identical(oldDelegate.image, image) ||
        oldDelegate.profile != profile ||
        !identical(oldDelegate.analysis, analysis);
  }
}
