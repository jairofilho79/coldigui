import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/color_extensions.dart';
import '../../../../l10n/app_localizations.dart';

enum AnnotateTool { brush, arrow, circle }

class _Stroke {
  _Stroke({
    required this.tool,
    required this.color,
    required this.points,
  });

  final AnnotateTool tool;
  final Color color;
  final List<Offset> points;
}

/// Abre o editor leve de anotação sobre um print (pincel, seta, círculo) e
/// devolve os bytes PNG achatados, ou `null` se o usuário cancelar.
Future<Uint8List?> showScreenshotAnnotator(
  BuildContext context,
  Uint8List imageBytes,
) {
  return Navigator.of(context, rootNavigator: true).push<Uint8List?>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => _ScreenshotAnnotatorScreen(imageBytes: imageBytes),
    ),
  );
}

class _ScreenshotAnnotatorScreen extends StatefulWidget {
  const _ScreenshotAnnotatorScreen({required this.imageBytes});

  final Uint8List imageBytes;

  @override
  State<_ScreenshotAnnotatorScreen> createState() =>
      _ScreenshotAnnotatorScreenState();
}

class _ScreenshotAnnotatorScreenState
    extends State<_ScreenshotAnnotatorScreen> {
  static const Color _redColor = Color(0xFFE53935);
  static const Color _goldColor = AppColors.gold;

  ui.Image? _image;
  bool _decodeFailed = false;
  bool _exporting = false;
  AnnotateTool _tool = AnnotateTool.brush;
  Color _color = _redColor;
  final List<_Stroke> _strokes = [];
  _Stroke? _activeStroke;

  @override
  void initState() {
    super.initState();
    _decode();
  }

  Future<void> _decode() async {
    try {
      final codec = await ui.instantiateImageCodec(widget.imageBytes);
      final frame = await codec.getNextFrame();
      codec.dispose();
      if (!mounted) {
        frame.image.dispose();
        return;
      }
      setState(() => _image = frame.image);
    } on Object {
      if (mounted) setState(() => _decodeFailed = true);
    }
  }

  @override
  void dispose() {
    _image?.dispose();
    super.dispose();
  }

  Rect _fittedImageRect(Size canvasSize, ui.Image image) {
    final imgSize = Size(image.width.toDouble(), image.height.toDouble());
    final fitted = applyBoxFit(BoxFit.contain, imgSize, canvasSize);
    final dst = fitted.destination;
    final dx = (canvasSize.width - dst.width) / 2;
    final dy = (canvasSize.height - dst.height) / 2;
    return Rect.fromLTWH(dx, dy, dst.width, dst.height);
  }

  Offset _toNormalized(Offset localPos, Rect imgRect) {
    final nx = ((localPos.dx - imgRect.left) / imgRect.width).clamp(0.0, 1.0);
    final ny = ((localPos.dy - imgRect.top) / imgRect.height).clamp(0.0, 1.0);
    return Offset(nx, ny);
  }

  Future<void> _exportAndClose() async {
    final img = _image;
    if (img == null || _exporting) return;
    setState(() => _exporting = true);
    try {
      final w = img.width.toDouble();
      final h = img.height.toDouble();
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      canvas.drawImage(img, Offset.zero, Paint());
      _paintStrokes(canvas, Rect.fromLTWH(0, 0, w, h), [
        ..._strokes,
        ?_activeStroke,
      ]);
      final picture = recorder.endRecording();
      final flattened = await picture.toImage(img.width, img.height);
      picture.dispose();
      final byteData = await flattened.toByteData(
        format: ui.ImageByteFormat.png,
      );
      flattened.dispose();
      if (!mounted) return;
      if (byteData == null) {
        Navigator.of(context).pop(null);
        return;
      }
      Navigator.of(context).pop(
        Uint8List.view(
          byteData.buffer,
          byteData.offsetInBytes,
          byteData.lengthInBytes,
        ),
      );
    } on Object {
      if (mounted) {
        setState(() => _exporting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: const Color(0xFF141110),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E1918),
        foregroundColor: AppColors.textLight,
        title: Text(l10n.contributeAnnotateTitle),
        actions: [
          IconButton(
            key: const Key('annotator-undo'),
            tooltip: l10n.contributeAnnotateUndo,
            onPressed: _strokes.isEmpty
                ? null
                : () => setState(() => _strokes.removeLast()),
            icon: const Icon(Icons.undo),
          ),
          IconButton(
            key: const Key('annotator-clear'),
            tooltip: l10n.contributeAnnotateClear,
            onPressed: _strokes.isEmpty
                ? null
                : () => setState(() => _strokes.clear()),
            icon: const Icon(Icons.delete_sweep_outlined),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilledButton(
              key: const Key('annotator-done'),
              onPressed: (_image != null && !_exporting)
                  ? _exportAndClose
                  : null,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.gold,
                foregroundColor: AppColors.title,
              ),
              child: Text(l10n.contributeAnnotateDone),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _decodeFailed
                ? Center(
                    child: Text(
                      l10n.errorGeneric,
                      style: AppTypography.body.copyWith(
                        color: AppColors.textLight,
                      ),
                    ),
                  )
                : _image == null
                    ? const Center(child: CircularProgressIndicator())
                    : LayoutBuilder(
                        builder: (context, constraints) {
                          final size = Size(
                            constraints.maxWidth,
                            constraints.maxHeight,
                          );
                          final imgRect = _fittedImageRect(size, _image!);
                          return GestureDetector(
                            key: const Key('annotator-canvas'),
                            behavior: HitTestBehavior.opaque,
                            onPanStart: (details) {
                              final pt = _toNormalized(
                                details.localPosition,
                                imgRect,
                              );
                              setState(() {
                                _activeStroke = _Stroke(
                                  tool: _tool,
                                  color: _color,
                                  points: [pt],
                                );
                              });
                            },
                            onPanUpdate: (details) {
                              final active = _activeStroke;
                              if (active == null) return;
                              final pt = _toNormalized(
                                details.localPosition,
                                imgRect,
                              );
                              setState(() {
                                if (active.tool == AnnotateTool.brush) {
                                  active.points.add(pt);
                                } else {
                                  if (active.points.length == 1) {
                                    active.points.add(pt);
                                  } else {
                                    active.points[1] = pt;
                                  }
                                }
                              });
                            },
                            onPanEnd: (_) {
                              final active = _activeStroke;
                              if (active == null) return;
                              setState(() {
                                _strokes.add(active);
                                _activeStroke = null;
                              });
                            },
                            child: CustomPaint(
                              size: size,
                              painter: _AnnotatorPainter(
                                image: _image!,
                                imageRect: imgRect,
                                strokes: [..._strokes, ?_activeStroke],
                              ),
                            ),
                          );
                        },
                      ),
          ),
          SafeArea(
            top: false,
            child: Container(
              color: const Color(0xFF1E1918),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  ChoiceChip(
                    key: const Key('annotator-tool-brush'),
                    label: Text(l10n.contributeAnnotateBrush),
                    avatar: const Icon(Icons.brush, size: 16),
                    selected: _tool == AnnotateTool.brush,
                    onSelected: (_) => setState(() => _tool = AnnotateTool.brush),
                  ),
                  ChoiceChip(
                    key: const Key('annotator-tool-arrow'),
                    label: Text(l10n.contributeAnnotateArrow),
                    avatar: const Icon(Icons.arrow_forward, size: 16),
                    selected: _tool == AnnotateTool.arrow,
                    onSelected: (_) => setState(() => _tool = AnnotateTool.arrow),
                  ),
                  ChoiceChip(
                    key: const Key('annotator-tool-circle'),
                    label: Text(l10n.contributeAnnotateCircle),
                    avatar: const Icon(Icons.circle_outlined, size: 16),
                    selected: _tool == AnnotateTool.circle,
                    onSelected: (_) =>
                        setState(() => _tool = AnnotateTool.circle),
                  ),
                  const SizedBox(width: 8),
                  _ColorDot(
                    key: const Key('annotator-color-red'),
                    color: _redColor,
                    selected: _color == _redColor,
                    onTap: () => setState(() => _color = _redColor),
                  ),
                  _ColorDot(
                    key: const Key('annotator-color-gold'),
                    color: _goldColor,
                    selected: _color == _goldColor,
                    onTap: () => setState(() => _color = _goldColor),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ColorDot extends StatelessWidget {
  const _ColorDot({
    required this.color,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(
            color: selected ? Colors.white : Colors.white30,
            width: selected ? 3 : 1,
          ),
        ),
      ),
    );
  }
}

class _AnnotatorPainter extends CustomPainter {
  _AnnotatorPainter({
    required this.image,
    required this.imageRect,
    required this.strokes,
  });

  final ui.Image image;
  final Rect imageRect;
  final List<_Stroke> strokes;

  @override
  void paint(Canvas canvas, Size size) {
    final src = Rect.fromLTWH(
      0,
      0,
      image.width.toDouble(),
      image.height.toDouble(),
    );
    canvas.drawImageRect(image, src, imageRect, Paint());
    _paintStrokes(canvas, imageRect, strokes);
  }

  @override
  bool shouldRepaint(covariant _AnnotatorPainter oldDelegate) => true;
}

void _paintStrokes(Canvas canvas, Rect targetRect, List<_Stroke> strokes) {
  final baseStroke = math.max(3.5, targetRect.shortestSide * 0.008);
  for (final s in strokes) {
    if (s.points.isEmpty) continue;
    final paint = Paint()
      ..color = s.color
      ..strokeWidth = baseStroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    Offset denorm(Offset p) => Offset(
      targetRect.left + p.dx * targetRect.width,
      targetRect.top + p.dy * targetRect.height,
    );

    switch (s.tool) {
      case AnnotateTool.brush:
        if (s.points.length == 1) {
          canvas.drawCircle(
            denorm(s.points.first),
            baseStroke / 2,
            paint..style = PaintingStyle.fill,
          );
        } else {
          final path = Path()..moveTo(denorm(s.points.first).dx, denorm(s.points.first).dy);
          for (var i = 1; i < s.points.length; i++) {
            final pt = denorm(s.points[i]);
            path.lineTo(pt.dx, pt.dy);
          }
          canvas.drawPath(path, paint);
        }
      case AnnotateTool.arrow:
        if (s.points.length < 2) continue;
        final p1 = denorm(s.points.first);
        final p2 = denorm(s.points.last);
        canvas.drawLine(p1, p2, paint);
        final angle = math.atan2(p2.dy - p1.dy, p2.dx - p1.dx);
        final headLen = baseStroke * 3.8;
        final headAngle = math.pi / 6;
        final h1 = Offset(
          p2.dx - headLen * math.cos(angle - headAngle),
          p2.dy - headLen * math.sin(angle - headAngle),
        );
        final h2 = Offset(
          p2.dx - headLen * math.cos(angle + headAngle),
          p2.dy - headLen * math.sin(angle + headAngle),
        );
        canvas.drawLine(p2, h1, paint);
        canvas.drawLine(p2, h2, paint);
      case AnnotateTool.circle:
        if (s.points.length < 2) continue;
        final p1 = denorm(s.points.first);
        final p2 = denorm(s.points.last);
        final rect = Rect.fromPoints(p1, p2);
        canvas.drawOval(rect, paint);
    }
  }
}
