import 'package:firebase_auth/firebase_auth.dart' show User;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'data/notifiers.dart';
import 'screens/login_screen.dart';
import 'screens/my_reports_screen.dart';
import 'screens/verify_email_screen.dart';
import 'services/auth_service.dart';
import 'services/database_service.dart';
import 'services/storage_service.dart';
import 'views/pages/home_page.dart';
import 'views/pages/profile_page.dart';
import 'views/pages/report_item_screen.dart';
import 'widgets/nav_bar_widget.dart';

class FindItFullApp extends StatelessWidget {
  const FindItFullApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthService>(
          create: (_) => AuthService(),
        ),
        Provider<DatabaseService>(
          create: (_) => DatabaseService(),
        ),
        Provider<StorageService>(
          create: (_) => StorageService(),
        ),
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
              scaffoldBackgroundColor: const Color(0xFFF8FAFC),
              appBarTheme: const AppBarTheme(
                backgroundColor: Colors.white,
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
              appBarTheme: const AppBarTheme(
                backgroundColor: Color(0xFF0D1526),
                surfaceTintColor: Colors.transparent,
                elevation: 0,
              ),
            ),
            home: const AuthGate(),
          );
        },
      ),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = context.watch<AuthService>();
    final currentUser = authService.firebaseUser;

    return StreamBuilder<User?>(
      stream: authService.authStateChanges,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        final user = snapshot.data ?? currentUser;

        if (user != null) {
          if (!user.emailVerified) {
            return VerifyEmailScreen(user: user);
          }
          return const MainLayoutScreen();
        }

        if (authService.currentUserProfile != null) {
          return const MainLayoutScreen();
        }

        return const LoginScreen();
      },
    );
  }
}

class MainLayoutScreen extends StatelessWidget {
  const MainLayoutScreen({super.key});

  static const List<Widget> _pages = [
    HomePage(),
    ReportItemScreen(),
    MyReportsScreen(),
    ProfilePage(),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth >= 840;

    return ValueListenableBuilder<int>(
      valueListenable: selectedPageNotifier,
      builder: (context, selectedIndex, _) {
        return Scaffold(
          appBar: AppBar(
            backgroundColor: isDark ? const Color(0xFF0D1526) : Colors.white,
            elevation: 0,
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(1),
              child: Divider(
                height: 1,
                color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
              ),
            ),
            title: Row(
              children: [
                InkWell(
                  onTap: () => selectedPageNotifier.value = 0,
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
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
                        Text(
                          'FindIt',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.5,
                            fontSize: 20,
                            color: isDark ? Colors.white : const Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFF2563EB).withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: const Color(0xFF2563EB).withValues(alpha: 0.3),
                            ),
                          ),
                          child: const Text(
                            'CAMPUS',
                            style: TextStyle(
                              color: Color(0xFF3B82F6),
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                if (isDesktop) ...[
                  const SizedBox(width: 32),
                  _buildNavButton(
                    context: context,
                    index: 0,
                    currentIndex: selectedIndex,
                    title: 'Campus Feed',
                    icon: Icons.travel_explore_rounded,
                    isDark: isDark,
                  ),
                  const SizedBox(width: 8),
                  _buildNavButton(
                    context: context,
                    index: 1,
                    currentIndex: selectedIndex,
                    title: 'Report Item',
                    icon: Icons.add_circle_outline_rounded,
                    isDark: isDark,
                  ),
                  const SizedBox(width: 8),
                  _buildNavButton(
                    context: context,
                    index: 2,
                    currentIndex: selectedIndex,
                    title: 'My Reports',
                    icon: Icons.assignment_outlined,
                    isDark: isDark,
                  ),
                  const SizedBox(width: 8),
                  _buildNavButton(
                    context: context,
                    index: 3,
                    currentIndex: selectedIndex,
                    title: 'Campus Profile',
                    icon: Icons.person_outline_rounded,
                    isDark: isDark,
                  ),
                ],
              ],
            ),
            actions: [
              if (isDesktop) ...[
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2563EB),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: () {
                    preselectedReportTypeNotifier.value = null;
                    selectedPageNotifier.value = 1;
                  },
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text(
                    '+ Report Item',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              ValueListenableBuilder<bool>(
                valueListenable: isDarkModeNotifier,
                builder: (context, isDarkMode, _) {
                  return IconButton(
                    tooltip: isDarkMode ? 'Switch to Light Mode' : 'Switch to Dark Navy Mode',
                    icon: Icon(
                      isDarkMode ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                      color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569),
                    ),
                    onPressed: () {
                      isDarkModeNotifier.value = !isDarkMode;
                    },
                  );
                },
              ),
              const SizedBox(width: 12),
            ],
          ),
          body: IndexedStack(
            index: selectedIndex,
            children: _pages,
          ),
          bottomNavigationBar: isDesktop ? null : const NavBarWidget(),
        );
      },
    );
  }

  Widget _buildNavButton({
    required BuildContext context,
    required int index,
    required int currentIndex,
    required String title,
    required IconData icon,
    required bool isDark,
  }) {
    final isSelected = index == currentIndex;
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => selectedPageNotifier.value = index,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? (isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9))
              : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color: isSelected
                  ? const Color(0xFF3B82F6)
                  : (isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B)),
            ),
            const SizedBox(width: 6),
            Text(
              title,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected
                    ? (isDark ? Colors.white : const Color(0xFF0F172A))
                    : (isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
