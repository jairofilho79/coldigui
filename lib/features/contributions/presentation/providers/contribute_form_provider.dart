import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/data/auth_remote_datasource.dart'
    show AuthUnauthorizedException;
import '../../../auth/presentation/providers/auth_state_provider.dart';
import '../../data/datasources/contribution_draft_local_datasource.dart';
import '../../data/datasources/contributions_remote_datasource.dart';
import '../../data/providers/contributions_providers.dart';
import '../../domain/entities/contribution_attachment.dart';
import '../../domain/entities/contribution_draft.dart';
import '../../domain/entities/contribution_kind.dart';
import '../../domain/entities/contribution_target.dart';
import '../../domain/entities/device_snapshot.dart';
import '../../domain/validators/attachment_rules.dart';
import '../utils/contribution_labels.dart';

/// Estado do envio (spec §6.2) — `Idle` até o usuário apertar Enviar.
sealed class ContributeSubmitState {
  const ContributeSubmitState();
}

class ContributeIdle extends ContributeSubmitState {
  const ContributeIdle();
}

class ContributeSending extends ContributeSubmitState {
  const ContributeSending(
    this.progress, {
    this.sentBytes = 0,
    this.totalBytes = 0,
  });
  final double progress;
  final int sentBytes;
  final int totalBytes;
}

class ContributeSent extends ContributeSubmitState {
  const ContributeSent(this.id);
  final String id;
}

class ContributeFailed extends ContributeSubmitState {
  const ContributeFailed(this.failure);
  final ContributeFailure failure;
}

enum ContributeFailure { offline, quota, rejected, unauthorized, unknown }

/// Alvo do formulário (`target`) + rota de origem (`from`) — chave do
/// `family`. Igualdade por valor: reabrir o mesmo alvo reusa o rascunho em
/// vez de criar um `Notifier` novo a cada rebuild do `GoRoute`.
@immutable
class ContributeFormArgs {
  const ContributeFormArgs({this.target, this.from});
  final ContributionTarget? target;
  final String? from;

  @override
  bool operator ==(Object other) =>
      other is ContributeFormArgs &&
      other.target?.source == target?.source &&
      other.target?.praiseId == target?.praiseId &&
      other.target?.materialId == target?.materialId &&
      other.from == from;

  @override
  int get hashCode =>
      Object.hash(target?.source, target?.praiseId, target?.materialId, from);
}

@immutable
class ContributeFormState {
  const ContributeFormState({
    required this.draft,
    this.submit = const ContributeIdle(),
    this.quotaResetAt,
    this.rejectedError,
    this.rejectedFile,
  });

  final ContributionDraft draft;
  final ContributeSubmitState submit;
  final DateTime? quotaResetAt;
  final String? rejectedError;
  final String? rejectedFile;

  // Sentinela (não `??`): `??` nunca deixaria `copyWith` **limpar** um campo
  // para `null` (ex.: uma rejeição sem `file` depois de uma com `file`
  // manteria o `« (g.pdf)»` antigo na mensagem — bug reportado na revisão).
  ContributeFormState copyWith({
    ContributionDraft? draft,
    ContributeSubmitState? submit,
    Object? quotaResetAt = _sentinel,
    Object? rejectedError = _sentinel,
    Object? rejectedFile = _sentinel,
  }) => ContributeFormState(
    draft: draft ?? this.draft,
    submit: submit ?? this.submit,
    quotaResetAt: quotaResetAt == _sentinel
        ? this.quotaResetAt
        : quotaResetAt as DateTime?,
    rejectedError: rejectedError == _sentinel
        ? this.rejectedError
        : rejectedError as String?,
    rejectedFile: rejectedFile == _sentinel
        ? this.rejectedFile
        : rejectedFile as String?,
  );
}

const Object _sentinel = Object();

/// Um notifier por (alvo, rota de origem): abrir «Reportar» em dois louvores
/// não mistura rascunhos. Com alvo, o kind padrão é «Informação errada» (P2).
///
/// Riverpod 3 não tem `AutoDisposeFamilyNotifier`: o argumento do `family`
/// chega pelo construtor (`NotifierProvider.autoDispose.family` chama
/// `ContributeFormNotifier.new` com o `arg`), não por `build(arg)`.
class ContributeFormNotifier extends Notifier<ContributeFormState> {
  ContributeFormNotifier(this.arg);

  final ContributeFormArgs arg;

  @override
  ContributeFormState build() {
    final localDs = ref.watch(contributionDraftLocalDatasourceProvider);
    final savedDraft = localDs.read(arg);
    if (savedDraft != null &&
        savedDraft.attachments.any(
          (a) => a.bytes.isEmpty && a.localPath != null,
        )) {
      unawaited(() async {
        final hydrated = await localDs.hydrateDraft(savedDraft);
        if (hydrated != null && ref.mounted) {
          state = state.copyWith(draft: hydrated);
        }
      }());
    }
    return ContributeFormState(
      draft:
          savedDraft ??
          ContributionDraft(
            kind: ContributionKind.other,
            target: arg.target,
            appRoute: arg.from,
            sendDeviceData: true,
          ),
    );
  }

  void _draft(ContributionDraft d) {
    state = state.copyWith(draft: d, submit: const ContributeIdle());
    ref.read(contributionDraftLocalDatasourceProvider).write(arg, d);
  }

  void clearDraft() {
    ref.read(contributionDraftLocalDatasourceProvider).clear(arg);
    state = ContributeFormState(
      draft: ContributionDraft(
        kind: ContributionKind.other,
        target: arg.target,
        appRoute: arg.from,
        sendDeviceData: true,
      ),
    );
  }

  void setKind(ContributionKind kind, {String? title}) {
    // Trocar de kind limpa o subkind e os anexos que o novo kind não aceita
    // (bug só imagem).
    final keep = state.draft.attachments
        .where(
          (a) =>
              validateAttachment(
                name: a.name,
                size: a.size,
                kind: kind,
                currentCount: 0,
                // Só nos interessa se o *tipo* ainda serve para o novo kind
                // aqui — o teto da soma não deveria descartar um anexo já
                // aceito só por causa da troca de kind.
                currentTotalBytes: 0,
              ) ==
              null,
        )
        .toList();
    _draft(
      state.draft.copyWith(
        kind: kind,
        subkind: null,
        title: title ?? '',
        attachments: keep,
        sameDevice: null,
        otherDeviceNote: null,
      ),
    );
  }

  void setSubkind(ContributionSubkind? s, {String? title}) => _draft(
    state.draft.copyWith(subkind: s, title: title ?? state.draft.title),
  );
  void setTitle(String v) => _draft(state.draft.copyWith(title: v));
  void setBody(String v) => _draft(
    state.draft.copyWith(
      body: v,
      title: state.draft.title.isEmpty ||
              state.draft.title == deriveTitleFromBody(state.draft.body)
          ? deriveTitleFromBody(v)
          : state.draft.title,
    ),
  );
  void setSendDeviceData(bool v) =>
      _draft(state.draft.copyWith(sendDeviceData: v));
  void setMaterial(String? materialId) => _draft(
    state.draft.copyWith(
      target: state.draft.target?.copyWith(materialId: materialId),
    ),
  );
  void setMetadata({MetadataField? field, String? current, String? proposed}) =>
      _draft(
        state.draft.copyWith(
          metadataField: field ?? state.draft.metadataField,
          metadataCurrent: current ?? state.draft.metadataCurrent,
          metadataProposed: proposed ?? state.draft.metadataProposed,
        ),
      );
  void setDuplicate({String? praiseId, ContributionSource? source}) => _draft(
    state.draft.copyWith(
      duplicateOtherPraiseId: praiseId,
      duplicateOtherSource: source,
    ),
  );
  void setSuggestedKind(String? kindId) =>
      _draft(state.draft.copyWith(suggestedKindId: kindId));
  void setSameDevice(bool? v) => _draft(state.draft.copyWith(sameDevice: v));
  void setOtherDeviceNote(String v) =>
      _draft(state.draft.copyWith(otherDeviceNote: v));

  AttachmentError? addAttachment(ContributionAttachment a) {
    final err = validateAttachment(
      name: a.name,
      size: a.size,
      kind: state.draft.kind,
      currentCount: state.draft.attachments.length,
      currentTotalBytes: state.draft.attachments.fold(
        0,
        (sum, x) => sum + x.size,
      ),
    );
    if (err != null) return err;
    _draft(state.draft.copyWith(attachments: [...state.draft.attachments, a]));
    return null;
  }

  void setAttachments(List<ContributionAttachment> list) =>
      _draft(state.draft.copyWith(attachments: list));

  AttachmentError? replaceAttachment(
    int index,
    ContributionAttachment updated,
  ) {
    if (index < 0 || index >= state.draft.attachments.length) {
      return AttachmentError.typeNotAllowed;
    }
    final othersTotalBytes = state.draft.attachments
        .asMap()
        .entries
        .where((e) => e.key != index)
        .fold<int>(0, (sum, e) => sum + e.value.size);
    final err = validateAttachment(
      name: updated.name,
      size: updated.size,
      kind: state.draft.kind,
      currentCount: state.draft.attachments.length - 1,
      currentTotalBytes: othersTotalBytes,
    );
    if (err != null) return err;
    final next = [...state.draft.attachments];
    next[index] = updated;
    _draft(state.draft.copyWith(attachments: next));
    return null;
  }

  void removeAttachment(int i) => _draft(
    state.draft.copyWith(
      attachments: [...state.draft.attachments]..removeAt(i),
    ),
  );

  bool addLink(String url) {
    final v = url.trim();
    if (!isAllowedLink(v) || state.draft.links.length >= kMaxLinks) {
      return false;
    }
    _draft(state.draft.copyWith(links: [...state.draft.links, v]));
    return true;
  }

  void removeLink(int i) =>
      _draft(state.draft.copyWith(links: [...state.draft.links]..removeAt(i)));

  Future<void> submit({
    required DeviceSnapshot? device,
    required String appVersion,
  }) async {
    if (!state.draft.isValid) return;

    // `.future` (não `ref.read(authStateProvider).asData`): o build do
    // `AuthNotifier` é assíncrono — ler o `AsyncValue` sem aguardar pegaria
    // `AsyncLoading` (token nulo) sempre que o auth ainda não assentou.
    // Dentro do próprio `try`: se o build do `AuthNotifier` falhar (ex.:
    // sessão corrompida), isso também vira "sem sessão" — não deixa a
    // exceção escapar de `submit` como `unknown`.
    String? token;
    try {
      token = (await ref.read(authStateProvider.future))?.sessionToken;
    } on Object {
      token = null;
    }
    if (!ref.mounted) return;
    if (token == null) {
      state = state.copyWith(
        submit: const ContributeFailed(ContributeFailure.unauthorized),
      );
      return;
    }

    try {
      // Limpa erro/quota de uma tentativa anterior — sem isto, uma segunda
      // recusa sem `file` mostraria o `file` da primeira (sentinela no
      // `copyWith` acima resolve a mecânica; aqui é onde o novo envio
      // precisa mesmo zerá-los).
      state = state.copyWith(
        submit: const ContributeSending(0),
        quotaResetAt: null,
        rejectedError: null,
        rejectedFile: null,
      );
      // Dados do aparelho são incluídos quando consentido pelo usuário (marcado por padrão)
      final effectiveDevice = state.draft.sendDeviceData
          ? device
          : null;
      final payload = state.draft.toPayload(
        device: effectiveDevice?.toJson(),
        appVersion: appVersion,
      );
      final out = await ref
          .read(contributionsRemoteDatasourceProvider)
          .submit(
            sessionToken: token,
            payload: payload,
            attachments: state.draft.attachments,
            onProgress: (sent, total) {
              if (!ref.mounted) return;
              if (total > 0) {
                state = state.copyWith(
                  submit: ContributeSending(
                    sent / total,
                    sentBytes: sent,
                    totalBytes: total,
                  ),
                );
              }
            },
          );
      if (!ref.mounted) return;
      state = state.copyWith(submit: ContributeSent(out.id));
      await ref.read(contributionDraftLocalDatasourceProvider).clear(arg);
    } on ContributionQuotaExceeded catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(
        submit: const ContributeFailed(ContributeFailure.quota),
        quotaResetAt: e.resetAt,
      );
    } on ContributionRejected catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(
        submit: const ContributeFailed(ContributeFailure.rejected),
        rejectedError: e.error,
        rejectedFile: e.file,
      );
    } on AuthUnauthorizedException {
      if (!ref.mounted) return;
      state = state.copyWith(
        submit: const ContributeFailed(ContributeFailure.unauthorized),
      );
    } on DioException catch (e) {
      if (!ref.mounted) return;
      final offline =
          e.type == DioExceptionType.connectionError ||
          e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.sendTimeout ||
          (e.response?.statusCode == 503);
      state = state.copyWith(
        submit: ContributeFailed(
          offline ? ContributeFailure.offline : ContributeFailure.unknown,
        ),
      );
    } on Object catch (e) {
      if (!ref.mounted) return;
      debugPrint('[contributions] submit falhou: $e');
      state = state.copyWith(
        submit: const ContributeFailed(ContributeFailure.unknown),
      );
    }
  }
}

final contributeFormProvider = NotifierProvider.autoDispose
    .family<ContributeFormNotifier, ContributeFormState, ContributeFormArgs>(
      ContributeFormNotifier.new,
    );
