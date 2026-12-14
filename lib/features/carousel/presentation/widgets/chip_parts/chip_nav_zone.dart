import 'package:coldigui/core/theme/color_extensions.dart';
import 'package:flutter/material.dart';

/// Largura ergonômica da zona de seta no mobile (`< 700 px`).
const chipNavZoneWidthCompact = 44.0;

/// Largura ergonômica da zona de seta em tablet/desktop (`>= 700 px`).
const chipNavZoneWidthExpanded = 48.0;

/// Largura padrão da zona de seta (mobile).
const chipNavZoneWidth = chipNavZoneWidthCompact;

/// Tamanho do ícone da seta no mobile (`< 700 px`).
const chipNavIconSizeCompact = 28.0;

/// Tamanho do ícone da seta em tablet/desktop (`>= 700 px`).
const chipNavIconSizeExpanded = 30.0;

/// Altura mínima de toque do chip com setas.
const chipNavZoneMinHeight = 48.0;

/// Zona de toque «anterior / próximo» dentro do chip — o chip **é** o
/// carrossel.
///
/// Sempre desenhada: nos extremos da lista fica a 35 % e sem `onTap`, para a
/// pessoa saber que é ali que se troca de louvor mesmo quando não dá.
class ChipNavZone extends StatelessWidget {
  const ChipNavZone({
    required this.icon,
    required this.tooltip,
    required this.enabled,
    this.width = chipNavZoneWidthCompact,
    this.iconSize = chipNavIconSizeCompact,
    this.onTap,
    super.key,
  });

  final IconData icon;
  final String tooltip;
  final bool enabled;
  final double width;
  final double iconSize;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1 : 0.35,
      child: Material(
        color: AppColors.textLight.withValues(alpha: 0.06),
        child: Tooltip(
          message: tooltip,
          child: InkWell(
            onTap: enabled ? onTap : null,
            child: SizedBox(
              width: width,
              child: Center(
                child: Icon(icon, color: AppColors.card, size: iconSize),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
