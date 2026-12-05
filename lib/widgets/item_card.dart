import 'package:flutter/material.dart';

import '../core/formatters.dart';
import '../core/theme.dart';
import '../models/models.dart';
import 'common.dart';

class ItemCard extends StatelessWidget {
  const ItemCard({
    super.key,
    required this.item,
    required this.onTap,
    this.showAvailability = false,
  });

  final Item item;
  final VoidCallback onTap;
  final bool showAvailability;

  @override
  Widget build(BuildContext context) {
    final isUnavailable = showAvailability && !item.isAvailable;
    final isOutOfStock = item.stock <= 0 || (!showAvailability && item.soldOut);
    final overlayLabel = isUnavailable
        ? 'Tidak tersedia'
        : (isOutOfStock ? 'Habis' : null);
    final hasOverlay = overlayLabel != null;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Opacity(
        opacity: hasOverlay ? 0.78 : 1,
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: cardDecoration().copyWith(
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  final imgSize = constraints.maxWidth;
                  return SizedBox(
                    width: imgSize,
                    height: imgSize,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        NetImage(item.imageUrl, size: imgSize, radius: 10),
                        if (hasOverlay)
                          Positioned.fill(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Container(
                                color: Colors.black.withOpacity(0.5),
                                alignment: Alignment.center,
                                child: Text(
                                  overlayLabel,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 6),
              Text(
                item.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13.5,
                  height: 1.2,
                ),
              ),
              if (item.categoryName != null &&
                  item.categoryName!.trim().isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  item.categoryName!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                    height: 1.2,
                  ),
                ),
              ],
              const Spacer(),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      rupiah(item.price),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: item.soldOut
                            ? AppColors.textSecondary
                            : AppColors.primary,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        height: 1.2,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    hasOverlay ? overlayLabel : 'Stok ${item.stock}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: item.soldOut
                          ? AppColors.danger
                          : item.lowStock
                          ? AppColors.warning
                          : AppColors.textSecondary,
                      fontSize: 11,
                      height: 1.2,
                      fontWeight: item.soldOut || item.lowStock
                          ? FontWeight.w600
                          : FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
