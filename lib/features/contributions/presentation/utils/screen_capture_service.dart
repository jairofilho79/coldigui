import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/contribution_attachment.dart';

/// Âncora na casca principal ([ShellScaffold]) para capturar o print automático
/// da tela de origem ao abrir «Reportar / Colaborar» (PRD §3.2 RF-P1).
final GlobalKey appScreenCaptureKey = GlobalKey(
  debugLabel: 'appScreenCapture',
);

class PendingAutoScreenshotNotifier extends Notifier<ContributionAttachment?> {
  @override
  ContributionAttachment? build() => null;

  void set(ContributionAttachment? shot) {
    state = shot;
  }

  ContributionAttachment? consume() {
    final current = state;
    if (current != null) {
      state = null;
    }
    return current;
  }
}

final pendingAutoScreenshotProvider =
    NotifierProvider<PendingAutoScreenshotNotifier, ContributionAttachment?>(
      PendingAutoScreenshotNotifier.new,
    );

/// Captura a tela dentro do [appScreenCaptureKey] sem nunca lançar exceção.
Future<ContributionAttachment?> captureCurrentScreen({
  double maxDimension = 1600,
}) async {
  try {
    final context = appScreenCaptureKey.currentContext;
    if (context == null) return null;
    final renderObj = context.findRenderObject();
    if (renderObj is! RenderRepaintBoundary) return null;

    final dpr = View.maybeOf(context)?.devicePixelRatio ?? 2.0;
    final captureRatio = math.min(dpr, 2.0);
    final rawImage = await renderObj.toImage(pixelRatio: captureRatio);

    ui.Image finalImage = rawImage;
    try {
      final w = rawImage.width.toDouble();
      final h = rawImage.height.toDouble();
      final maxSide = math.max(w, h);
      if (maxSide > maxDimension && maxSide > 0) {
        final scale = maxDimension / maxSide;
        final targetW = math.max(1, (w * scale).round());
        final targetH = math.max(1, (h * scale).round());
        final recorder = ui.PictureRecorder();
        final canvas = ui.Canvas(recorder);
        canvas.drawImageRect(
          rawImage,
          ui.Rect.fromLTWH(0, 0, w, h),
          ui.Rect.fromLTWH(0, 0, targetW.toDouble(), targetH.toDouble()),
          ui.Paint()..filterQuality = ui.FilterQuality.medium,
        );
        final picture = recorder.endRecording();
        finalImage = await picture.toImage(targetW, targetH);
        picture.dispose();
        rawImage.dispose();
      }

      final byteData = await finalImage.toByteData(
        format: ui.ImageByteFormat.png,
      );
      if (byteData == null) return null;
      final bytes = Uint8List.view(
        byteData.buffer,
        byteData.offsetInBytes,
        byteData.lengthInBytes,
      );
      return ContributionAttachment(
        name: 'print_tela.png',
        size: bytes.length,
        bytes: bytes,
        mediaRole: ContributionMediaRole.screenshot,
        isAutoScreenshot: true,
      );
    } finally {
      finalImage.dispose();
    }
  } on Object {
    return null;
  }
}
