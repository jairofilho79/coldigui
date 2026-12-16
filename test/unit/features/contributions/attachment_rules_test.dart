import 'package:coldigui/features/contributions/domain/entities/contribution_kind.dart';
import 'package:coldigui/features/contributions/domain/validators/attachment_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final extension in ['mscz', 'mxl', 'musicxml']) {
    test(
      'partitura $extension é aceita nas extensões permitidas',
      () {
        expect(
          validateAttachment(
            name: 'voz.${extension.toUpperCase()}',
            size: 1024,
            kind: ContributionKind.content,
            currentCount: 0,
            currentTotalBytes: 0,
          ),
          isNull,
        );
      },
    );
  }
  test('extensões permitidas e jpeg', () {
    expect(
      validateAttachment(
        name: 'a.PDF',
        size: 10,
        kind: ContributionKind.content,
        currentCount: 0,
        currentTotalBytes: 0,
      ),
      isNull,
    );
    expect(
      validateAttachment(
        name: 'f.jpeg',
        size: 10,
        kind: ContributionKind.bug,
        currentCount: 0,
        currentTotalBytes: 0,
      ),
      isNull,
    );
    expect(
      validateAttachment(
        name: 'x.exe',
        size: 10,
        kind: ContributionKind.content,
        currentCount: 0,
        currentTotalBytes: 0,
      ),
      AttachmentError.typeNotAllowed,
    );
  });
  test('bug também aceita prints, áudios e vídeos permitidos', () {
    for (final name in ['a.png', 'b.mp4', 'c.mov', 'd.m4a', 'e.ogg', 'f.wav', 'g.webm', 'h.webp', 'i.heic']) {
      expect(
        validateAttachment(
          name: name,
          size: 10,
          kind: ContributionKind.bug,
          currentCount: 0,
          currentTotalBytes: 0,
        ),
        isNull,
        reason: '$name deve ser aceito para bug',
      );
    }
  });
  test('32 MiB é o teto; 5 é o máximo', () {
    expect(
      validateAttachment(
        name: 'a.pdf',
        size: kMaxAttachmentBytes,
        kind: ContributionKind.content,
        currentCount: 0,
        currentTotalBytes: 0,
      ),
      isNull,
    );
    expect(
      validateAttachment(
        name: 'a.pdf',
        size: kMaxAttachmentBytes + 1,
        kind: ContributionKind.content,
        currentCount: 0,
        currentTotalBytes: 0,
      ),
      AttachmentError.tooLarge,
    );
    expect(
      validateAttachment(
        name: 'a.pdf',
        size: 1,
        kind: ContributionKind.content,
        currentCount: 5,
        currentTotalBytes: 0,
      ),
      AttachmentError.tooMany,
    );
  });
  test('96 MB é o teto da soma dos anexos', () {
    expect(
      validateAttachment(
        name: 'a.pdf',
        size: kMaxAttachmentBytes,
        kind: ContributionKind.content,
        currentCount: 2,
        currentTotalBytes: kMaxRequestBytes - kMaxAttachmentBytes,
      ),
      isNull,
    );
    expect(
      validateAttachment(
        name: 'a.pdf',
        size: kMaxAttachmentBytes,
        kind: ContributionKind.content,
        currentCount: 2,
        currentTotalBytes: kMaxRequestBytes - kMaxAttachmentBytes + 1,
      ),
      AttachmentError.totalTooLarge,
    );
  });
  test('links: https e host da lista', () {
    expect(isAllowedLink('https://youtu.be/a'), isTrue);
    expect(isAllowedLink('https://www.youtube.com/watch?v=a'), isTrue);
    expect(isAllowedLink('https://drive.google.com/file/d/1/view'), isTrue);
    expect(isAllowedLink('http://youtu.be/a'), isFalse);
    expect(isAllowedLink('https://youtube.com.evil.example/a'), isFalse);
    expect(isAllowedLink('não é url'), isFalse);
  });
}
