import 'package:material_ui/material_ui.dart';

import '../../data/models.dart';
import '../../theme/app_theme.dart';
import '../../util/fmt.dart';

IconData categoryIcon(String key) {
  switch (key) {
    case 'cut':
      return Icons.content_cut_rounded;
    case 'spa':
      return Icons.face_retouching_natural_outlined;
    case 'medical':
      return Icons.medical_services_outlined;
    case 'fitness':
      return Icons.fitness_center_rounded;
    case 'leaf':
      return Icons.spa_outlined;
    case 'camera':
      return Icons.photo_camera_outlined;
    case 'car':
      return Icons.directions_car_outlined;
    case 'school':
      return Icons.school_outlined;
    case 'music':
      return Icons.music_note_outlined;
    default:
      return Icons.grid_view_rounded;
  }
}

/// Soft paper card with a hairline border — the base surface of the app.
class PaperCard extends StatelessWidget {
  const PaperCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 22,
    this.color = AppColors.card,
    this.border = true,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color color;
  final bool border;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: border ? const BorderSide(color: AppColors.line) : BorderSide.none,
    );
    return Material(
      color: color,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// Provider photo with a graceful gradient fallback when the provider has no
/// photo in the catalogue.
class ProviderPhoto extends StatelessWidget {
  const ProviderPhoto({
    super.key,
    required this.provider,
    this.width,
    this.height,
    this.radius = 18,
  });

  final Provider provider;
  final double? width;
  final double? height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final accent = Color(provider.accent);
    final child = provider.photo == null
        ? _fallback(accent)
        : Image.asset(
            provider.asset,
            width: width,
            height: height,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stack) => _fallback(accent),
          );
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(width: width, height: height, child: child),
    );
  }

  Widget _fallback(Color accent) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [accent, Color.lerp(accent, AppColors.ink, 0.45)!],
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        provider.name.characters.first,
        style: TextStyle(
          fontFamily: 'Messiri',
          fontSize: (height ?? 80) * 0.32,
          fontWeight: FontWeight.w700,
          color: Colors.white.withValues(alpha: 0.92),
        ),
      ),
    );
  }
}

class RatingPill extends StatelessWidget {
  const RatingPill({super.key, required this.rating, this.reviews, this.dark = false});

  final double rating;
  final int? reviews;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.star_rounded, size: 16, color: AppColors.star),
        const SizedBox(width: 3),
        Text(
          rating.toStringAsFixed(1),
          style: TextStyle(
            fontFamily: 'Plex',
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: dark ? Colors.white : AppColors.ink,
          ),
        ),
        if (reviews != null) ...[
          const SizedBox(width: 4),
          Text(
            '($reviews)',
            style: TextStyle(
              fontFamily: 'Plex',
              fontSize: 12,
              color: dark ? Colors.white70 : AppColors.ink3,
            ),
          ),
        ],
      ],
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.action,
    this.onAction,
  });

  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Text(title, style: Theme.of(context).textTheme.headlineSmall),
          const Spacer(),
          if (action != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: const Size(0, 32),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(action!),
            ),
        ],
      ),
    );
  }
}

class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    required this.color,
    this.background,
    this.icon,
  });

  final String label;
  final Color color;
  final Color? background;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background ?? color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Plex',
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 74,
              height: 74,
              decoration: const BoxDecoration(
                color: AppColors.primarySoft,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 32, color: AppColors.primary),
            ),
            const SizedBox(height: 16),
            Text(title,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            if (action != null) ...[const SizedBox(height: 20), action!],
          ],
        ),
      ),
    );
  }
}

/// Small labelled row used across booking details.
class InfoRow extends StatelessWidget {
  const InfoRow({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
    this.ltr = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;
  final bool ltr;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppColors.ink3),
          const SizedBox(width: 10),
          Text(label,
              style: const TextStyle(
                  fontFamily: 'Plex', fontSize: 12.5, color: AppColors.ink3)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              ltr ? '\u202A$value\u202C' : value,
              textAlign: TextAlign.left,
              style: TextStyle(
                fontFamily: 'Plex',
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: valueColor ?? AppColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class PriceTag extends StatelessWidget {
  const PriceTag({super.key, required this.price, this.size = 16, this.color});

  final int price;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Text(
      egp(price),
      style: TextStyle(
        fontFamily: 'Messiri',
        fontSize: size,
        fontWeight: FontWeight.w700,
        color: color ?? AppColors.ink,
      ),
    );
  }
}
