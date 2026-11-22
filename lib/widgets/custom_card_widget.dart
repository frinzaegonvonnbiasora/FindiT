import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/item_model.dart';
import 'campus_item_image.dart';

/// Campus Meridian lost & found card component matching Stitch design system
class CustomCardWidget extends StatelessWidget {
  final ItemModel item;
  final VoidCallback onTap;

  const CustomCardWidget({
    super.key,
    required this.item,
    required this.onTap,
  });

  String _formatTimeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inSeconds < 60) return 'just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return DateFormat('MMM d').format(dt);
  }

  bool _isUrgentItem(ItemModel item) {
    if (item.status != ItemStatus.lost) return false;
    final title = item.title.toLowerCase();
    final desc = item.description.toLowerCase();
    final cat = item.category.toLowerCase();
    return cat.contains('id') ||
        cat.contains('key') ||
        cat.contains('wallet') ||
        title.contains('id') ||
        title.contains('key') ||
        title.contains('wallet') ||
        title.contains('dorm') ||
        desc.contains('urgent');
  }

  IconData _categoryIcon(String category) {
    switch (category) {
      case ItemCategories.electronics:
        return Icons.devices_rounded;
      case ItemCategories.walletsIds:
        return Icons.badge_outlined;
      case ItemCategories.booksNotes:
        return Icons.menu_book_rounded;
      case ItemCategories.clothing:
        return Icons.checkroom_rounded;
      case ItemCategories.keys:
        return Icons.vpn_key_rounded;
      default:
        return Icons.inventory_2_outlined;
    }
  }

  Widget _buildImagePreview(bool isDark) {
    return CampusItemImage(
      imageUrl: item.imageUrl,
      fit: BoxFit.cover,
      fallback: _buildFallback(isDark),
    );
  }

  Widget _buildFallback(bool isDark) {
    return Container(
      color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9),
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            _categoryIcon(item.category),
            size: 32,
            color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
          ),
          const SizedBox(height: 4),
          Text(
            item.category,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isUrgent = _isUrgentItem(item);
    final hasImage = item.imageUrl.isNotEmpty;
    final timeAgo = _formatTimeAgo(item.dateLostOrFound);

    // If item is returned, show the Stitch "REUNITED" micro-card styling
    if (item.status == ItemStatus.returned) {
      return InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF0D1526) : const Color(0xFFF0FDF4),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark ? const Color(0xFF1E293B) : const Color(0xFFDCFCE7),
              width: 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.task_alt_rounded,
                  color: Color(0xFF059669),
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        const Text(
                          'REUNITED',
                          style: TextStyle(
                            color: Color(0xFF059669),
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                          ),
                        ),
                        Text(
                          ' • $timeAgo',
                          style: TextStyle(
                            fontSize: 11,
                            color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: isDark ? Colors.white : const Color(0xFF0F172A),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 1),
                    Text(
                      'Returned at ${item.location}',
                      style: TextStyle(
                        fontSize: 11,
                        color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: Color(0xFF059669),
                size: 20,
              ),
            ],
          ),
        ),
      );
    }

    // Standard Campus Meridian Feed Card
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF0D1526) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.04),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top: Thumbnail + Info Summary Row
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 96x96 Image Thumbnail with Badges
                Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _buildImagePreview(isDark),

                      // Urgent Badge
                      if (isUrgent)
                        Positioned(
                          top: 6,
                          left: 6,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFFDC2626),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Text(
                              'URGENT',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        ),

                      // Photo count badge
                      if (hasImage)
                        Positioned(
                          bottom: 4,
                          right: 4,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0F172A).withValues(alpha: 0.75),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.photo_camera, size: 10, color: Colors.white),
                                SizedBox(width: 3),
                                Text(
                                  '1',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),

                // Item Details Column
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Status Pill + Time Ago Row (wraps safely on narrow mobile widths)
                      SizedBox(
                        width: double.infinity,
                        child: Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            _buildStatusPill(isDark),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.schedule_rounded,
                                  size: 12,
                                  color: isDark
                                      ? const Color(0xFF94A3B8)
                                      : const Color(0xFF64748B),
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  timeAgo,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: isDark
                                        ? const Color(0xFF94A3B8)
                                        : const Color(0xFF64748B),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),

                      // Item Title
                      Text(
                        item.title,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.2,
                          color: isDark ? Colors.white : const Color(0xFF0F172A),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),

                      // Campus Location
                      Row(
                        children: [
                          Icon(
                            Icons.domain_rounded,
                            size: 14,
                            color: item.type == ItemType.found
                                ? const Color(0xFF2563EB)
                                : const Color(0xFFDC2626),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              item.location,
                              style: TextStyle(
                                fontSize: 12,
                                color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),

                      // Front Desk Tag or Category
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              item.type == ItemType.found
                                  ? Icons.shield_outlined
                                  : Icons.badge_outlined,
                              size: 11,
                              color: const Color(0xFF2563EB),
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                item.type == ItemType.found
                                    ? 'Front Desk Intake'
                                    : item.category,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569),
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Bottom Action Row matching Stitch prototype (comfortable >= 44dp mobile tap height)
            SizedBox(
              width: double.infinity,
              height: 44,
              child: _buildPrimaryActionButton(isDark),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusPill(bool isDark) {
    Color bg;
    Color fg;
    String label;

    switch (item.status) {
      case ItemStatus.found:
        bg = isDark ? const Color(0xFF13254A) : const Color(0xFFEFF4FF);
        fg = const Color(0xFF2563EB);
        label = 'Found Item';
        break;
      case ItemStatus.lost:
        bg = isDark ? const Color(0xFF3B181E) : const Color(0xFFFEF2F2);
        fg = const Color(0xFFDC2626);
        label = 'Lost by Owner';
        break;
      case ItemStatus.claimed:
        bg = isDark ? const Color(0xFF382A14) : const Color(0xFFFFFBEB);
        fg = const Color(0xFFD97706);
        label = 'Claim Pending';
        break;
      case ItemStatus.returned:
        bg = isDark ? const Color(0xFF112E24) : const Color(0xFFECFDF5);
        fg = const Color(0xFF059669);
        label = 'Reunited';
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: fg,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _buildPrimaryActionButton(bool isDark) {
    if (item.type == ItemType.found && item.status == ItemStatus.found) {
      return ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF2563EB),
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        onPressed: onTap,
        icon: const Icon(Icons.verified_rounded, size: 15),
        label: const Text(
          'Claim Item',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
        ),
      );
    }

    if (item.type == ItemType.lost && item.status == ItemStatus.lost) {
      return ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          backgroundColor: isDark ? const Color(0xFF1E293B) : const Color(0xFFEFF4FF),
          foregroundColor: isDark ? Colors.white : const Color(0xFF0F172A),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        onPressed: onTap,
        icon: Icon(
          Icons.chat_bubble_outline_rounded,
          size: 15,
          color: isDark ? const Color(0xFF38BDF8) : const Color(0xFF2563EB),
        ),
        label: const Text(
          'I Found This',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
        ),
      );
    }

    return ElevatedButton.icon(
      style: ElevatedButton.styleFrom(
        backgroundColor: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
        foregroundColor: isDark ? Colors.white : const Color(0xFF0F172A),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
      onPressed: onTap,
      icon: const Icon(Icons.visibility_outlined, size: 15),
      label: const Text(
        'View Details',
        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
      ),
    );
  }
}
