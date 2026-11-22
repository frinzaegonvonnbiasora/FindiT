import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart' show User;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'data/notifiers.dart';
import 'firebase_options.dart';
import 'models/item_model.dart';
import 'screens/item_detail_screen.dart';
import 'screens/login_screen.dart';
import 'screens/my_reports_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/verify_email_screen.dart';
import 'services/auth_service.dart';
import 'services/database_service.dart';
import 'services/storage_service.dart';
import 'views/pages/home_page.dart';
import 'views/pages/profile_page.dart';
import 'views/pages/report_item_screen.dart';
import 'widgets/nav_bar_widget.dart';
import 'widgets/viewport_mode_toggle.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const FindItApp());
}

class FindItApp extends StatelessWidget {
  const FindItApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthService>(create: (_) => AuthService()),
        Provider<DatabaseService>(create: (_) => DatabaseService()),
        Provider<StorageService>(create: (_) => StorageService()),
      ],
      child: ValueListenableBuilder<bool>(
        valueListenable: isDarkModeNotifier,
        builder: (context, isDarkMode, _) {
          return MaterialApp(
            title: 'FindIt - Campus Lost & Found',
            debugShowCheckedModeBanner: false,
            themeMode: isDarkMode ? ThemeMode.dark : ThemeMode.light,
            theme: ThemeData(
              useMaterial3: true,
              brightness: Brightness.light,
              colorScheme: ColorScheme.fromSeed(
                seedColor: const Color(0xFF2563EB),
                brightness: Brightness.light,
                surface: Colors.white,
              ),
              scaffoldBackgroundColor: const Color(0xFFF8F9FF),
              pageTransitionsTheme: const PageTransitionsTheme(
                builders: {
                  TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
                  TargetPlatform.iOS: FadeUpwardsPageTransitionsBuilder(),
                  TargetPlatform.windows: FadeUpwardsPageTransitionsBuilder(),
                  TargetPlatform.macOS: FadeUpwardsPageTransitionsBuilder(),
                  TargetPlatform.linux: FadeUpwardsPageTransitionsBuilder(),
                },
              ),
              appBarTheme: const AppBarTheme(
                backgroundColor: Color(0xFF0F172A),
                surfaceTintColor: Colors.transparent,
                elevation: 0,
              ),
            ),
            darkTheme: ThemeData(
              useMaterial3: true,
              brightness: Brightness.dark,
              colorScheme: ColorScheme.fromSeed(
                seedColor: const Color(0xFF3B82F6),
                brightness: Brightness.dark,
                surface: const Color(0xFF0D1526),
              ),
              scaffoldBackgroundColor: const Color(0xFF060B17),
              pageTransitionsTheme: const PageTransitionsTheme(
                builders: {
                  TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
                  TargetPlatform.iOS: FadeUpwardsPageTransitionsBuilder(),
                  TargetPlatform.windows: FadeUpwardsPageTransitionsBuilder(),
                  TargetPlatform.macOS: FadeUpwardsPageTransitionsBuilder(),
                  TargetPlatform.linux: FadeUpwardsPageTransitionsBuilder(),
                },
              ),
              appBarTheme: const AppBarTheme(
                backgroundColor: Color(0xFF0F172A),
                surfaceTintColor: Colors.transparent,
                elevation: 0,
              ),
            ),
            home: const SplashScreen(nextScreen: AuthGate()),
          );
        },
      ),
    );
  }
}

/// Gated root navigation listening to real-time authStateChanges stream
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = context.watch<AuthService>();
    final currentUser = authService.firebaseUser;

    return StreamBuilder<User?>(
      initialData: currentUser,
      stream: authService.authStateChanges,
      builder: (context, snapshot) {
        if (!snapshot.hasData &&
            currentUser == null &&
            authService.currentUserProfile == null &&
            snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final user = snapshot.data ?? currentUser;

        // Active Firebase authenticated session
        if (user != null) {
          if (!user.emailVerified) {
            return VerifyEmailScreen(user: user);
          }
          return const MainLayoutScreen();
        }

        // Active in-memory profile session (e.g. offline demo fallback)
        if (authService.currentUserProfile != null) {
          return const MainLayoutScreen();
        }

        return const LoginScreen();
      },
    );
  }
}

class MainLayoutScreen extends StatefulWidget {
  const MainLayoutScreen({super.key});

  @override
  State<MainLayoutScreen> createState() => _MainLayoutScreenState();
}

class _MainLayoutScreenState extends State<MainLayoutScreen> {
  static const List<Widget> _pages = [
    HomePage(),
    ReportItemScreen(),
    MyReportsScreen(),
    ProfilePage(),
  ];

  bool _handledInitialDeepLink = false;
  StreamSubscription<List<ItemModel>>? _deepLinkSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _resolveDeepLink());
  }

  @override
  void dispose() {
    _deepLinkSub?.cancel();
    super.dispose();
  }

  void _resolveDeepLink() {
    if (_handledInitialDeepLink || !mounted) return;
    final targetItemId = Uri.base.queryParameters['item']?.trim() ?? '';
    if (targetItemId.isEmpty) {
      _handledInitialDeepLink = true;
      return;
    }

    final dbService = context.read<DatabaseService>();
    final cached = dbService.currentItemsOrNull;
    if (cached != null) {
      final match = cached.where((it) => it.id == targetItemId).firstOrNull;
      if (match != null) {
        _openDeepLinkedItem(match);
        return;
      }
    }

    _deepLinkSub = dbService.streamAllItems().listen((items) {
      if (_handledInitialDeepLink || !mounted) return;
      final match = items.where((it) => it.id == targetItemId).firstOrNull;
      if (match != null) {
        _openDeepLinkedItem(match);
      } else {
        _handledInitialDeepLink = true;
        _deepLinkSub?.cancel();
      }
    });
  }

  void _openDeepLinkedItem(ItemModel item) {
    _handledInitialDeepLink = true;
    _deepLinkSub?.cancel();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ItemDetailScreen(item: item),
      ),
    );
  }

  String _pageSubtitle(int index) {
    switch (index) {
      case 0:
        return 'CAMPUS FEED';
      case 1:
        return 'REPORT ITEM';
      case 2:
        return 'MY REPORTS';
      case 3:
        return 'CAMPUS PROFILE';
      default:
        return 'CAMPUS NETWORK';
    }
  }

  String _resolveCurrentUserId(BuildContext context) {
    try {
      final auth = Provider.of<AuthService>(context, listen: true);
      return auth.firebaseUser?.uid ?? auth.currentUserProfile?.uid ?? '';
    } catch (_) {
      return '';
    }
  }

  DatabaseService? _maybeDatabaseService(BuildContext context) {
    try {
      return Provider.of<DatabaseService>(context, listen: false);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth >= 840;
    final userUid = _resolveCurrentUserId(context);
    final dbService = _maybeDatabaseService(context);

    return ValueListenableBuilder<bool>(
      valueListenable: isMobilePreviewNotifier,
      builder: (context, isMobilePreview, _) {
        final effectiveMobile = !isDesktop || isMobilePreview;

        return ValueListenableBuilder<int>(
          valueListenable: selectedPageNotifier,
          builder: (context, selectedIndex, _) {
        return Scaffold(
          appBar: PreferredSize(
            preferredSize: Size.fromHeight(effectiveMobile ? 64 : 104),
            child: Container(
              decoration: const BoxDecoration(
                color: Color(0xFF0F172A),
                boxShadow: [
                  BoxShadow(
                    color: Color(0x1F0F172A),
                    blurRadius: 20,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: SafeArea(
                bottom: false,
                child: Column(
                  mainAxisAlignment: effectiveMobile
                      ? MainAxisAlignment.center
                      : MainAxisAlignment.spaceBetween,
                  children: [
                    // Top Bar: Logo & Actions
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // Brand Mark & Subtitle
                          InkWell(
                            onTap: () => selectedPageNotifier.value = 0,
                            borderRadius: BorderRadius.circular(8),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF2563EB),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Icon(
                                    Icons.travel_explore_rounded,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Text(
                                      'FindIt',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: -0.5,
                                        fontSize: 18,
                                        color: Colors.white,
                                        height: 1.1,
                                      ),
                                    ),
                                    Text(
                                      _pageSubtitle(selectedIndex),
                                      style: const TextStyle(
                                        color: Color(0xFF7C839B),
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0.8,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),

                          // Header Actions (Theme Toggle, Profile Avatar)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Theme Toggle
                              ValueListenableBuilder<bool>(
                                valueListenable: isDarkModeNotifier,
                                builder: (context, isDarkTheme, _) {
                                  return IconButton(
                                    tooltip: isDarkTheme
                                        ? 'Switch to Light Mode'
                                        : 'Switch to Dark Mode',
                                    icon: Icon(
                                      isDarkTheme
                                          ? Icons.light_mode_outlined
                                          : Icons.dark_mode_outlined,
                                      color: Colors.white70,
                                      size: 20,
                                    ),
                                    onPressed: () =>
                                        isDarkModeNotifier.value = !isDarkTheme,
                                  );
                                },
                              ),

                              const SizedBox(width: 4),

                              // Profile Avatar Button
                              InkWell(
                                borderRadius: BorderRadius.circular(16),
                                onTap: () => selectedPageNotifier.value = 3,
                                child: Container(
                                  width: 32,
                                  height: 32,
                                  decoration: BoxDecoration(
                                    color: selectedIndex == 3
                                        ? const Color(0xFF2563EB)
                                        : const Color(0xFF1E293B),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: selectedIndex == 3
                                          ? const Color(0xFF38BDF8)
                                          : const Color(0xFF334155),
                                      width: 1.5,
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.person_rounded,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    // Horizontal Navigation Tabs (visible on web/wide viewports only; hidden on mobile)
                    if (!effectiveMobile)
                      SizedBox(
                        height: 40,
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          physics: const BouncingScrollPhysics(),
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Row(
                            children: [
                              _buildCanopyTab(
                                title: 'Campus Feed',
                                index: 0,
                                selectedIndex: selectedIndex,
                              ),
                              const SizedBox(width: 24),
                              _buildCanopyTab(
                                title: 'Report Item',
                                index: 1,
                                selectedIndex: selectedIndex,
                              ),
                              const SizedBox(width: 24),
                              if (userUid.isNotEmpty && dbService != null)
                                StreamBuilder<List<ItemModel>>(
                                  initialData:
                                      dbService.getCachedUserReports(userUid),
                                  stream: dbService.streamUserReports(userUid),
                                  builder: (context, snapshot) {
                                    final count = snapshot.data?.length ?? 0;
                                    return _buildCanopyTab(
                                      title: 'My Reports',
                                      index: 2,
                                      selectedIndex: selectedIndex,
                                      badge: count > 0 ? '$count' : null,
                                    );
                                  },
                                )
                              else
                                _buildCanopyTab(
                                  title: 'My Reports',
                                  index: 2,
                                  selectedIndex: selectedIndex,
                                ),
                              const SizedBox(width: 24),
                              _buildCanopyTab(
                                title: 'Campus Profile',
                                index: 3,
                                selectedIndex: selectedIndex,
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          body: ResponsiveViewportWrapper(
            isMobileMode: isMobilePreview,
            child: IndexedStack(index: selectedIndex, children: _pages),
          ),
          bottomNavigationBar: effectiveMobile ? const NavBarWidget() : null,
        );
      },
    );
  },
);
  }

  Widget _buildCanopyTab({
    required String title,
    required int index,
    required int selectedIndex,
    String? badge,
  }) {
    final isSelected = index == selectedIndex;
    return InkWell(
      onTap: () {
        if (index == 1) {
          preselectedReportTypeNotifier.value = null;
        }
        selectedPageNotifier.value = index;
      },
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected ? Colors.white : const Color(0xFF94A3B8),
                  letterSpacing: 0.2,
                ),
              ),
              if (badge != null) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 1.5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF38BDF8),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    badge,
                    style: const TextStyle(
                      color: Color(0xFF0F172A),
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ],
          ),
          Container(
            height: 2.5,
            width: isSelected ? 48 : 0,
            decoration: BoxDecoration(
              color: isSelected ? const Color(0xFF38BDF8) : Colors.transparent,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ],
      ),
    );
  }
}
