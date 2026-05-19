import 'package:flutter/material.dart';

import '../models/info_item.dart';
import '../utils/date_format_utils.dart';

class InfoItemCard extends StatelessWidget {
  const InfoItemCard({
    required this.item,
    this.onTap,
    super.key,
  });

  final InfoItem item;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      item.title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: colorScheme.primary.withAlpha(31),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      child: Text(
                        InfoItem.typeLabel(item.type),
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                              color: colorScheme.primary,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                _notePreview,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Colors.black87,
                      height: 1.45,
                    ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                runSpacing: 8,
                children: [
                  _MetaItem(
                    icon: Icons.schedule_outlined,
                    text: DateFormatUtils.formatDateTime(item.eventTime),
                  ),
                  if (item.location != null && item.location!.isNotEmpty)
                    _MetaItem(
                      icon: Icons.place_outlined,
                      text: item.location!,
                    ),
                  _MetaItem(
                    icon: Icons.add_circle_outline,
                    text: DateFormatUtils.formatCreatedAt(item.createdAt),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String get _notePreview {
    final source = item.note.trim().isEmpty ? item.rawText : item.note;
    final compact = source.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (compact.length <= 72) {
      return compact;
    }
    return '${compact.substring(0, 72)}...';
  }
}

class _MetaItem extends StatelessWidget {
  const _MetaItem({
    required this.icon,
    required this.text,
  });

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: Colors.black45),
        const SizedBox(width: 4),
        Text(
          text,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Colors.black54,
              ),
        ),
      ],
    );
  }
}
