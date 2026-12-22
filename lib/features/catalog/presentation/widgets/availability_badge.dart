import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/book_item.dart';

class AvailabilityBadge extends StatelessWidget {
  const AvailabilityBadge({required this.book, super.key});

  final BookItem book;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    final (background, foreground, border, icon) = !book.hasKnownAvailability
        ? (
            colors.surfaceContainerLow,
            colors.onSurfaceVariant,
            colors.outlineVariant,
            Icons.help_outline,
          )
        : book.hasAvailableCopies
            ? (
                const Color(0xFFE3F2E6),
                const Color(0xFF1B5E20),
                const Color(0xFF66BB6A),
                Icons.check_circle_outline,
              )
            : (
                colors.surfaceContainerHighest,
                colors.onSurfaceVariant,
                colors.outlineVariant,
                Icons.remove_circle_outline,
              );

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.spacingSm,
        vertical: AppTheme.spacingXs,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: foreground),
          const SizedBox(width: AppTheme.spacingXs),
          Text(
            book.availabilityLabel,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: foreground,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }
}
