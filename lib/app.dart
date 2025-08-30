import 'package:flutter/material.dart';
import 'package:flutter_styled_toast/flutter_styled_toast.dart';
import 'package:task_manger/ui/screens/debug_admin.dart';
import 'package:task_manger/ui/screens/splash_screen.dart';
import 'package:task_manger/ui/screens/main_bottom_nav_bar_screen.dart';
import 'package:task_manger/ui/utils/app_colors.dart';

class TaskManagerApp extends StatefulWidget {
  const TaskManagerApp({super.key});

  @override
  State<TaskManagerApp> createState() => _TaskManagerAppState();
}

class _TaskManagerAppState extends State<TaskManagerApp> {
  @override
  Widget build(BuildContext context) {
    return StyledToast(
      locale: const Locale('en', 'US'),
      duration: const Duration(seconds: 3),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorSchemeSeed: AppColor.themeColor,
          textTheme: const TextTheme(),
          inputDecorationTheme: _inputDecorationTheme(),
          elevatedButtonTheme: _elevatedButtonTheme(),
        ),
        home: const SplashScreen(),
        routes: {
          // Main application routes
          '/services': (context) => const MainBottomNavBarScreen(initialIndex: 1),
          '/buy': (context) => const MainBottomNavBarScreen(initialIndex: 2),
          '/cart': (context) => const MainBottomNavBarScreen(initialIndex: 3),
          '/home': (context) => const MainBottomNavBarScreen(initialIndex: 0),

          // Debug-only routes that should be removed in production
          '/debug/admin': (context) => const DebugAdminScreen(),
        },
      ),
    );
  }
  ElevatedButtonThemeData _elevatedButtonTheme(){
    return ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColor.themeColor,
        foregroundColor: Colors.white,
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        fixedSize: const Size.fromWidth(double.maxFinite),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
  }

  InputDecorationTheme _inputDecorationTheme(){
    return InputDecorationTheme(
      fillColor: Colors.white,
      filled: true,
      hintStyle: TextStyle(
        fontWeight: FontWeight.w400,
      ),
      border: _inputBorder(),
      enabledBorder: _inputBorder(),
      errorBorder: _inputBorder(),
      focusedBorder: _inputBorder(),
    );
  }

  OutlineInputBorder _inputBorder(){
    return  OutlineInputBorder(
      borderSide: BorderSide.none,
      borderRadius: BorderRadius.circular(8), 
    );
  }

}
