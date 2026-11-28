import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../localization/language_provider.dart';
import '../../models/crop_catalog.dart';
import '../theme/cropsight_theme.dart';

/// Light Material 3 AppBar matching the CropSight v2 Figma design.
class CsAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final VoidCallback? onBack;
  final Widget? trailing;

  const CsAppBar({
    super.key,
    required this.title,
    this.onBack,
    this.trailing,
  });

  @override
  Size get preferredSize => const Size.fromHeight(57);

  @override
  Widget build(BuildContext context) {
    final canPop = onBack != null || Navigator.of(context).canPop();
    return Container(
      decoration: const BoxDecoration(
        color: CropSightTheme.background,
        border: Border(bottom: BorderSide(color: CropSightTheme.border, width: 1)),
      ),
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 56,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              children: [
                SizedBox(
                  width: 48,
                  child: canPop
                      ? Center(
                          child: CsIconButton(
                            tooltip: 'Back',
                            icon: Icons.arrow_back,
                            onPressed: onBack ?? () => Navigator.of(context).maybePop(),
                          ),
                        )
                      : null,
                ),
                Expanded(
                  child: Text(
                    title,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.1,
                      color: CropSightTheme.textPrimary,
                    ),
                  ),
                ),
                SizedBox(
                  width: 48,
                  child: trailing != null ? Center(child: trailing) : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class CsIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final Color color;
  final double size;

  const CsIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    this.onPressed,
    this.color = CropSightTheme.brandDark,
    this.size = 24,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          splashColor: color.withValues(alpha: 0.15),
          highlightColor: color.withValues(alpha: 0.10),
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(icon, size: size, color: color),
          ),
        ),
      ),
    );
  }
}

class CsSectionTitle extends StatelessWidget {
  final String title;
  final IconData? icon;
  final EdgeInsetsGeometry padding;

  const CsSectionTitle(
    this.title, {
    super.key,
    this.icon,
    this.padding = const EdgeInsets.only(bottom: 8),
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 20, color: CropSightTheme.brand),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                height: 1.27,
                color: CropSightTheme.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class CsDivider extends StatelessWidget {
  final double verticalMargin;

  const CsDivider({super.key, this.verticalMargin = 20});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: verticalMargin),
      child: const Divider(height: 1, thickness: 1, color: CropSightTheme.border),
    );
  }
}

class CsSeverityText extends StatelessWidget {
  final String severity;
  final double fontSize;

  const CsSeverityText({
    super.key,
    required this.severity,
    this.fontSize = 16,
  });

  @override
  Widget build(BuildContext context) {
    final lang = Provider.of<LanguageProvider>(context);
    return Text(
      lang.severityLabel(severity),
      style: TextStyle(
        fontSize: fontSize,
        fontWeight: FontWeight.bold,
        color: CropSightTheme.severityColor(severity),
      ),
    );
  }
}

class CsSeverityBadge extends StatelessWidget {
  final String severity;

  const CsSeverityBadge({super.key, required this.severity});

  @override
  Widget build(BuildContext context) {
    final lang = Provider.of<LanguageProvider>(context);
    final color = CropSightTheme.severityColor(severity);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 4),
          Text(
            lang.severityLabel(severity),
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class CsLogo extends StatelessWidget {
  final double size;

  const CsLogo({super.key, this.size = 108});

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/icons/cropsight_logo_v2.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) => Image.asset(
        'assets/icons/app_icon.png',
        width: size,
        height: size,
        fit: BoxFit.contain,
      ),
    );
  }
}

/// Horizontal scrollable crop module pill selector (Home light style & Camera dark overlay style).
class CropPicker extends StatelessWidget {
  final String selectedCropId;
  final ValueChanged<String> onChanged;
  final bool dark;
  final EdgeInsetsGeometry padding;

  const CropPicker({
    super.key,
    required this.selectedCropId,
    required this.onChanged,
    this.dark = false,
    this.padding = const EdgeInsets.symmetric(horizontal: 24),
  });

  @override
  Widget build(BuildContext context) {
    final lang = Provider.of<LanguageProvider>(context);

    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: padding,
        itemCount: CropCatalog.crops.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final crop = CropCatalog.crops[index];
          final active = crop.id == selectedCropId;

          final Color bgColor;
          final Color fgColor;
          final BoxBorder? border;
          final List<BoxShadow>? shadows;

          if (dark) {
            bgColor = active ? Colors.white : Colors.black.withValues(alpha: 0.45);
            fgColor = active ? CropSightTheme.brandDark : Colors.white;
            border = active
                ? null
                : Border.all(color: Colors.white.withValues(alpha: 0.18));
            shadows = null;
          } else {
            bgColor = active ? CropSightTheme.brand : Colors.white;
            fgColor = active ? Colors.white : CropSightTheme.brandDark;
            border = active
                ? null
                : Border.all(color: CropSightTheme.brandBorderSoft, width: 1);
            shadows = active
                ? [
                    BoxShadow(
                      color: CropSightTheme.brand.withValues(alpha: 0.35),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null;
          }

          final Color betaBg;
          final Color betaFg;
          if (active) {
            betaBg = dark
                ? CropSightTheme.brandSoft
                : Colors.white.withValues(alpha: 0.25);
            betaFg = dark ? CropSightTheme.brand : Colors.white;
          } else {
            betaBg = dark
                ? Colors.white.withValues(alpha: 0.20)
                : CropSightTheme.betaBg;
            betaFg = dark ? Colors.white : CropSightTheme.betaText;
          }

          return GestureDetector(
            onTap: () => onChanged(crop.id),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              padding: const EdgeInsets.fromLTRB(4, 4, 12, 4),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(999),
                border: border,
                boxShadow: shadows,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildCropAvatar(crop),
                  const SizedBox(width: 8),
                  Text(
                    crop.label(lang.isTagalog),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: fgColor,
                    ),
                  ),
                  if (crop.isBeta) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1.5,
                      ),
                      decoration: BoxDecoration(
                        color: betaBg,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        'BETA',
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.4,
                          color: betaFg,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildCropAvatar(CropModule crop) {
    if (crop.sampleAsset != null) {
      return ClipOval(
        child: Image.asset(
          crop.sampleAsset!,
          width: 28,
          height: 28,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _iconAvatar(crop),
        ),
      );
    }
    return _iconAvatar(crop);
  }

  Widget _iconAvatar(CropModule crop) {
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: crop.softColor,
        shape: BoxShape.circle,
        border: Border.all(color: crop.accentColor.withValues(alpha: 0.35)),
      ),
      child: Icon(crop.icon, size: 16, color: crop.accentColor),
    );
  }
}

void showCsToast(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF323232),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 20),
        duration: const Duration(milliseconds: 2600),
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Color(0xFF81C784), size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(fontSize: 14, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
}
