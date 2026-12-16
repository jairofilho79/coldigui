import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/color_extensions.dart';
import '../../../../core/utils/byte_format.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/entities/contribution_attachment.dart';
import '../../domain/entities/contribution_kind.dart';
import '../../domain/validators/attachment_rules.dart';
import '../utils/media_format.dart';
import '../utils/pick_files.dart';

/// Barra de ações multimídia + cartões de preview para áudios, prints, vídeos
/// e arquivos (PRD §3.1 RF-C3 / RF-C4).
class AttachmentsSection extends StatelessWidget {
  const AttachmentsSection({
    required this.kind,
    required this.attachments,
    required this.pickFiles,
    required this.onAdd,
    required this.onRemove,
    this.pickImages,
    this.pickVideos,
    this.onStartVoiceRecord,
    this.onAnnotateImage,
    this.audioPlayerBuilder,
    super.key,
  });

  final ContributionKind kind;
  final List<ContributionAttachment> attachments;
  final PickFiles pickFiles;
  final PickMediaFiles? pickImages;
  final PickMediaFiles? pickVideos;
  final VoidCallback? onStartVoiceRecord;
  final ValueChanged<int>? onAnnotateImage;
  final Widget Function(ContributionAttachment attachment)? audioPlayerBuilder;

  /// Devolve o erro de validação, ou `null` se o anexo foi aceito.
  final AttachmentError? Function(ContributionAttachment) onAdd;
  final ValueChanged<int> onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final buttonStyle = OutlinedButton.styleFrom(
      backgroundColor: AppColors.gold,
      foregroundColor: AppColors.title,
      disabledBackgroundColor: AppColors.gold.withValues(alpha: 0.4),
      disabledForegroundColor: AppColors.title.withValues(alpha: 0.6),
      side: const BorderSide(color: AppColors.gold, width: 1.5),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      textStyle: AppTypography.body.copyWith(
        fontWeight: FontWeight.w700,
        fontSize: 13,
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.contributeAttachments,
          style: AppTypography.label.copyWith(
            color: AppColors.textLight,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (onStartVoiceRecord != null)
              OutlinedButton.icon(
                key: const Key('contribute-add-audio'),
                style: buttonStyle,
                onPressed: onStartVoiceRecord,
                icon: const Icon(Icons.mic_none, size: 18, color: AppColors.title),
                label: Text(l10n.contributeActionAudio),
              ),
            OutlinedButton.icon(
              key: const Key('contribute-add-photo'),
              style: buttonStyle,
              onPressed: () => _addPicked(
                context,
                l10n,
                () => (pickImages ??
                        () => pickFiles(allowedExtensions: kImageExtensions))(),
                forcedRole: ContributionMediaRole.screenshot,
              ),
              icon: const Icon(
                Icons.image_outlined,
                size: 18,
                color: AppColors.title,
              ),
              label: Text(l10n.contributeActionPhoto),
            ),
            OutlinedButton.icon(
              key: const Key('contribute-add-video'),
              style: buttonStyle,
              onPressed: () => _addPicked(
                context,
                l10n,
                () => (pickVideos ??
                        () => pickFiles(allowedExtensions: kVideoExtensions))(),
                forcedRole: ContributionMediaRole.video,
                isVideoPick: true,
              ),
              icon: const Icon(
                Icons.videocam_outlined,
                size: 18,
                color: AppColors.title,
              ),
              label: Text(l10n.contributeActionVideo),
            ),
            OutlinedButton.icon(
              key: const Key('contribute-add-file'),
              style: buttonStyle,
              onPressed: () => _addPicked(
                context,
                l10n,
                () => pickFiles(allowedExtensions: kAllowedExtensions),
              ),
              icon: const Icon(
                Icons.attach_file,
                size: 18,
                color: AppColors.title,
              ),
              label: Text(l10n.contributeAddFile),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          l10n.contributeAttachmentTooLarge,
          style: AppTypography.body.copyWith(
            fontSize: 12,
            color: AppColors.textLight.withValues(alpha: 0.8),
          ),
        ),
        if (attachments.isNotEmpty) ...[
          const SizedBox(height: 10),
          Column(
            children: [
              for (var i = 0; i < attachments.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _AttachmentCard(
                    index: i,
                    attachment: attachments[i],
                    onAnnotate: onAnnotateImage != null
                        ? () => onAnnotateImage!(i)
                        : null,
                    onRemove: () => onRemove(i),
                    audioPlayerBuilder: audioPlayerBuilder,
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }

  Future<void> _addPicked(
    BuildContext context,
    AppLocalizations l10n,
    Future<List<PlatformFile>> Function() picker, {
    ContributionMediaRole? forcedRole,
    bool isVideoPick = false,
  }) async {
    final files = await picker();
    var count = attachments.length;
    var totalBytes = attachments.fold<int>(0, (sum, a) => sum + a.size);
    for (final file in files) {
      final size = file.lengthSync() ?? await file.length() ?? 0;
      final sizeError = validateAttachment(
        name: file.name,
        size: size,
        kind: kind,
        currentCount: count,
        currentTotalBytes: totalBytes,
      );
      if (sizeError != null) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                _attachmentErrorMessage(
                  l10n,
                  sizeError,
                  isVideo: isVideoPick ||
                      kVideoExtensions.contains(
                        file.name.split('.').last.toLowerCase(),
                      ),
                ),
              ),
            ),
          );
        }
        continue;
      }
      final Uint8List bytes;
      try {
        bytes = await file.readAsBytes();
      } on Object catch (e) {
        debugPrint('[contributions] leitura de "${file.name}" falhou: $e');
        continue;
      }
      final attachment = ContributionAttachment(
        name: file.name,
        size: size,
        bytes: bytes,
        mediaRole: forcedRole,
      );
      final error = onAdd(attachment);
      if (error != null) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                _attachmentErrorMessage(
                  l10n,
                  error,
                  isVideo: isVideoPick ||
                      attachment.effectiveRole == ContributionMediaRole.video,
                ),
              ),
            ),
          );
        }
        continue;
      }
      count++;
      totalBytes += size;
    }
  }

  static String _attachmentErrorMessage(
    AppLocalizations l10n,
    AttachmentError error, {
    bool isVideo = false,
  }) => switch (error) {
    AttachmentError.tooLarge =>
      isVideo ? l10n.contributeVideoTooLargeHint : l10n.contributeAttachmentTooLarge,
    AttachmentError.typeNotAllowed => l10n.contributeAttachmentTypeNotAllowed,
    AttachmentError.tooMany => l10n.contributeAttachmentTooMany,
    AttachmentError.totalTooLarge => l10n.contributeAttachmentTotalTooLarge,
  };
}

class _AttachmentCard extends StatelessWidget {
  const _AttachmentCard({
    required this.index,
    required this.attachment,
    required this.onRemove,
    this.onAnnotate,
    this.audioPlayerBuilder,
  });

  final int index;
  final ContributionAttachment attachment;
  final VoidCallback onRemove;
  final VoidCallback? onAnnotate;
  final Widget Function(ContributionAttachment attachment)? audioPlayerBuilder;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final role = attachment.effectiveRole;
    final isImage = role == ContributionMediaRole.screenshot ||
        role == ContributionMediaRole.annotatedScreenshot;
    final isAudio = role == ContributionMediaRole.voiceNote;
    final isVideo = role == ContributionMediaRole.video;
    final clock = formatMediaClock(attachment.durationMs);
    final sizeText = formatCompactBytes(attachment.size);

    return Container(
      key: Key('contribute-attachment-card-$index'),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.gold.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _buildLeading(isImage: isImage, isAudio: isAudio, isVideo: isVideo),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      attachment.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.body.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.title,
                        fontSize: 13.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [
                        ?clock,
                        sizeText,
                        if (attachment.isAutoScreenshot)
                          l10n.contributeAutoScreenshotBadge,
                        if (role == ContributionMediaRole.annotatedScreenshot)
                          l10n.contributeAnnotatedBadge,
                      ].join(' · '),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.body.copyWith(
                        fontSize: 12,
                        color: AppColors.title.withValues(alpha: 0.72),
                      ),
                    ),
                  ],
                ),
              ),
              if (isImage && onAnnotate != null)
                TextButton.icon(
                  key: Key('contribute-annotate-$index'),
                  onPressed: onAnnotate,
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: Text(l10n.contributeAnnotate),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.title,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    visualDensity: VisualDensity.compact,
                  ),
                ),
              IconButton(
                key: Key('contribute-remove-attachment-$index'),
                tooltip: l10n.contributeRemove,
                onPressed: onRemove,
                icon: const Icon(Icons.close, size: 18, color: AppColors.title),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          if (isAudio && audioPlayerBuilder != null) ...[
            const SizedBox(height: 6),
            audioPlayerBuilder!(attachment),
          ],
        ],
      ),
    );
  }

  Widget _buildLeading({
    required bool isImage,
    required bool isAudio,
    required bool isVideo,
  }) {
    if (isImage) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.memory(
          attachment.bytes,
          width: 48,
          height: 48,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => Container(
            width: 48,
            height: 48,
            color: AppColors.gold.withValues(alpha: 0.15),
            child: const Icon(Icons.image_outlined, color: AppColors.title),
          ),
        ),
      );
    }

    final icon = isAudio
        ? Icons.mic_rounded
        : isVideo
            ? Icons.videocam_rounded
            : Icons.insert_drive_file_outlined;
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: AppColors.gold.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, color: AppColors.title, size: 22),
    );
  }
}
