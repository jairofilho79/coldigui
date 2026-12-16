import 'dart:typed_data';

/// Papel de mídia de um anexo enviado na contribuição (PRD §4.1 / D1–D8).
enum ContributionMediaRole {
  voiceNote('voice_note'),
  screenshot('screenshot'),
  annotatedScreenshot('annotated_screenshot'),
  video('video'),
  file('file');

  const ContributionMediaRole(this.wireName);

  final String wireName;

  static ContributionMediaRole? fromWire(String? s) {
    if (s == null) return null;
    for (final role in values) {
      if (role.wireName == s) return role;
    }
    return null;
  }
}

/// Arquivo escolhido ou capturado pelo usuário para anexar à contribuição.
class ContributionAttachment {
  const ContributionAttachment({
    required this.name,
    required this.size,
    required this.bytes,
    this.mediaRole,
    this.durationMs,
    this.isAutoScreenshot = false,
    this.localPath,
  });

  final String name;
  final int size;
  final Uint8List bytes;
  final ContributionMediaRole? mediaRole;
  final int? durationMs;
  final bool isAutoScreenshot;
  final String? localPath;

  String get extension =>
      name.contains('.') ? name.split('.').last.toLowerCase() : '';

  ContributionMediaRole get effectiveRole {
    if (mediaRole != null) return mediaRole!;
    return switch (extension) {
      'mp4' || 'mov' => ContributionMediaRole.video,
      'm4a' || 'ogg' || 'oga' || 'opus' || 'wav' || 'mp3' =>
        ContributionMediaRole.voiceNote,
      'jpg' || 'jpeg' || 'png' || 'webp' || 'heic' || 'heif' =>
        ContributionMediaRole.screenshot,
      _ => ContributionMediaRole.file,
    };
  }

  ContributionAttachment copyWith({
    String? name,
    int? size,
    Uint8List? bytes,
    Object? mediaRole = _sentinel,
    Object? durationMs = _sentinel,
    bool? isAutoScreenshot,
    Object? localPath = _sentinel,
  }) {
    return ContributionAttachment(
      name: name ?? this.name,
      size: size ?? this.size,
      bytes: bytes ?? this.bytes,
      mediaRole: mediaRole == _sentinel
          ? this.mediaRole
          : mediaRole as ContributionMediaRole?,
      durationMs: durationMs == _sentinel
          ? this.durationMs
          : durationMs as int?,
      isAutoScreenshot: isAutoScreenshot ?? this.isAutoScreenshot,
      localPath: localPath == _sentinel
          ? this.localPath
          : localPath as String?,
    );
  }
}

const Object _sentinel = Object();
