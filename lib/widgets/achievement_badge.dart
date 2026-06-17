import 'package:flutter/material.dart';
import '../app/theme.dart';
import '../core/models/achievement.dart';

class AchievementBadge extends StatelessWidget {
  const AchievementBadge({
    super.key,
    required this.achievement,
    this.size = 72.0,
  });

  final Achievement achievement;
  final double size;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isUnlocked = achievement.isUnlocked;

    // Grayscale matrix
    const grayscaleMatrix = ColorFilter.matrix(<double>[
      0.2126, 0.7152, 0.0722, 0, 0,
      0.2126, 0.7152, 0.0722, 0, 0,
      0.2126, 0.7152, 0.0722, 0, 0,
      0,      0,      0,      1, 0,
    ]);

    Widget badgeContent = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: isUnlocked
            ? const LinearGradient(
                colors: [
                  TerritorioColors.primaryDark,
                  TerritorioColors.primary,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : null,
        color: isUnlocked ? null : TerritorioColors.surfaceVariant,
        border: Border.all(
          color: isUnlocked
              ? TerritorioColors.primary.withAlpha(200)
              : TerritorioColors.divider,
          width: 2.0,
        ),
        boxShadow: isUnlocked
            ? [
                BoxShadow(
                  color: TerritorioColors.primary.withAlpha(80),
                  blurRadius: 10.0,
                  spreadRadius: 2.0,
                )
              ]
            : [],
      ),
      child: Center(
        child: Icon(
          achievement.icon,
          size: size * 0.45,
          color: isUnlocked ? TerritorioColors.background : TerritorioColors.textDisabled,
        ),
      ),
    );

    // If locked, apply grayscale and add lock overlay
    if (!isUnlocked) {
      badgeContent = ColorFiltered(
        colorFilter: grayscaleMatrix,
        child: Stack(
          alignment: Alignment.center,
          children: [
            badgeContent,
            Container(
              width: size,
              height: size,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.transparent,
              ),
              child: Align(
                alignment: Alignment.bottomRight,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    color: TerritorioColors.surfaceElevated,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.lock_rounded,
                    size: size * 0.22,
                    color: TerritorioColors.textDisabled,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        badgeContent,
        const SizedBox(height: 8),
        Text(
          achievement.title,
          style: textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.bold,
            color: isUnlocked ? TerritorioColors.textPrimary : TerritorioColors.textDisabled,
            fontSize: 12,
          ),
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 2),
        Text(
          achievement.description,
          style: textTheme.bodySmall?.copyWith(
            color: TerritorioColors.textDisabled,
            fontSize: 10,
          ),
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}
