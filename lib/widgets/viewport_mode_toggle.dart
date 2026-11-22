import 'package:flutter/material.dart';

class ViewportModeToggle extends StatelessWidget {
  final bool isMobileMode;
  final ValueChanged<bool> onChanged;

  const ViewportModeToggle({
    super.key,
    required this.isMobileMode,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 32,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ModeChip(
            icon: Icons.desktop_windows_rounded,
            label: 'Web',
            active: !isMobileMode,
            onTap: () => onChanged(false),
          ),
          _ModeChip(
            icon: Icons.smartphone_rounded,
            label: 'Mobile',
            active: isMobileMode,
            onTap: () => onChanged(true),
          ),
        ],
      ),
    );
  }
}

class _ModeChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _ModeChip({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: active ? const Color(0xFF0051D5) : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 13,
              color: active ? Colors.white : const Color(0xFF94A3B8),
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                color: active ? Colors.white : const Color(0xFF94A3B8),
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ResponsiveViewportWrapper extends StatelessWidget {
  final bool isMobileMode;
  final Widget child;

  const ResponsiveViewportWrapper({
    super.key,
    required this.isMobileMode,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    // Only frame into a mobile shell when viewing on a wider screen (Web/Desktop)
    if (!isMobileMode || screenWidth <= 500) {
      return child;
    }

    return Container(
      color: const Color(0xFF0B1120),
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Container(
        width: 412,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: const Color(0xFFF8F9FF),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: const Color(0xFF334155), width: 3),
          boxShadow: const [
            BoxShadow(
              color: Color(0x55000000),
              blurRadius: 30,
              offset: Offset(0, 12),
            ),
          ],
        ),
        child: MediaQuery(
          data: MediaQuery.of(context).copyWith(size: const Size(412, 860)),
          child: child,
        ),
      ),
    );
  }
}
