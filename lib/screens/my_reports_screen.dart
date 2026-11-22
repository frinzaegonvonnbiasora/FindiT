import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../data/notifiers.dart';
import '../models/item_model.dart';
import '../services/auth_service.dart';
import '../services/database_service.dart';
import '../widgets/campus_item_image.dart';
import 'item_detail_screen.dart';
import 'report_item_screen.dart';

class MyReportsScreen extends StatefulWidget {
  const MyReportsScreen({super.key});

  @override
  State<MyReportsScreen> createState() => _MyReportsScreenState();
}

class _MyReportsScreenState extends State<MyReportsScreen> {
  String _selectedStatusFilter = 'all'; // 'all', 'lost', 'found', 'claimed', 'returned'
  final Set<String> _transitioningIds = <String>{};
  String? _cachedUserId;
  Stream<List<ItemModel>>? _reportsStream;

  Color _statusColor(ItemStatus status) {
    switch (status) {
      case ItemStatus.lost:
        return const Color(0xFFEF4444); // Red
      case ItemStatus.found:
        return const Color(0xFF10B981); // Emerald Green
      case ItemStatus.claimed:
        return const Color(0xFFF59E0B); // Amber
      case ItemStatus.returned:
        return const Color(0xFF3B82F6); // Blue
    }
  }

  IconData _statusIcon(ItemStatus status) {
    switch (status) {
      case ItemStatus.lost:
        return Icons.search_rounded;
      case ItemStatus.found:
        return Icons.inventory_2_outlined;
      case ItemStatus.claimed:
        return Icons.verified_user_outlined;
      case ItemStatus.returned:
        return Icons.task_alt_rounded;
    }
  }

  String _statusSubtitle(ItemStatus status) {
    switch (status) {
      case ItemStatus.lost:
        return 'Searching campus';
      case ItemStatus.found:
        return 'Held at desk';
      case ItemStatus.claimed:
        return 'Verification pending';
      case ItemStatus.returned:
        return 'Reunited with owner';
    }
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

  void _navigateToCreateReport() {
    if (ModalRoute.of(context)?.canPop == true) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => const ReportItemScreen(),
        ),
      );
    } else {
      selectedPageNotifier.value = 1;
    }
  }

  Future<bool> _confirmProtectedTransition(
    ItemModel item,
    ItemStatus targetStatus,
    StatusTransitionDecision decision,
  ) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isReopeningReturned = item.status.isFinalized;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF0D1526) : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
          ),
        ),
        title: Row(
          children: [
            Icon(
              isReopeningReturned
                  ? Icons.lock_open_rounded
                  : Icons.warning_amber_rounded,
              color: const Color(0xFFF59E0B),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                isReopeningReturned
                    ? 'Reopen Completed Report?'
                    : 'Revert Report to ${targetStatus.displayLabel}?',
                style: TextStyle(
                  color: isDark ? Colors.white : const Color(0xFF0F172A),
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          isReopeningReturned
              ? '${decision.message}\n\n"${item.title}" is currently archived as RETURNED. Reopening unlocks status updates and updates active filter counts.'
              : '${decision.message}\n\nConfirm resetting "${item.title}" back to ${targetStatus.displayLabel}.',
          style: TextStyle(
            color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569),
            fontSize: 13.5,
            height: 1.45,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(
              'Cancel',
              style: TextStyle(
                color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
              ),
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF2563EB),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(
              isReopeningReturned
                  ? 'Reopen as ${targetStatus.displayLabel}'
                  : 'Confirm Move',
            ),
          ),
        ],
      ),
    );
    return confirmed == true;
  }

  Future<void> _handleStatusTransition(ItemModel item, ItemStatus targetStatus) async {
    if (item.status == targetStatus) return;
    if (_transitioningIds.contains(item.id)) return;

    final decision = item.status.evaluateTransitionTo(
      targetStatus,
      reportType: item.type,
    );

    if (decision.isBlocked) {
      return;
    }

    if (decision.isRequiresConfirmation) {
      final confirmed = await _confirmProtectedTransition(item, targetStatus, decision);
      if (!confirmed || !mounted) return;
    }

    final wasReturned = item.status.isFinalized;
    setState(() {
      _transitioningIds.add(item.id);
    });

    try {
      final dbService = context.read<DatabaseService>();
      await dbService.updateItemStatus(
        itemId: item.id,
        newStatus: targetStatus,
        forceReopen: decision.isRequiresConfirmation,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: const Color(0xFF1E293B),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            content: Row(
              children: [
                Icon(_statusIcon(targetStatus), color: _statusColor(targetStatus), size: 18),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    wasReturned
                        ? 'Reopened "${item.title}" as ${targetStatus.displayLabel}'
                        : 'Updated "${item.title}" to ${targetStatus.displayLabel}',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: const Color(0xFF7F1D1D),
            behavior: SnackBarBehavior.floating,
            content: Text('Failed to update status: $e'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _transitioningIds.remove(item.id);
        });
      }
    }
  }

  Future<void> _confirmDelete(BuildContext context, ItemModel item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF0D1526),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFF1E293B)),
        ),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Color(0xFFEF4444)),
            SizedBox(width: 10),
            Text('Delete Campus Report?', style: TextStyle(color: Colors.white, fontSize: 18)),
          ],
        ),
        content: Text(
          'Are you sure you want to permanently remove "${item.title}"? This cannot be undone.',
          style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel', style: TextStyle(color: Color(0xFF94A3B8))),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete Report'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      try {
        await context.read<DatabaseService>().deleteItemReport(item.id);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              behavior: SnackBarBehavior.floating,
              backgroundColor: Color(0xFF1E293B),
              content: Text('Report deleted successfully.'),
            ),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error deleting report: $e')),
          );
        }
      }
    }
  }

  Widget _buildThumbnail(ItemModel item, bool isDark, double size) {
    final content = CampusItemImage(
      imageUrl: item.imageUrl,
      width: size,
      height: size,
      fit: BoxFit.cover,
      fallback: _buildThumbnailFallback(item, isDark),
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF0B1120) : const Color(0xFFF8FAFC),
          border: Border.all(
            color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: content,
      ),
    );
  }

  Widget _buildThumbnailFallback(ItemModel item, bool isDark) {
    return Container(
      color: isDark ? const Color(0xFF0B1324) : const Color(0xFFF1F5F9),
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
            textAlign: TextAlign.center,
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

  Widget _buildStatusBadge(ItemStatus status) {
    final color = _statusColor(status);
    final label = '${status.displayLabel} · ${_statusSubtitle(status)}';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterPills(List<ItemModel> allReports, bool isDark) {
    final total = allReports.length;
    final lostCount = allReports.where((r) => r.status == ItemStatus.lost).length;
    final foundCount = allReports.where((r) => r.status == ItemStatus.found).length;
    final claimedCount = allReports.where((r) => r.status == ItemStatus.claimed).length;
    final returnedCount = allReports.where((r) => r.status == ItemStatus.returned).length;

    final filters = [
      {'key': 'all', 'label': 'All Reports', 'count': total},
      {'key': 'lost', 'label': 'LOST', 'count': lostCount},
      {'key': 'found', 'label': 'FOUND', 'count': foundCount},
      {'key': 'claimed', 'label': 'CLAIMED', 'count': claimedCount},
      {'key': 'returned', 'label': 'RETURNED', 'count': returnedCount},
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: filters.map((f) {
          final key = f['key'] as String;
          final label = f['label'] as String;
          final count = f['count'] as int;
          final isSelected = _selectedStatusFilter == key;

          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: InkWell(
              borderRadius: BorderRadius.circular(24),
              onTap: () {
                setState(() {
                  _selectedStatusFilter = key;
                });
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected
                      ? const Color(0xFF2563EB)
                      : (isDark ? const Color(0xFF0D1526) : const Color(0xFFF1F5F9)),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: isSelected
                        ? const Color(0xFF3B82F6)
                        : (isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0)),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                        color: isSelected
                            ? Colors.white
                            : (isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569)),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? Colors.white.withValues(alpha: 0.22)
                            : (isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0)),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '$count',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: isSelected
                              ? Colors.white
                              : (isDark ? const Color(0xFFCBD5E1) : const Color(0xFF1E293B)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildLifecyclePipeline(ItemModel item, bool isDark) {
    final stages = [
      ItemStatus.lost,
      ItemStatus.found,
      ItemStatus.claimed,
      ItemStatus.returned,
    ];

    final isBusy = _transitioningIds.contains(item.id);
    final isFinalized = item.status.isFinalized;

    final auditParts = <String>[
      if (item.foundAt != null)
        'Found ${DateFormat.MMMd().format(item.foundAt!)}',
      if (item.claimedAt != null)
        'Claimed ${DateFormat.MMMd().format(item.claimedAt!)}',
      if (item.returnedAt != null)
        'Returned ${DateFormat.MMMd().format(item.returnedAt!)}',
    ];

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF080D1A) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isFinalized
              ? const Color(0xFF3B82F6).withValues(alpha: 0.35)
              : (isDark ? const Color(0xFF1A263D) : const Color(0xFFE2E8F0)),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isFinalized ? Icons.task_alt_rounded : Icons.timeline_rounded,
                size: 14,
                color: isFinalized
                    ? const Color(0xFF10B981)
                    : (isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B)),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  isFinalized
                      ? 'Recovery Complete · Archived'
                      : 'Recovery Progress · Auto-tracked from actions',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.2,
                    color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                  ),
                ),
              ),
              if (isBusy) ...[
                const SizedBox(width: 8),
                const SizedBox(
                  width: 12,
                  height: 12,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 4,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (int i = 0; i < stages.length; i++) ...[
                _buildPipelineNode(item, stages[i], isDark),
                if (i < stages.length - 1)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Icon(
                      Icons.arrow_forward_rounded,
                      size: 13,
                      color: stages[i].isCompletedBefore(item.status)
                          ? const Color(0xFF10B981).withValues(alpha: 0.7)
                          : (isDark
                              ? const Color(0xFF334155)
                              : const Color(0xFFCBD5E1)),
                    ),
                  ),
              ],
            ],
          ),
          if (auditParts.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Stage History: ${auditParts.join('  ·  ')}',
              style: TextStyle(
                fontSize: 10.5,
                color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
              ),
            ),
          ],
          const SizedBox(height: 10),
          _buildContextualLifecycleAction(item, isDark, isBusy),
        ],
      ),
    );
  }

  Widget _buildContextualLifecycleAction(
    ItemModel item,
    bool isDark,
    bool isBusy,
  ) {
    final reopenTarget =
        item.claimedAt != null ? ItemStatus.claimed : ItemStatus.found;

    switch (item.status) {
      case ItemStatus.lost:
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF10B981),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                minimumSize: const Size(0, 42),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: isBusy
                  ? null
                  : () => _handleStatusTransition(item, ItemStatus.found),
              icon: const Icon(Icons.inventory_2_outlined, size: 16),
              label: const Text(
                'Mark as Found',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        );

      case ItemStatus.found:
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF2563EB),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                minimumSize: const Size(0, 42),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: isBusy
                  ? null
                  : () => _handleStatusTransition(item, ItemStatus.returned),
              icon: const Icon(Icons.task_alt_rounded, size: 16),
              label: const Text(
                'Confirm Returned',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        );

      case ItemStatus.claimed:
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF2563EB),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                minimumSize: const Size(0, 42),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: isBusy
                  ? null
                  : () => _handleStatusTransition(item, ItemStatus.returned),
              icon: const Icon(Icons.task_alt_rounded, size: 16),
              label: const Text(
                'Confirm Returned',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
              ),
            ),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                minimumSize: const Size(0, 42),
                foregroundColor:
                    isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569),
                side: BorderSide(
                  color:
                      isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: isBusy
                  ? null
                  : () => _handleStatusTransition(item, ItemStatus.found),
              icon: const Icon(Icons.undo_rounded, size: 15),
              label: const Text(
                'Release Claim',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        );

      case ItemStatus.returned:
        return SizedBox(
          width: double.infinity,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            runSpacing: 8,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.lock_outline_rounded,
                    size: 14,
                    color: isDark
                        ? const Color(0xFF94A3B8)
                        : const Color(0xFF64748B),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Handover confirmed & archived',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      color: isDark
                          ? const Color(0xFF94A3B8)
                          : const Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  minimumSize: const Size(0, 38),
                  foregroundColor: const Color(0xFF3B82F6),
                  side: BorderSide(
                    color: const Color(0xFF3B82F6).withValues(alpha: 0.45),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                onPressed: isBusy
                    ? null
                    : () => _handleStatusTransition(item, reopenTarget),
                icon: const Icon(Icons.lock_open_rounded, size: 14),
                label: const Text(
                  'Reopen',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        );
    }
  }

  Widget _buildPipelineNode(
    ItemModel item,
    ItemStatus stage,
    bool isDark,
  ) {
    final isCurrent = item.status == stage;
    final isSkippedInitial =
        stage == ItemStatus.lost && item.type == ItemType.found;
    final isCompleted =
        !isSkippedInitial && stage.isCompletedBefore(item.status);
    final color = _statusColor(stage);

    Color backgroundColor;
    Color borderColor;
    Color foregroundColor;

    if (isCurrent) {
      backgroundColor = color.withValues(alpha: 0.18);
      borderColor = color;
      foregroundColor = isDark ? Colors.white : color;
    } else if (isSkippedInitial) {
      backgroundColor =
          isDark ? const Color(0xFF0B1120) : const Color(0xFFF1F5F9);
      borderColor =
          isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0);
      foregroundColor =
          isDark ? const Color(0xFF475569) : const Color(0xFF94A3B8);
    } else if (isCompleted) {
      backgroundColor =
          const Color(0xFF10B981).withValues(alpha: isDark ? 0.1 : 0.08);
      borderColor = const Color(0xFF10B981).withValues(alpha: 0.35);
      foregroundColor =
          isDark ? const Color(0xFFCBD5E1) : const Color(0xFF334155);
    } else {
      backgroundColor = isDark ? const Color(0xFF0F172A) : Colors.white;
      borderColor =
          isDark ? const Color(0xFF1E293B) : const Color(0xFFCBD5E1);
      foregroundColor =
          isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: borderColor,
          width: isCurrent ? 1.5 : 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isSkippedInitial
                ? Icons.remove_rounded
                : (isCompleted
                    ? Icons.check_circle_outline_rounded
                    : _statusIcon(stage)),
            size: 13,
            color: isCurrent
                ? color
                : (isCompleted ? const Color(0xFF10B981) : foregroundColor),
          ),
          const SizedBox(width: 6),
          Text(
            stage.displayLabel,
            style: TextStyle(
              fontSize: 11,
              fontWeight: isCurrent ? FontWeight.w800 : FontWeight.w600,
              decoration: isSkippedInitial ? TextDecoration.lineThrough : null,
              color: foregroundColor,
            ),
          ),
          if (isCurrent) ...[
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check, size: 8, color: Colors.white),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildReportCard(
    BuildContext context,
    ItemModel item,
    bool isDark,
    bool isDesktop,
  ) {
    final thumbnailSize = isDesktop ? 120.0 : 96.0;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0D1526) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: EdgeInsets.all(isDesktop ? 20 : 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top row: Main content + Top-Right action buttons
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Thumbnail
              _buildThumbnail(item, isDark, thumbnailSize),
              const SizedBox(width: 16),

              // Info & Metadata
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Badge & Category & Date Row
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _buildStatusBadge(item.status),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF131D33) : const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                _categoryIcon(item.category),
                                size: 12,
                                color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                item.category,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          '·  ${DateFormat.yMMMd().format(item.dateLostOrFound)}',
                          style: TextStyle(
                            fontSize: 11,
                            color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // Title
                    Text(
                      item.title,
                      style: TextStyle(
                        fontSize: isDesktop ? 17 : 15,
                        fontWeight: FontWeight.w700,
                        color: isDark ? Colors.white : const Color(0xFF0F172A),
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),

                    // Description
                    if (item.description.isNotEmpty)
                      Text(
                        item.description,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.4,
                          color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569),
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    const SizedBox(height: 10),

                    // Location & Contact Chips
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF080D1A) : const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.place_outlined,
                                size: 12,
                                color: Color(0xFF38BDF8),
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  item.location,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF334155),
                                    fontWeight: FontWeight.w500,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (item.contactInfo.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: isDark ? const Color(0xFF080D1A) : const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.mail_outline_rounded,
                                  size: 12,
                                  color: Color(0xFF818CF8),
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    item.contactInfo,
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF334155),
                                      fontWeight: FontWeight.w500,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),

              // Top-Right Action Buttons
              if (isDesktop) ...[
                const SizedBox(width: 16),
                _buildActionButtons(context, item, isDark),
              ],
            ],
          ),

          // If not desktop, show actions right under metadata
          if (!isDesktop) ...[
            const SizedBox(height: 12),
            _buildActionButtons(context, item, isDark),
          ],

          const SizedBox(height: 14),

          // Lifecycle Stage Pipeline
          _buildLifecyclePipeline(item, isDark),
        ],
      ),
    );
  }

  Future<void> _handleEditReport(BuildContext context, ItemModel item) async {
    if (item.status.isFinalized) {
      final isDark = Theme.of(context).brightness == Brightness.dark;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: isDark ? const Color(0xFF0D1526) : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
            ),
          ),
          title: Row(
            children: [
              const Icon(Icons.lock_outline_rounded, color: Color(0xFF3B82F6)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Edit Archived Report?',
                  style: TextStyle(
                    color: isDark ? Colors.white : const Color(0xFF0F172A),
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          content: Text(
            '"${item.title}" is marked RETURNED. Confirm if you want to edit its archived details, or reopen it in the Lifecycle Pipeline first.',
            style: TextStyle(
              color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569),
              fontSize: 13.5,
              height: 1.45,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(
                'Cancel',
                style: TextStyle(
                  color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                ),
              ),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF2563EB),
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Proceed to Edit'),
            ),
          ],
        ),
      );
      if (confirmed != true || !context.mounted) return;
    }

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ReportItemScreen(existingItem: item),
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context, ItemModel item, bool isDark) {
    final isFinalized = item.status.isFinalized;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: WrapAlignment.end,
      children: [
        // Details Button
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            minimumSize: const Size(0, 38),
            foregroundColor: isDark ? const Color(0xFFE2E8F0) : const Color(0xFF1E293B),
            side: BorderSide(
              color: isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1),
            ),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => ItemDetailScreen(item: item),
              ),
            );
          },
          icon: const Icon(Icons.visibility_outlined, size: 15),
          label: const Text('Details', style: TextStyle(fontSize: 12.5)),
        ),

        // Edit Button (guarded when archived as RETURNED)
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            minimumSize: const Size(0, 38),
            foregroundColor: isFinalized
                ? (isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B))
                : (isDark ? const Color(0xFF60A5FA) : const Color(0xFF2563EB)),
            side: BorderSide(
              color: isFinalized
                  ? (isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1))
                  : (isDark
                      ? const Color(0xFF1D4ED8).withValues(alpha: 0.5)
                      : const Color(0xFF93C5FD)),
            ),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
          onPressed: () => _handleEditReport(context, item),
          icon: Icon(
            isFinalized ? Icons.lock_outline_rounded : Icons.edit_outlined,
            size: 15,
          ),
          label: const Text('Edit', style: TextStyle(fontSize: 12.5)),
        ),

        // Delete Button
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            minimumSize: const Size(0, 38),
            foregroundColor: const Color(0xFFEF4444),
            side: BorderSide(
              color: const Color(0xFFEF4444).withValues(alpha: 0.4),
            ),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
          onPressed: () => _confirmDelete(context, item),
          icon: const Icon(Icons.delete_outline_rounded, size: 15),
          label: const Text('Delete', style: TextStyle(fontSize: 12.5)),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final authService = context.watch<AuthService>();
    final dbService = context.read<DatabaseService>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth >= 900;

    final currentUser = authService.currentUserProfile;
    final authUser = authService.firebaseUser;
    final userUid = authUser?.uid ?? currentUser?.uid ?? '';
    final userEmail = authUser?.email ?? currentUser?.email ?? 'Signed-in campus account';

    if (userUid.isEmpty) {
      return Scaffold(
        backgroundColor: isDark ? const Color(0xFF060B17) : const Color(0xFFF8FAFC),
        body: Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 420),
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF0D1526) : Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.lock_person_outlined, size: 54, color: Color(0xFF38BDF8)),
                const SizedBox(height: 16),
                const Text(
                  'Campus Reporter Sign-In Required',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Please sign in with your campus Google or verified email account to view and manage your posted items.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: () => selectedPageNotifier.value = 3,
                  icon: const Icon(Icons.login_rounded, size: 16),
                  label: const Text('Go to Sign-In'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final canPop = ModalRoute.of(context)?.canPop ?? false;
    if (_cachedUserId != userUid || _reportsStream == null) {
      _cachedUserId = userUid;
      _reportsStream = dbService.streamUserReports(userUid);
    }

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF060B17) : const Color(0xFFF8FAFC),
      appBar: canPop
          ? AppBar(
              title: const Text('Reporter Lifecycle Console'),
              backgroundColor: isDark ? const Color(0xFF060B17) : Colors.white,
              elevation: 0,
            )
          : null,
      body: StreamBuilder<List<ItemModel>>(
        initialData: dbService.getCachedUserReports(userUid),
        stream: _reportsStream,
        builder: (context, snapshot) {
          if (!snapshot.hasData &&
              snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 14),
                  Text('Retrieving your campus reports...'),
                ],
              ),
            );
          }

          final allReports = snapshot.data ?? [];

          // Client-side filter according to selected pill
          final filteredReports = _selectedStatusFilter == 'all'
              ? allReports
              : allReports
                  .where((r) => r.status.value.toLowerCase() == _selectedStatusFilter)
                  .toList();

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1100),
              child: CustomScrollView(
                slivers: [
                  // 1. HEADER & ACCOUNT CONTEXT SECTION
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        isDesktop ? 32 : 16,
                        isDesktop ? 32 : 20,
                        isDesktop ? 32 : 16,
                        16,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Capsule Badge
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0F172A),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: const Color(0xFF38BDF8).withValues(alpha: 0.4),
                              ),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.track_changes_rounded, size: 12, color: Color(0xFF38BDF8)),
                                SizedBox(width: 6),
                                Text(
                                  'REPORTER LIFECYCLE CONSOLE',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.8,
                                    color: Color(0xFF38BDF8),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),

                          // Heading & CTA Row (stacks cleanly on narrow mobile viewports)
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final stackHeader = constraints.maxWidth < 560;
                              final titleBlock = Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'My Campus Reports',
                                    style: TextStyle(
                                      fontSize: isDesktop ? 28 : 22,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.5,
                                      color: isDark
                                          ? Colors.white
                                          : const Color(0xFF0F172A),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Active campus account: $userEmail · Manage status handoffs, report edits, and recovery verifications.',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: isDark
                                          ? const Color(0xFF94A3B8)
                                          : const Color(0xFF64748B),
                                    ),
                                  ),
                                ],
                              );
                              final newReportCta = FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: const Color(0xFF2563EB),
                                  foregroundColor: Colors.white,
                                  minimumSize: const Size(0, 44),
                                  padding: EdgeInsets.symmetric(
                                    horizontal: isDesktop ? 18 : 14,
                                    vertical: isDesktop ? 14 : 10,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                onPressed: _navigateToCreateReport,
                                icon: const Icon(Icons.add_rounded, size: 18),
                                label: Text(
                                  'New Item Report',
                                  style: TextStyle(
                                    fontSize: isDesktop ? 13 : 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              );

                              if (stackHeader) {
                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    titleBlock,
                                    const SizedBox(height: 12),
                                    newReportCta,
                                  ],
                                );
                              }

                              return Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(child: titleBlock),
                                  const SizedBox(width: 16),
                                  newReportCta,
                                ],
                              );
                            },
                          ),
                          const SizedBox(height: 20),

                          // Status Filter Pills with live counts
                          _buildFilterPills(allReports, isDark),
                        ],
                      ),
                    ),
                  ),

                  // 2. REPORT CARDS LIST OR EMPTY STATE
                  if (filteredReports.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.folder_open_rounded,
                                size: 56,
                                color: isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1),
                              ),
                              const SizedBox(height: 14),
                              Text(
                                _selectedStatusFilter == 'all'
                                    ? 'No campus reports created yet.'
                                    : 'No ${_selectedStatusFilter.toUpperCase()} reports found.',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: isDark ? Colors.white : const Color(0xFF0F172A),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                _selectedStatusFilter == 'all'
                                    ? 'When you submit lost or found belongings, they will appear here.'
                                    : 'Try selecting "All Reports" to view your full submission history.',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                                ),
                              ),
                              const SizedBox(height: 18),
                              OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                onPressed: _navigateToCreateReport,
                                icon: const Icon(Icons.add_circle_outline_rounded, size: 16),
                                label: const Text('Post a Campus Report'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        isDesktop ? 32 : 16,
                        0,
                        isDesktop ? 32 : 16,
                        40,
                      ),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            final item = filteredReports[index];
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 16),
                              child: _buildReportCard(
                                context,
                                item,
                                isDark,
                                isDesktop,
                              ),
                            );
                          },
                          childCount: filteredReports.length,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
