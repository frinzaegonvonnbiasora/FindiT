import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/notifiers.dart';
import '../../models/item_model.dart';
import '../../screens/item_detail_screen.dart';
import '../../services/database_service.dart';
import '../../widgets/campus_registry_hero_banner.dart';
import '../../widgets/custom_card_widget.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage>
    with SingleTickerProviderStateMixin {
  final TextEditingController _searchController = TextEditingController();
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _searchController.text = searchQueryNotifier.value;
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  void _navigateToReport(String? type) {
    preselectedReportTypeNotifier.value = type;
    selectedPageNotifier.value = 1;
  }

  void _showHubPickerModal(BuildContext context, bool isDark) {
    showModalBottomSheet(
      context: context,
      backgroundColor: isDark ? const Color(0xFF0D1526) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.location_on,
                        color: Color(0xFF2563EB),
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Select Campus Recovery Hub',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: isDark
                              ? Colors.white
                              : const Color(0xFF0F172A),
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(),
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: CampusLocations.hubs.length,
                    itemBuilder: (context, index) {
                      final hub = CampusLocations.hubs[index];
                      final isSelected =
                          selectedBuildingFilterNotifier.value == hub.name;
                      return ListTile(
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? const Color(0xFF2563EB)
                                      .withValues(alpha: 0.15)
                                : (isDark
                                      ? const Color(0xFF1E293B)
                                      : const Color(0xFFF1F5F9)),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            hub.icon,
                            size: 20,
                            color: isSelected
                                ? const Color(0xFF2563EB)
                                : (isDark
                                      ? const Color(0xFF94A3B8)
                                      : const Color(0xFF64748B)),
                          ),
                        ),
                        title: Text(
                          hub.name,
                          style: TextStyle(
                            fontWeight: isSelected
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: isSelected
                                ? const Color(0xFF2563EB)
                                : (isDark
                                      ? Colors.white
                                      : const Color(0xFF0F172A)),
                          ),
                        ),
                        subtitle: Text(
                          hub.subtitle,
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark
                                ? const Color(0xFF94A3B8)
                                : const Color(0xFF64748B),
                          ),
                        ),
                        trailing: isSelected
                            ? const Icon(
                                Icons.check_circle_rounded,
                                color: Color(0xFF2563EB),
                              )
                            : null,
                        onTap: () {
                          selectedBuildingFilterNotifier.value = hub.name;
                          Navigator.pop(context);
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showFilterModal(BuildContext context, bool isDark) {
    showModalBottomSheet(
      context: context,
      backgroundColor: isDark ? const Color(0xFF0D1526) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Filter Campus Feed',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: isDark ? Colors.white : const Color(0xFF0F172A),
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        selectedTypeFilterNotifier.value = 'all';
                        selectedStatusFilterNotifier.value = 'all';
                        selectedCategoryFilterNotifier.value = 'All';
                        selectedBuildingFilterNotifier.value =
                            CampusLocations.allZones;
                        searchQueryNotifier.value = '';
                        _searchController.clear();
                        Navigator.pop(context);
                      },
                      child: const Text('Reset All'),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  'Item Type',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: isDark
                        ? const Color(0xFF94A3B8)
                        : const Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 8),
                ValueListenableBuilder<String>(
                  valueListenable: selectedTypeFilterNotifier,
                  builder: (context, activeType, _) {
                    return Wrap(
                      spacing: 8,
                      children: [
                        _buildFilterChoiceChip(
                          'all',
                          'All Types',
                          activeType,
                          isDark,
                          (val) {
                            selectedTypeFilterNotifier.value = val;
                          },
                        ),
                        _buildFilterChoiceChip(
                          'lost',
                          'Lost Items',
                          activeType,
                          isDark,
                          (val) {
                            selectedTypeFilterNotifier.value = val;
                          },
                        ),
                        _buildFilterChoiceChip(
                          'found',
                          'Found Items',
                          activeType,
                          isDark,
                          (val) {
                            selectedTypeFilterNotifier.value = val;
                          },
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 16),
                Text(
                  'Custody Status',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: isDark
                        ? const Color(0xFF94A3B8)
                        : const Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 8),
                ValueListenableBuilder<String>(
                  valueListenable: selectedStatusFilterNotifier,
                  builder: (context, activeStatus, _) {
                    return Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _buildFilterChoiceChip(
                          'all',
                          'All Statuses',
                          activeStatus,
                          isDark,
                          (val) {
                            selectedStatusFilterNotifier.value = val;
                          },
                        ),
                        _buildFilterChoiceChip(
                          'lost',
                          'LOST',
                          activeStatus,
                          isDark,
                          (val) {
                            selectedStatusFilterNotifier.value = val;
                          },
                        ),
                        _buildFilterChoiceChip(
                          'found',
                          'FOUND',
                          activeStatus,
                          isDark,
                          (val) {
                            selectedStatusFilterNotifier.value = val;
                          },
                        ),
                        _buildFilterChoiceChip(
                          'claimed',
                          'CLAIMED',
                          activeStatus,
                          isDark,
                          (val) {
                            selectedStatusFilterNotifier.value = val;
                          },
                        ),
                        _buildFilterChoiceChip(
                          'returned',
                          'RETURNED',
                          activeStatus,
                          isDark,
                          (val) {
                            selectedStatusFilterNotifier.value = val;
                          },
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2563EB),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: () => Navigator.pop(context),
                    child: const Text(
                      'Apply Filters',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildFilterChoiceChip(
    String value,
    String label,
    String current,
    bool isDark,
    ValueChanged<String> onSelected,
  ) {
    final isSelected = value == current;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => onSelected(value),
      selectedColor: const Color(0xFF2563EB),
      labelStyle: TextStyle(
        color: isSelected
            ? Colors.white
            : (isDark ? Colors.white : const Color(0xFF0F172A)),
        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
        fontSize: 12,
      ),
      backgroundColor: isDark
          ? const Color(0xFF1E293B)
          : const Color(0xFFF1F5F9),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    );
  }

  void _showVerificationDialog(BuildContext context, bool isDark) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: isDark ? const Color(0xFF0D1526) : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Row(
            children: [
              Icon(
                Icons.verified_user_rounded,
                color: Color(0xFF2563EB),
                size: 24,
              ),
              SizedBox(width: 8),
              Text(
                'Campus Desk Verification',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'To safeguard student property, claims on found items require physical custody verification.',
                style: TextStyle(
                  fontSize: 13,
                  color: isDark
                      ? const Color(0xFFCBD5E1)
                      : const Color(0xFF475569),
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('• ', style: TextStyle(fontWeight: FontWeight.bold)),
                  Expanded(
                    child: Text(
                      'Present your university Student/Faculty ID at the designated desk.',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('• ', style: TextStyle(fontWeight: FontWeight.bold)),
                  Expanded(
                    child: Text(
                      'Provide matching item credentials (e.g. device passcode, serial or unique marks).',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Got it'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final dbService = context.read<DatabaseService>();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth >= 840;

    return Scaffold(
      backgroundColor: isDark
          ? const Color(0xFF060B17)
          : const Color(0xFFF8F9FF),
      floatingActionButton: _buildFloatingReportButton(),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top Context & Search Controls
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1200),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: isDesktop ? 32 : 16,
                    vertical: 16,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Hero Registry Banner with Live Firestore Counters
                      StreamBuilder<List<ItemModel>>(
                        initialData: dbService.currentItemsOrNull,
                        stream: dbService.streamAllItems(),
                        builder: (context, snapshot) {
                          final allItems = snapshot.data ?? [];
                          final lostCount = allItems
                              .where((i) => i.status == ItemStatus.lost)
                              .length;
                          final foundCount = allItems
                              .where((i) => i.status == ItemStatus.found)
                              .length;
                          final returnedCount = allItems
                              .where((i) => i.status == ItemStatus.returned)
                              .length;

                          return CampusRegistryHeroBanner(
                            activeReportsCount: allItems.length,
                            searchingLostCount: lostCount,
                            heldAtDeskCount: foundCount,
                            verifiedReturnedCount: returnedCount,
                            onReportLostTap: () => _navigateToReport('lost'),
                            onFoundSomethingTap: () =>
                                _navigateToReport('found'),
                          );
                        },
                      ),

                      // Active Hub Selector & Real-Time Sync Indicator
                      _buildHubAndLiveRow(context, isDark),
                      const SizedBox(height: 12),

                      // Search Bar with Tune Button
                      _buildSearchBar(context, isDark),
                      const SizedBox(height: 12),

                      // Category Filter Chips
                      _buildCategoryChips(dbService, isDark),
                      const SizedBox(height: 14),

                      // Central Desk Verification Banner
                      _buildDeskVerificationBanner(context, isDark),
                    ],
                  ),
                ),
              ),
            ),

            // Live Campus Feed Cards
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1200),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: isDesktop ? 32 : 16,
                    vertical: 8,
                  ),
                  child: _buildLiveFeedGrid(
                    context,
                    dbService,
                    isDark,
                    screenWidth,
                  ),
                ),
              ),
            ),

            // Optional Desktop Workflow & Footer for wide screens
            if (isDesktop) ...[
              const SizedBox(height: 40),
              _buildWorkflowSection(context, isDark),
              _buildFooter(context, isDark),
            ] else ...[
              const SizedBox(height: 80), // Bottom padding for FAB & nav bar
            ],
          ],
        ),
      ),
    );
  }

  // --- 1. ACTIVE HUB SELECTOR & LIVE PULSE ---
  Widget _buildHubAndLiveRow(BuildContext context, bool isDark) {
    return ValueListenableBuilder<String>(
      valueListenable: selectedBuildingFilterNotifier,
      builder: (context, activeBuilding, _) {
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Active Hub Selector Pill
            InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => _showHubPickerModal(context, isDark),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF1E293B)
                      : const Color(0xFFDCE9FF).withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isDark
                        ? const Color(0xFF334155)
                        : const Color(0xFFBFDBFE),
                    width: 0.8,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.location_on,
                      size: 17,
                      color: Color(0xFF2563EB),
                    ),
                    const SizedBox(width: 6),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 190),
                      child: Text(
                        activeBuilding,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: isDark
                              ? Colors.white
                              : const Color(0xFF0F172A),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.expand_more_rounded,
                      size: 16,
                      color: isDark
                          ? const Color(0xFF94A3B8)
                          : const Color(0xFF64748B),
                    ),
                  ],
                ),
              ),
            ),

            // Live Feed Pulse Indicator
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedBuilder(
                  animation: _pulseController,
                  builder: (context, child) {
                    final scale = 1.0 + (_pulseController.value * 0.4);
                    final opacity = (1.0 - _pulseController.value).clamp(
                      0.0,
                      1.0,
                    );
                    return Stack(
                      alignment: Alignment.center,
                      children: [
                        Transform.scale(
                          scale: scale,
                          child: Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: const Color(0xFF2563EB)
                                  .withValues(alpha: opacity * 0.7),
                            ),
                          ),
                        ),
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: Color(0xFF2563EB),
                          ),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(width: 6),
                Text(
                  'Live Feed',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: isDark
                        ? const Color(0xFF94A3B8)
                        : const Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  // --- 2. SEARCH BAR WITH TUNE TRIGGER ---
  Widget _buildSearchBar(BuildContext context, bool isDark) {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0D1526) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: TextField(
        controller: _searchController,
        onChanged: (val) => searchQueryNotifier.value = val,
        style: TextStyle(
          fontSize: 14,
          color: isDark ? Colors.white : const Color(0xFF0F172A),
        ),
        decoration: InputDecoration(
          hintText: 'Search campus lost & found...',
          hintStyle: TextStyle(
            fontSize: 13,
            color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
          ),
          prefixIcon: Icon(
            Icons.search_rounded,
            size: 20,
            color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
          ),
          suffixIcon: ValueListenableBuilder<String>(
            valueListenable: searchQueryNotifier,
            builder: (context, query, _) {
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (query.isNotEmpty)
                    IconButton(
                      icon: const Icon(Icons.clear_rounded, size: 18),
                      color: isDark
                          ? const Color(0xFF94A3B8)
                          : const Color(0xFF64748B),
                      onPressed: () {
                        _searchController.clear();
                        searchQueryNotifier.value = '';
                      },
                    ),
                  IconButton(
                    icon: const Icon(Icons.tune_rounded, size: 18),
                    color: isDark
                        ? const Color(0xFF94A3B8)
                        : const Color(0xFF64748B),
                    tooltip: 'Filter results',
                    onPressed: () => _showFilterModal(context, isDark),
                  ),
                ],
              );
            },
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 12,
          ),
        ),
      ),
    );
  }

  // --- 3. HORIZONTAL CATEGORY FILTER CHIPS ---
  Widget _buildCategoryChips(DatabaseService dbService, bool isDark) {
    return StreamBuilder<List<ItemModel>>(
      initialData: dbService.currentItemsOrNull,
      stream: dbService.streamAllItems(),
      builder: (context, snapshot) {
        final allItems = snapshot.data ?? [];
        final totalCount = allItems.length;

        final categories = [
          'All Items',
          'Electronics',
          'Keys & IDs',
          'Clothing',
          'Water Bottles',
          'Books/Notes',
          'Others',
        ];

        return ValueListenableBuilder<String>(
          valueListenable: selectedCategoryFilterNotifier,
          builder: (context, activeCat, _) {
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: Row(
                children: categories.map((cat) {
                  final isSelected =
                      activeCat == cat ||
                      (activeCat == 'All' && cat == 'All Items');

                  final label = cat == 'All Items'
                      ? 'All Items ($totalCount)'
                      : cat;

                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () {
                        selectedCategoryFilterNotifier.value =
                            cat == 'All Items' ? 'All' : cat;
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? const Color(0xFF0F172A)
                              : (isDark
                                    ? const Color(0xFF0D1526)
                                    : Colors.white),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isSelected
                                ? const Color(0xFF0F172A)
                                : (isDark
                                      ? const Color(0xFF1E293B)
                                      : const Color(0xFFE2E8F0)),
                            width: 1,
                          ),
                          boxShadow: [
                            if (!isSelected)
                              BoxShadow(
                                color: Colors.black.withValues(
                                  alpha: isDark ? 0.2 : 0.03,
                                ),
                                blurRadius: 4,
                                offset: const Offset(0, 1),
                              ),
                          ],
                        ),
                        child: Text(
                          label,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: isSelected
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: isSelected
                                ? Colors.white
                                : (isDark
                                      ? const Color(0xFFCBD5E1)
                                      : const Color(0xFF475569)),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            );
          },
        );
      },
    );
  }

  // --- 4. CENTRAL DESK VERIFICATION BANNER ---
  Widget _buildDeskVerificationBanner(BuildContext context, bool isDark) {
    return InkWell(
      onTap: () => _showVerificationDialog(context, isDark),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isDark
              ? const Color(0xFF0F1C36)
              : const Color(0xFFDBE1FF).withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isDark
                ? const Color(0xFF1E293B)
                : const Color(0xFFBFDBFE).withValues(alpha: 0.6),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: const Color(0xFF2563EB).withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.verified_user_rounded,
                size: 18,
                color: Color(0xFF2563EB),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Central Desk Verification On',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: isDark ? Colors.white : const Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    'Claims verified via Student ID card',
                    style: TextStyle(
                      fontSize: 11,
                      color: isDark
                          ? const Color(0xFF94A3B8)
                          : const Color(0xFF475569),
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_rounded,
              size: 18,
              color: Color(0xFF2563EB),
            ),
          ],
        ),
      ),
    );
  }

  // --- 5. RESPONSIVE CAMPUS FEED CARD GRID ---
  Widget _buildLiveFeedGrid(
    BuildContext context,
    DatabaseService dbService,
    bool isDark,
    double screenWidth,
  ) {
    return AnimatedBuilder(
      animation: Listenable.merge([
        searchQueryNotifier,
        selectedTypeFilterNotifier,
        selectedCategoryFilterNotifier,
        selectedBuildingFilterNotifier,
        selectedStatusFilterNotifier,
      ]),
      builder: (context, _) {
        return StreamBuilder<List<ItemModel>>(
          initialData: dbService.getCachedFilteredItems(
            typeFilter: selectedTypeFilterNotifier.value,
            categoryFilter: selectedCategoryFilterNotifier.value,
            buildingFilter: selectedBuildingFilterNotifier.value,
            statusFilter: selectedStatusFilterNotifier.value,
            searchQuery: searchQueryNotifier.value,
          ),
          stream: dbService.streamItems(
            typeFilter: selectedTypeFilterNotifier.value,
            categoryFilter: selectedCategoryFilterNotifier.value,
            buildingFilter: selectedBuildingFilterNotifier.value,
            statusFilter: selectedStatusFilterNotifier.value,
            searchQuery: searchQueryNotifier.value,
          ),
          builder: (context, snapshot) {
            if (!snapshot.hasData &&
                snapshot.connectionState == ConnectionState.waiting) {
              return Container(
                padding: const EdgeInsets.symmetric(vertical: 60),
                alignment: Alignment.center,
                child: const Column(
                  children: [
                    CircularProgressIndicator(strokeWidth: 2.5),
                    SizedBox(height: 14),
                    Text('Connecting to campus live directory...'),
                  ],
                ),
              );
            }

            final items = snapshot.data ?? [];
            if (items.isEmpty) {
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 50,
                ),
                alignment: Alignment.center,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.search_off_rounded,
                      size: 56,
                      color: isDark
                          ? const Color(0xFF334155)
                          : const Color(0xFFCBD5E1),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'No matching campus items found',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: isDark ? Colors.white : const Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Try clearing filters, searching a different zone, or publish a new report.',
                      style: TextStyle(
                        color: isDark
                            ? const Color(0xFF94A3B8)
                            : const Color(0xFF64748B),
                        fontSize: 13,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 18),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      alignment: WrapAlignment.center,
                      children: [
                        OutlinedButton(
                          onPressed: () {
                            _searchController.clear();
                            searchQueryNotifier.value = '';
                            selectedTypeFilterNotifier.value = 'all';
                            selectedCategoryFilterNotifier.value = 'All';
                            selectedBuildingFilterNotifier.value =
                                CampusLocations.allZones;
                            selectedStatusFilterNotifier.value = 'all';
                          },
                          child: const Text('Reset All Filters'),
                        ),
                        FilledButton.icon(
                          onPressed: () => _navigateToReport('lost'),
                          icon: const Icon(Icons.add, size: 16),
                          label: const Text('Report Item'),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }

            // Mobile: Vertical List with 12px separation
            if (screenWidth < 720) {
              return ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: items.length,
                separatorBuilder: (context, index) =>
                    const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final item = items[index];
                  return CustomCardWidget(
                    item: item,
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => ItemDetailScreen(item: item),
                        ),
                      );
                    },
                  );
                },
              );
            }

            // Tablet & Desktop: Multi-column responsive layout
            final crossAxisCount = screenWidth >= 1100 ? 3 : 2;

            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: crossAxisCount,
                mainAxisExtent: 196,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
              ),
              itemCount: items.length,
              itemBuilder: (context, index) {
                final item = items[index];
                return CustomCardWidget(
                  item: item,
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ItemDetailScreen(item: item),
                      ),
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }

  // --- 6. FLOATING QUICK REPORT ACTION BUTTON ---
  Widget _buildFloatingReportButton() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(30),
        onTap: () => _navigateToReport(null),
        child: Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          decoration: BoxDecoration(
            color: const Color(0xFF0F172A),
            borderRadius: BorderRadius.circular(30),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.28),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: const BoxDecoration(
                  color: Color(0xFF38BDF8),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.add,
                  size: 16,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'Report Item',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  letterSpacing: 0.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- 7. WORKFLOW SECTION (DESKTOP) ---
  Widget _buildWorkflowSection(BuildContext context, bool isDark) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0D1526) : Colors.white,
        border: Border(
          top: BorderSide(
            color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
          ),
          bottom: BorderSide(
            color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
          ),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 36),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'How Campus Belonging Recovery Works',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: isDark ? Colors.white : const Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'A verified, closed-loop custody protocol designed for university campus security and rapid student reunifications.',
                style: TextStyle(
                  fontSize: 13,
                  color: isDark
                      ? const Color(0xFF94A3B8)
                      : const Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 24),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _buildWorkflowCard(
                      step: '01',
                      title: 'Report & Geotag Building',
                      desc: 'Log lost belongings or drop-offs with photos, category specs, and precise campus building/hall coordinates.',
                      icon: Icons.add_location_alt_rounded,
                      color: const Color(0xFF3B82F6),
                      isDark: isDark,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildWorkflowCard(
                      step: '02',
                      title: 'Verify Ownership',
                      desc: 'Student ID verification and verified email matching protect custody, ensuring items are only claimed by rightful owners.',
                      icon: Icons.verified_user_rounded,
                      color: const Color(0xFF10B981),
                      isDark: isDark,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildWorkflowCard(
                      step: '03',
                      title: 'Transition to Returned',
                      desc: 'Track resolution from initial report through front-desk intake to confirmed student recovery with audit timestamps.',
                      icon: Icons.task_alt_rounded,
                      color: const Color(0xFF8B5CF6),
                      isDark: isDark,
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

  Widget _buildWorkflowCard({
    required String step,
    required String title,
    required String desc,
    required IconData icon,
    required Color color,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF060B17) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              Text(
                step,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: color.withValues(alpha: 0.6),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: isDark ? Colors.white : const Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            desc,
            style: TextStyle(
              fontSize: 12,
              color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  // --- 8. FOOTER (DESKTOP) ---
  Widget _buildFooter(BuildContext context, bool isDark) {
    return Container(
      color: isDark ? const Color(0xFF060B17) : const Color(0xFFF1F5F9),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: const Color(0xFF2563EB),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Icon(
                      Icons.travel_explore_rounded,
                      color: Colors.white,
                      size: 16,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'FindIt',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: isDark ? Colors.white : const Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF2563EB).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Text(
                      'CAMPUS NETWORK',
                      style: TextStyle(
                        color: Color(0xFF3B82F6),
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                '© 2026 FindIt Campus Network · All rights reserved.',
                style: TextStyle(
                  fontSize: 11,
                  color: isDark
                      ? const Color(0xFF94A3B8)
                      : const Color(0xFF64748B),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
