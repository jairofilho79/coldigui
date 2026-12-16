import '../entities/contribution_kind.dart';

/// Espelho das regras do servidor (spec §4.2 + PRD §4.2). O servidor revalida
/// tudo — isto só evita uma ida à rede para receber um 400/413 previsível.
const int kMaxAttachmentBytes = 32 * 1024 * 1024;
const int kMaxAttachments = 5;
const int kMaxLinks = 5;
const int kMaxTitleLength = 120;
const int kMaxBodyLength = 4000;

/// Teto da soma dos anexos de um envio (espelha `request_too_large`/
/// `payload_too_large` do servidor).
const int kMaxRequestBytes = 96 * 1024 * 1024;

const Set<String> kImageExtensions = {
  'jpg',
  'jpeg',
  'png',
  'webp',
  'heic',
  'heif',
};

const Set<String> kAudioExtensions = {
  'mp3',
  'm4a',
  'ogg',
  'oga',
  'opus',
  'wav',
  'webm',
};

const Set<String> kVideoExtensions = {
  'mp4',
  'mov',
  'webm',
};

const Set<String> kDocumentExtensions = {
  'pdf',
  'txt',
  'chordpro',
  'mscz',
  'mxl',
  'musicxml',
};

const Set<String> kAllowedExtensions = {
  'jpg',
  'jpeg',
  'png',
  'webp',
  'heic',
  'heif',
  'mp3',
  'm4a',
  'ogg',
  'oga',
  'opus',
  'wav',
  'webm',
  'mp4',
  'mov',
  'pdf',
  'txt',
  'chordpro',
  'mscz',
  'mxl',
  'musicxml',
};

const Set<String> kAllowedLinkHosts = {
  'youtube.com',
  'www.youtube.com',
  'youtu.be',
  'drive.google.com',
  'docs.google.com',
};

enum AttachmentError { tooLarge, typeNotAllowed, tooMany, totalTooLarge }

String _extensionOf(String name) =>
    name.contains('.') ? name.split('.').last.toLowerCase() : '';

/// `null` = anexo aceito. Todos os kinds (inclusive `bug`) aceitam imagens,
/// áudios, vídeos e documentos permitidos (PRD §4.1 RF-B3).
AttachmentError? validateAttachment({
  required String name,
  required int size,
  required ContributionKind kind,
  required int currentCount,
  required int currentTotalBytes,
}) {
  if (currentCount >= kMaxAttachments) return AttachmentError.tooMany;
  final ext = _extensionOf(name);
  if (!kAllowedExtensions.contains(ext)) return AttachmentError.typeNotAllowed;
  if (size > kMaxAttachmentBytes) return AttachmentError.tooLarge;
  if (currentTotalBytes + size > kMaxRequestBytes) {
    return AttachmentError.totalTooLarge;
  }
  return null;
}

/// Só https e host da lista — evita anexar links arbitrários como "material".
bool isAllowedLink(String url) {
  final uri = Uri.tryParse(url.trim());
  if (uri == null || uri.scheme != 'https') return false;
  return kAllowedLinkHosts.contains(uri.host);
}
