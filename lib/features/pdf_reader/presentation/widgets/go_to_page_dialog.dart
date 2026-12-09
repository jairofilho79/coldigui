import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/color_extensions.dart';
import '../../../../l10n/app_localizations.dart';

/// Diálogo "ir para página" (spec A.3 C16) — lista horizontal quebrável de
/// chips táteis (1..[pageCount]). Um toque escolhe e navega imediatamente;
/// devolve o número da página via `Navigator.pop<int>`, ou `null` se fechado.
///
/// Acionado pelo toque no indicador de página ([PdfReaderPageIndicator]) e
/// pela tecla `G` ([PdfPageKeyboardPolicy] / [PdfReaderPageKeyHandler]).
class GoToPageDialog extends StatelessWidget {
  const GoToPageDialog({required this.pageCount, this.initialPage, super.key});

  /// Total de páginas do documento.
  final int pageCount;

  /// Página atual destacada na lista de chips, opcional.
  final int? initialPage;

  /// Abre o diálogo e devolve a página escolhida, ou `null` se cancelado.
  static Future<int?> show(
    BuildContext context, {
    required int pageCount,
    int? initialPage,
  }) {
    return showDialog<int>(
      context: context,
      builder: (_) =>
          GoToPageDialog(pageCount: pageCount, initialPage: initialPage),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final screenSize = MediaQuery.sizeOf(context);
    final maxDialogWidth = math.min(screenSize.width - 48, 380.0);
    final maxBodyHeight = math.min(screenSize.height * 0.55, 360.0);
    final currentPage = initialPage?.clamp(1, math.max(1, pageCount)).toInt();

    return Dialog(
      backgroundColor: AppColors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: AppColors.gold.withValues(alpha: 0.55),
          width: 1.2,
        ),
      ),
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxDialogWidth),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n?.readerGoToPageTitle ?? 'Ir para página',
                          style: const TextStyle(
                            color: AppColors.title,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (currentPage != null && pageCount > 0) ...[
                          const SizedBox(height: 2),
                          Text(
                            l10n?.readerGoToPageSubtitle(
                                  currentPage,
                                  pageCount,
                                ) ??
                                'Página $currentPage de $pageCount',
                            style: TextStyle(
                              color: AppColors.title.withValues(alpha: 0.72),
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: l10n?.readerGoToPageCancel ?? 'Cancelar',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                    color: AppColors.title.withValues(alpha: 0.75),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              ConstrainedBox(
                constraints: BoxConstraints(maxHeight: maxBodyHeight),
                child: pageCount > 40
                    ? GridView.builder(
                        padding: const EdgeInsets.only(right: 4, bottom: 2),
                        gridDelegate:
                            const SliverGridDelegateWithMaxCrossAxisExtent(
                              maxCrossAxisExtent: 64,
                              mainAxisSpacing: 10,
                              crossAxisSpacing: 10,
                              mainAxisExtent: 44,
                            ),
                        itemCount: pageCount,
                        itemBuilder: (context, index) {
                          final page = index + 1;
                          return _PageNumberChip(
                            pageNumber: page,
                            isCurrent: page == currentPage,
                            onTap: () => Navigator.of(context).pop(page),
                          );
                        },
                      )
                    : SingleChildScrollView(
                        padding: const EdgeInsets.only(right: 4, bottom: 2),
                        child: Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          alignment: WrapAlignment.center,
                          children: [
                            for (var page = 1; page <= pageCount; page++)
                              _PageNumberChip(
                                pageNumber: page,
                                isCurrent: page == currentPage,
                                onTap: () => Navigator.of(context).pop(page),
                              ),
                          ],
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PageNumberChip extends StatelessWidget {
  const _PageNumberChip({
    required this.pageNumber,
    required this.isCurrent,
    required this.onTap,
  });

  final int pageNumber;
  final bool isCurrent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final background = isCurrent ? AppColors.title : Colors.white;
    final foreground = isCurrent ? AppColors.textLight : AppColors.title;
    final borderColor = isCurrent
        ? AppColors.gold
        : AppColors.title.withValues(alpha: 0.22);

    return Semantics(
      button: true,
      selected: isCurrent,
      child: Material(
        color: background,
        elevation: isCurrent ? 2 : 0,
        shadowColor: Colors.black26,
        shape: StadiumBorder(
          side: BorderSide(color: borderColor, width: isCurrent ? 1.6 : 1),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          splashColor: AppColors.gold.withValues(alpha: 0.28),
          highlightColor: AppColors.gold.withValues(alpha: 0.16),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 56, minHeight: 42),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Center(
                widthFactor: 1,
                child: Text(
                  '$pageNumber',
                  style: TextStyle(
                    color: foreground,
                    fontSize: 15,
                    fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
