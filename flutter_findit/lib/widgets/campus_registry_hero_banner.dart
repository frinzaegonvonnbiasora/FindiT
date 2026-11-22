import 'package:flutter/material.dart';

class CampusRegistryHeroBanner extends StatelessWidget {
  final int activeReportsCount;
  final int searchingLostCount;
  final int heldAtDeskCount;
  final int verifiedReturnedCount;
  final VoidCallback onReportLostTap;
  final VoidCallback onFoundSomethingTap;

  const CampusRegistryHeroBanner({
    super.key,
    required this.activeReportsCount,
    required this.searchingLostCount,
    required this.heldAtDeskCount,
    required this.verifiedReturnedCount,
    required this.onReportLostTap,
    required this.onFoundSomethingTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final cardBg = isDark ? const Color(0xFF0B1324) : Colors.white;
    final cardBorder =
        isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0);
    final eyebrowColor =
        isDark ? const Color(0xFF60A5FA) : const Color(0xFF0057FF);
    final headlineColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final subcopyColor =
        isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569);
    final statLabelColor =
        isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final dividerColor =
        isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0);

    final foundBg = isDark
        ? const Color(0xFF1E293B).withValues(alpha: 0.90)
        : const Color(0xFFF8FAFC);
    final foundBorder =
        isDark ? const Color(0xFF475569) : const Color(0xFFCBD5E1);
    final foundText = isDark ? Colors.white : const Color(0xFF0F172A);
    final foundIcon =
        isDark ? const Color(0xFF34D399) : const Color(0xFF059669);

    final lostStatColor =
        isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626);
    final foundStatColor =
        isDark ? const Color(0xFF34D399) : const Color(0xFF059669);
    final returnedStatColor =
        isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: cardBorder,
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.14 : 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'University Student & Faculty Belongings Registry',
              style: TextStyle(
                color: eyebrowColor,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 10),
            LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 700;
                final isCompactMobile = constraints.maxWidth < 460;

                final headline = Text(
                  'Every misplaced belonging on campus,\ntracked from report to recovery.',
                  style: TextStyle(
                    color: headlineColor,
                    fontSize: isWide ? 30 : 22,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                  ),
                );

                final subcopy = Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(
                    'Replace scattered group chats and bulletin boards with one verified campus '
                    'directory across libraries, laboratories, dining commons, and recreation centers.',
                    style: TextStyle(
                      color: subcopyColor,
                      fontSize: 13.5,
                      height: 1.45,
                    ),
                  ),
                );

                final lostButton = ElevatedButton.icon(
                  onPressed: onReportLostTap,
                  icon: Icon(Icons.add, size: isCompactMobile ? 15 : 18),
                  label: Text(
                    'Report Lost Item',
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: isCompactMobile ? 11.5 : 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0057FF),
                    foregroundColor: Colors.white,
                    iconColor: Colors.white,
                    elevation: 0,
                    minimumSize: Size(0, isCompactMobile ? 40 : 46),
                    padding: EdgeInsets.symmetric(
                      horizontal: isCompactMobile ? 8 : 16,
                      vertical: isCompactMobile ? 9 : 13,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                );

                final foundButton = OutlinedButton.icon(
                  onPressed: onFoundSomethingTap,
                  icon: Icon(
                    Icons.add,
                    size: isCompactMobile ? 15 : 18,
                    color: foundIcon,
                  ),
                  label: Text(
                    'I Found Something',
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: foundText,
                      fontSize: isCompactMobile ? 11.5 : 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: foundText,
                    backgroundColor: foundBg,
                    side: BorderSide(
                      color: foundBorder,
                      width: 1.2,
                    ),
                    minimumSize: Size(0, isCompactMobile ? 40 : 46),
                    padding: EdgeInsets.symmetric(
                      horizontal: isCompactMobile ? 8 : 16,
                      vertical: isCompactMobile ? 9 : 13,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                );

                if (!isWide) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      headline,
                      subcopy,
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(flex: 10, child: lostButton),
                          const SizedBox(width: 8),
                          Expanded(flex: 11, child: foundButton),
                        ],
                      ),
                    ],
                  );
                }

                return Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      flex: 7,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [headline, subcopy],
                      ),
                    ),
                    const SizedBox(width: 20),
                    Flexible(
                      flex: 4,
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: Wrap(
                          spacing: 12,
                          runSpacing: 10,
                          children: [lostButton, foundButton],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 22),
            Divider(color: dividerColor, height: 1),
            const SizedBox(height: 16),
            Wrap(
              spacing: 28,
              runSpacing: 14,
              children: [
                _HeroStat(
                  label: 'Active Campus Reports',
                  value: '$activeReportsCount',
                  labelColor: statLabelColor,
                  valueColor: headlineColor,
                ),
                _HeroStat(
                  label: 'Searching Campus (Lost)',
                  value: '$searchingLostCount',
                  labelColor: statLabelColor,
                  valueColor: lostStatColor,
                ),
                _HeroStat(
                  label: 'Held at Desk (Found)',
                  value: '$heldAtDeskCount',
                  labelColor: statLabelColor,
                  valueColor: foundStatColor,
                ),
                _HeroStat(
                  label: 'Verified & Returned',
                  value: '$verifiedReturnedCount',
                  labelColor: statLabelColor,
                  valueColor: returnedStatColor,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  final String label;
  final String value;
  final Color labelColor;
  final Color valueColor;

  const _HeroStat({
    required this.label,
    required this.value,
    required this.labelColor,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: labelColor,
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            color: valueColor,
            fontSize: 22,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
