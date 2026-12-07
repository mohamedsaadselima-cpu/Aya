import 'package:flutter/material.dart';
import '../theme/aya_design.dart';

class GridServiceCard extends StatelessWidget {
  final ThemeData theme;
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const GridServiceCard({
    super.key,
    required this.theme,
    required this.icon,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: theme.cardColor,
      elevation: 2,
      // Clip to the card shape so nothing can paint over the tile next to it.
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: (Theme.of(context).textTheme.bodyLarge?.color ?? Aya.textPrimary)
              .withValues(alpha: 0.04),
          width: 1.0,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 12.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: Aya.gold.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: Aya.gold, size: 18),
              ),
              const SizedBox(height: 8),
              // Flexible so a long title or a large system font shrinks to the
              // cell instead of overflowing it.
              Flexible(
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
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
