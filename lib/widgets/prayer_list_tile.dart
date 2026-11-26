import 'package:material_ui/material_ui.dart';

import '../models/prayer.dart';
import '../utils/constants.dart';
import '../utils/markdown_utils.dart';

/// Displays the title portion of a prayer in list tiles.
///
/// Handles the `number`, `prayerName`, and `content` fields consistently
/// across category, search, and favorites lists.
class PrayerTileTitle extends StatelessWidget {
  final Prayer prayer;
  final double? fontSize;

  const PrayerTileTitle({super.key, required this.prayer, this.fontSize});

  @override
  Widget build(BuildContext context) {
    final content = prayer.number != null
        ? '${prayer.number}. ${flattenContent(prayer.content)}'
        : flattenContent(prayer.content);

    if (prayer.prayerName != null && prayer.prayerName!.isNotEmpty) {
      final hasContent = content.isNotEmpty;
      return RichText(
        text: TextSpan(
          style: TextStyle(
            fontWeight: FontWeight.w500,
            fontSize: fontSize,
            color: Theme.of(context).colorScheme.onSurface,
          ),
          children: [
            TextSpan(
              text: prayer.prayerName,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            if (hasContent) TextSpan(text: '  —  $content'),
          ],
        ),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      );
    }

    return Text(
      content,
      style: TextStyle(fontWeight: FontWeight.w500, fontSize: fontSize),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    );
  }
}

/// Returns the word count of the prayer content.
int prayerWordCount(Prayer prayer) {
  return prayer.wordCount;
}

/// A consistent card-style prayer list tile with optional favorite toggle,
/// tablet selection state, and author/word-count metadata.
class PrayerListTile extends StatelessWidget {
  final Prayer prayer;
  final bool isFavorite;
  final bool isTablet;
  final bool isSelected;
  final VoidCallback onTap;
  final VoidCallback onFavoriteToggle;

  const PrayerListTile({
    super.key,
    required this.prayer,
    required this.isFavorite,
    this.isTablet = false,
    this.isSelected = false,
    required this.onTap,
    required this.onFavoriteToggle,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: isSelected
          ? Theme.of(
              context,
            ).colorScheme.primaryContainer.withValues(alpha: 0.5)
          : null,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: isSelected
            ? BorderSide(
                color: Theme.of(context).colorScheme.primary,
                width: 1.5,
              )
            : BorderSide.none,
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        title: PrayerTileTitle(prayer: prayer, fontSize: isTablet ? 18 : null),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Wrap(
            spacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              GestureDetector(
                onTap: onFavoriteToggle,
                child: Icon(
                  isFavorite ? Icons.favorite : Icons.favorite_border,
                  size: 20,
                  color: isFavorite ? AppColors.accent : null,
                ),
              ),
              if (prayer.author != null && prayer.author!.isNotEmpty)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '—',
                      style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      prayer.author!,
                      style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              if (prayer.content.isNotEmpty)
                _metaRow(
                  context,
                  Icons.short_text,
                  '${prayerWordCount(prayer)}',
                ),
            ],
          ),
        ),
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Widget _metaRow(BuildContext context, IconData icon, String text) {
    final color = Theme.of(context).colorScheme.onSurfaceVariant;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 4),
        Text(text, style: TextStyle(fontSize: 12, color: color)),
      ],
    );
  }
}
