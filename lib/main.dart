import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'services/language_service.dart';
import 'services/location_service.dart';
import 'package:firebase_core/firebase_core.dart';
import 'screens/home_screen.dart';
import 'screens/splash_screen.dart';
import 'widgets/app_drawer.dart';
import 'services/auth_gate.dart';
import 'services/notification_service.dart';
import 'services/theme_service.dart';
import 'screens/more_screen.dart';
import 'screens/my_ads_screen.dart';
import 'screens/favorites_screen.dart';
import 'screens/post_ad_chooser_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  await NotificationService.init();
  await ThemeService.init();
  await LanguageService.init();
  await LocationService.preload();
  runApp(const SouqnaApp());
}

class AppColors {
  static const Color accent = Color(0xFFA0285A);

  static Color get background =>
      ThemeService.isDarkMode.value ? const Color(0xFF1E2128) : const Color(0xFFF5F5F0);
  static Color get card =>
      ThemeService.isDarkMode.value ? const Color(0xFF2A2E36) : Colors.white;
  static Color get textPrimary =>
      ThemeService.isDarkMode.value ? Colors.white : const Color(0xFF1E2128);
  static Color get textSecondary =>
      ThemeService.isDarkMode.value ? const Color(0xFFB0B0B8) : const Color(0xFF6E6E73);
  static Color get iconInactive =>
      ThemeService.isDarkMode.value ? const Color(0xFF7A7A85) : const Color(0xFFA0A0A5);
}

class SouqnaApp extends StatelessWidget {
  const SouqnaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: ThemeService.isDarkMode,
      builder: (context, isDark, _) {
        return ValueListenableBuilder<Locale>(
          valueListenable: LanguageService.currentLocale,
          builder: (context, currentLocale, _) {
            return MaterialApp(
              key: ValueKey('${isDark}_${currentLocale.languageCode}'),
              title: 'Souqna',
              debugShowCheckedModeBanner: false,
              locale: currentLocale,
              supportedLocales: const [
                Locale('ar'),
                Locale('en'),
                Locale('fr'),
              ],
              localizationsDelegates: const [
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
              theme: ThemeData(
                brightness: Brightness.light,
                scaffoldBackgroundColor: const Color(0xFFF5F5F0),
                primaryColor: AppColors.accent,
                colorScheme: ColorScheme.fromSeed(
                  seedColor: AppColors.accent,
                  brightness: Brightness.light,
                  surface: Colors.white,
                ),
              ),
              darkTheme: ThemeData(
                brightness: Brightness.dark,
                scaffoldBackgroundColor: const Color(0xFF1E2128),
                primaryColor: AppColors.accent,
                colorScheme: ColorScheme.fromSeed(
                  seedColor: AppColors.accent,
                  brightness: Brightness.dark,
                  surface: const Color(0xFF2A2E36),
                ),
              ),
              home: const SplashScreen(),
            );
          },
        );
      },
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  int _currentIndex = 0;
  final _homeKey = GlobalKey<HomeScreenState>();


  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    NotificationService.checkOrderStatusChanges();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      NotificationService.checkOrderStatusChanges();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: ThemeService.isDarkMode,
      builder: (context, isDark, _) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
                drawer: AppDrawer(onCategoryTap: (name) => _homeKey.currentState?.navigateToCategory(context, name)),
        body: HomeScreen(key: _homeKey),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
        floatingActionButton: _buildFab(),
          bottomNavigationBar: _buildBottomNav(),
          ),
        );
      },
    );
  }

  Widget _buildFab() {
    return Container(
      margin: const EdgeInsets.only(top: 14),
      child: FloatingActionButton(
        onPressed: () {
          requireAuth(
            context,
            () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const PostAdChooserScreen(),
                ),
              );
            },
            message: LanguageService.tr('login_to_add_ad'),
          );
        },
        backgroundColor: AppColors.accent,
        elevation: 8,
        shape: const CircleBorder(),
        child: const Icon(Icons.add, color: Colors.white, size: 32),
      ),
    );
  }

  Widget _buildBottomNav() {
    return BottomAppBar(
      color: AppColors.card,
      shape: const CircularNotchedRectangle(),
      notchMargin: 10,
      height: 65,
      padding: EdgeInsets.zero,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _navItemIcon(Icons.home_outlined, LanguageService.tr('home'), 0),
          _navItemImage('images/icon_myads.png', LanguageService.tr('my_ads'), 1,
              onTapCustom: () {
            requireAuth(
              context,
              () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const MyAdsScreen()),
                );
              },
              message: LanguageService.tr('login_to_view_ads'),
            );
          }),
          const SizedBox(width: 55),
          _navItemIcon(Icons.favorite_border, LanguageService.tr('favorites'), 2),
          _navItemIcon(Icons.more_horiz, LanguageService.tr('more'), 3),
        ],
      ),
    );
  }

  Widget _navItemIcon(IconData icon, String label, int index) {
    final isActive = _currentIndex == index;
    return InkWell(
      onTap: () {
        if (index == 2) {
          requireAuth(
            context,
            () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const FavoritesScreen()),
              );
            },
            message: LanguageService.tr('login_to_view_fav'),
          );
        } else if (index == 3) {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const MoreScreen()),
          );
        } else {
          setState(() => _currentIndex = index);
        }
      },
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: isActive ? AppColors.accent : AppColors.iconInactive,
              size: 23,
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                color: isActive ? AppColors.accent : AppColors.iconInactive,
                fontSize: 9,
                fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _navItemImage(String asset, String label, int index,
      {VoidCallback? onTapCustom}) {
    final isActive = _currentIndex == index;
    return InkWell(
      onTap: onTapCustom ?? () => setState(() => _currentIndex = index),
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ColorFiltered(
              colorFilter: ColorFilter.mode(
                isActive ? AppColors.accent : AppColors.iconInactive,
                BlendMode.srcIn,
              ),
              child: Image.asset(
                asset,
                width: 23,
                height: 23,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                color: isActive ? AppColors.accent : AppColors.iconInactive,
                fontSize: 9,
                fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
// force rebuild
// force rebuild
