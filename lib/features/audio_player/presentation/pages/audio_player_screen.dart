import 'dart:async';

import 'package:coldigui/core/routing/route_paths.dart';
import 'package:coldigui/core/utils/url_sync_params.dart';
import 'package:coldigui/features/audio_player/presentation/utils/open_audio_in_player.dart';
import 'package:coldigui/features/audio_player/presentation/widgets/audio_player_bottom_sheet.dart';
import 'package:coldigui/features/catalog/presentation/providers/catalog_material_lookup_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

export '../widgets/audio_player_bottom_sheet.dart'
    show audioPlayerCanAddFlag, formatAudioSpeed, kAudioSpeedOptions;

/// Ponte leve para deep links de `/audio`.
///
/// O player completo agora vive no [AudioPlayerBottomSheet]. Ao cair em `/audio`
/// por URL externa, carrega a faixa (se informada), volta para a Home e abre
/// o Bottom Sheet automaticamente.
class AudioPlayerScreen extends ConsumerStatefulWidget {
  const AudioPlayerScreen({this.queryParams = const {}, super.key});

  final Map<String, String> queryParams;

  @override
  ConsumerState<AudioPlayerScreen> createState() => _AudioPlayerScreenState();
}

class _AudioPlayerScreenState extends ConsumerState<AudioPlayerScreen> {
  var _handled = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _redirectToSheet());
  }

  Future<void> _redirectToSheet() async {
    if (_handled || !mounted) return;
    _handled = true;

    final audioId = widget.queryParams[UrlSyncParams.audioId];
    if (audioId != null && audioId.isNotEmpty) {
      final track = ref.read(catalogMaterialLookupProvider).audioTrack(audioId);
      if (track != null) {
        unawaited(playAudioInSession(ref: ref, track: track));
      }
    }

    final navContext = Navigator.of(context, rootNavigator: true).context;
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      if (router.canPop()) {
        router.pop();
      } else {
        router.go(RoutePaths.home);
      }
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (navContext.mounted) {
        unawaited(showAudioPlayerBottomSheet(navContext));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return const SizedBox.shrink();
  }
}
