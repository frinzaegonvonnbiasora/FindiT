import 'package:flutter/material.dart';

/// Navigation State: Holds the active tab index for the bottom NavigationBar and top desktop nav
/// 0: Campus Feed
/// 1: Report Item
/// 2: My Reports
/// 3: Campus Profile
final ValueNotifier<int> selectedPageNotifier = ValueNotifier<int>(0);

/// Theme State: Defaults to true (Dark Navy mode: #060B17 / #0D1526) as requested
final ValueNotifier<bool> isDarkModeNotifier = ValueNotifier<bool>(true);

/// Live Search Query: Tracks instant search filtering across title, description, and campus locations
final ValueNotifier<String> searchQueryNotifier = ValueNotifier<String>('');

/// Item Type Filter: 'all', 'lost', or 'found'
final ValueNotifier<String> selectedTypeFilterNotifier = ValueNotifier<String>('all');

/// Category Filter: 'All', 'Electronics', 'Wallets/IDs', 'Books/Notes', 'Clothing', 'Keys', 'Others'
final ValueNotifier<String> selectedCategoryFilterNotifier = ValueNotifier<String>('All');

/// Building / Campus Recovery Hub Filter: 'All Campus Zones', 'Leisure Coast Resort', 'IsUdD', 'Main Campus', 'Fame Building', 'E Building'
final ValueNotifier<String> selectedBuildingFilterNotifier = ValueNotifier<String>('All Campus Zones');

/// Status Filter: 'all', 'lost', 'found', 'claimed', 'returned'
final ValueNotifier<String> selectedStatusFilterNotifier = ValueNotifier<String>('all');

/// Pre-selected Report Type when navigating from Hero CTA buttons ('lost' or 'found')
final ValueNotifier<String?> preselectedReportTypeNotifier = ValueNotifier<String?>(null);


/// Viewport Preview Mode: When true on Web/Desktop, frames the viewport into a 412px mobile device shell
final ValueNotifier<bool> isMobilePreviewNotifier = ValueNotifier<bool>(false);
