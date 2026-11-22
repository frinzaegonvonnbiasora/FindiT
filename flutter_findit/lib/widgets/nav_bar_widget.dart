import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../data/notifiers.dart';
import '../models/item_model.dart';
import '../services/auth_service.dart';
import '../services/database_service.dart';

/// Campus Meridian Bottom Navigation Bar matching Stitch design
class NavBarWidget extends StatelessWidget {
  const NavBarWidget({super.key});

  String _resolveUserId(BuildContext context) {
    try {
      final auth = Provider.of<AuthService>(context, listen: true);
      return auth.firebaseUser?.uid ?? auth.currentUserProfile?.uid ?? '';
    } catch (_) {
      return '';
    }
  }

  DatabaseService? _maybeDb(BuildContext context) {
    try {
      return Provider.of<DatabaseService>(context, listen: false);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final userUid = _resolveUserId(context);
    final dbService = _maybeDb(context);

    return ValueListenableBuilder<int>(
      valueListenable: selectedPageNotifier,
      builder: (context, selectedIndex, _) {
        return Container(
          decoration: const BoxDecoration(
            color: Color(0xFF0F172A),
            boxShadow: [
              BoxShadow(
                color: Color(0x330F172A),
                blurRadius: 20,
                offset: Offset(0, -4),
              ),
            ],
            border: Border(
              top: BorderSide(
                color: Color(0xFF1E293B),
                width: 0.5,
              ),
            ),
          ),
          child: SafeArea(
            top: false,
            child: SizedBox(
              height: 60,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildNavItem(
                    context: context,
                    icon: Icons.grid_view_rounded,
                    label: 'Feed',
                    isActive: selectedIndex == 0,
                    onTap: () => selectedPageNotifier.value = 0,
                  ),
                  _buildNavItem(
                    context: context,
                    icon: Icons.add_circle_outline_rounded,
                    label: 'Report',
                    isActive: selectedIndex == 1,
                    onTap: () {
                      preselectedReportTypeNotifier.value = null;
                      selectedPageNotifier.value = 1;
                    },
                  ),
                  if (userUid.isNotEmpty && dbService != null)
                    StreamBuilder<List<ItemModel>>(
                      initialData: dbService.getCachedUserReports(userUid),
                      stream: dbService.streamUserReports(userUid),
                      builder: (context, snapshot) {
                        final count = snapshot.data?.length ?? 0;
                        return _buildNavItem(
                          context: context,
                          icon: Icons.inventory_2_outlined,
                          label: 'Activity',
                          isActive: selectedIndex == 2,
                          badge: count > 0 ? '$count' : null,
                          onTap: () => selectedPageNotifier.value = 2,
                        );
                      },
                    )
                  else
                    _buildNavItem(
                      context: context,
                      icon: Icons.inventory_2_outlined,
                      label: 'Activity',
                      isActive: selectedIndex == 2,
                      onTap: () => selectedPageNotifier.value = 2,
                    ),
                  _buildNavItem(
                    context: context,
                    icon: Icons.school_outlined,
                    label: 'Campus',
                    isActive: selectedIndex == 3,
                    onTap: () => selectedPageNotifier.value = 3,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildNavItem({
    required BuildContext context,
    required IconData icon,
    required String label,
    required bool isActive,
    required VoidCallback onTap,
    String? badge,
  }) {
    final color = isActive ? const Color(0xFF38BDF8) : const Color(0xFF94A3B8);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(
                  icon,
                  size: 22,
                  color: color,
                ),
                if (badge != null)
                  Positioned(
                    top: -5,
                    right: -10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4.5,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF38BDF8),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        badge,
                        style: const TextStyle(
                          color: Color(0xFF0F172A),
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                color: color,
                letterSpacing: 0.1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
