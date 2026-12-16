import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/route_paths.dart';
import '../../domain/entities/contribution_kind.dart';
import '../../domain/entities/contribution_target.dart';
import 'screen_capture_service.dart';

/// Abre o formulário com o alvo, a rota de origem (`from`) e o print automático
/// da tela atual (quando disponível no [appScreenCaptureKey]).
Future<void> openContribute(
  BuildContext context, {
  ContributionTarget? target,
}) async {
  final router = GoRouter.of(context);
  final from = router.routerDelegate.currentConfiguration.uri.toString();

  final isSensitiveOrSelf =
      from.startsWith(RoutePaths.contribute) || from.contains('login');
  if (!isSensitiveOrSelf && appScreenCaptureKey.currentContext != null) {
    final shot = await captureCurrentScreen();
    if (shot != null && context.mounted) {
      try {
        ProviderScope.containerOf(
          context,
          listen: false,
        ).read(pendingAutoScreenshotProvider.notifier).set(shot);
      } catch (_) {}
    }
  }

  if (!context.mounted) return;
  final uri = Uri(
    path: RoutePaths.contribute,
    queryParameters: {
      if (target != null) 'source': target.source.wireName,
      if (target?.praiseId != null) 'praiseId': target!.praiseId,
      if (target?.materialId != null) 'materialId': target!.materialId,
      'from': from,
    },
  );
  router.push(uri.toString());
}

ContributionTarget? targetFromQuery(Map<String, String> q) {
  final source = ContributionSource.values
      .where((s) => s.wireName == q['source'])
      .firstOrNull;
  if (source == null) return null;
  return ContributionTarget(
    source: source,
    praiseId: q['praiseId'],
    materialId: q['materialId'],
  );
}
