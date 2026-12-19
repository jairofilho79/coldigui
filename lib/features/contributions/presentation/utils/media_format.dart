import '../../domain/entities/contribution_attachment.dart';
import '../../domain/entities/contribution_summary.dart';
import '../../domain/validators/attachment_rules.dart';

/// Formata milissegundos como `m:ss` (ex.: `0:34`).
String? formatMediaClock(int? durationMs) {
  if (durationMs == null || durationMs <= 0) return null;
  final totalSec = (durationMs / 1000).round();
  final min = totalSec ~/ 60;
  final sec = totalSec % 60;
  return '$min:${sec.toString().padLeft(2, '0')}';
}

ContributionMediaRole inferFileSummaryRole(ContributionFileSummary file) {
  final parsed = ContributionMediaRole.fromWire(file.mediaRole);
  if (parsed != null) return parsed;
  final ext = file.extension;
  if (kVideoExtensions.contains(ext) && ext != 'webm') {
    return ContributionMediaRole.video;
  }
  if (kAudioExtensions.contains(ext)) {
    return ContributionMediaRole.voiceNote;
  }
  if (kImageExtensions.contains(ext)) {
    return ContributionMediaRole.screenshot;
  }
  return ContributionMediaRole.file;
}

/// Resumo compacto de mídias para cards de histórico (ex.: `🎙️ 0:34 · 🖼️ 1`).
String formatFilesBadgesSummary(List<ContributionFileSummary> files) {
  if (files.isEmpty) return '';
  var audioCount = 0;
  int? singleAudioMs;
  var imageCount = 0;
  var videoCount = 0;
  var docCount = 0;

  for (final f in files) {
    switch (inferFileSummaryRole(f)) {
      case ContributionMediaRole.voiceNote:
        audioCount++;
        singleAudioMs = f.durationMs;
      case ContributionMediaRole.screenshot:
      case ContributionMediaRole.annotatedScreenshot:
        imageCount++;
      case ContributionMediaRole.video:
        videoCount++;
      case ContributionMediaRole.file:
        docCount++;
    }
  }

  final parts = <String>[];
  if (audioCount > 0) {
    final clock = audioCount == 1 ? formatMediaClock(singleAudioMs) : null;
    parts.add(clock != null ? '🎙️ $clock' : '🎙️ $audioCount');
  }
  if (imageCount > 0) parts.add('🖼️ $imageCount');
  if (videoCount > 0) parts.add('🎥 $videoCount');
  if (docCount > 0) parts.add('📎 $docCount');
  return parts.join(' · ');
}
