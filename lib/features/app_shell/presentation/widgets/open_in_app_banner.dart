import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/platform/platform_capabilities_provider.dart';
import '../../../../core/theme/color_extensions.dart';
import '../../../../core/utils/app_deep_link_url.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../pdf_reader/presentation/providers/reader_fullscreen_provider.dart';

typedef AppDeepLinkLauncher = Future<bool> Function(Uri uri);

Future<bool> launchAppDeepLink(Uri uri) =>
    launchUrl(uri, mode: LaunchMode.externalApplication);

class OpenInAppBanner extends ConsumerWidget {
  const OpenInAppBanner({
    required this.child,
    this.currentUri,
    this.launcher = launchAppDeepLink,
    super.key,
  });

  final Widget child;
  final Uri? currentUri;
  final AppDeepLinkLauncher launcher;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isWeb = ref.watch(platformCapabilitiesProvider).isWeb;
    // O banner envolve o router inteiro (app.dart), fora do ShellScaffold:
    // sem esta guarda ele sobraria no fullscreen dos leitores, onde todas
    // as barras são ocultadas via readerFullscreenProvider.
    final isFullscreen = ref.watch(readerFullscreenProvider);
    if (!isWeb || isFullscreen) return child;

    final l10n = AppLocalizations.of(context)!;
    return Column(
      children: [
        Semantics(
          container: true,
          label: l10n.openInAppBannerDescription,
          child: Material(
            color: AppColors.background,
            child: SafeArea(
              bottom: false,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
                decoration: const BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: AppColors.gold, width: 2),
                  ),
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final showDescription = constraints.maxWidth >= 600;
                    return Row(
                      children: [
                        const Icon(
                          Icons.phone_android,
                          color: AppColors.goldLight,
                        ),
                        const SizedBox(width: 12),
                        if (showDescription) ...[
                          Expanded(
                            child: Text(
                              l10n.openInAppBannerDescription,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.textLight,
                                fontSize: 14,
                                height: 1.3,
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                        ] else
                          const Spacer(),
                        FilledButton.icon(
                          key: const ValueKey('open-in-app-button'),
                          onPressed: () => _openApp(context),
                          icon: const Icon(Icons.open_in_new, size: 18),
                          label: Text(l10n.openInAppButton),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.gold,
                            foregroundColor: AppColors.title,
                            minimumSize: const Size(0, 44),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
        Expanded(child: child),
      ],
    );
  }

  Future<void> _openApp(BuildContext context) async {
    final deepLink = buildCustomSchemeDeepLink(currentUri ?? Uri.base);
    var opened = false;
    try {
      opened = await launcher(deepLink);
    } on PlatformException catch (error) {
      debugPrint('[open-in-app] launcher falhou: $error');
    }
    if (!context.mounted || opened) return;
    showAppSnackbar(
      context,
      AppLocalizations.of(context)!.openInAppBannerError,
    );
  }
}
