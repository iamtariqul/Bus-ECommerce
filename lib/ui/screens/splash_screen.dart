import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:task_manger/ui/screens/sign_in_screen.dart';
import 'package:task_manger/ui/utils/assets_path.dart';
import 'package:task_manger/ui/widgets/screen_backgound.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}
class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    // Use a post-frame callback to ensure the context is available
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _moveToNextScreen();
    });
  }

  Future<void> _moveToNextScreen() async {
    try {
      // Wait for 2 seconds
      await Future.delayed(const Duration(seconds: 2));
      
      // Check if the widget is still mounted before navigating
      if (!mounted) return;
      
      // Navigate to sign in screen
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const SignInScreen()),
      );
    } catch (e) {
      // Handle any errors that might occur during navigation
      debugPrint('Error navigating from splash screen: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ScreenBackGround(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [SvgPicture.asset(AssetsPath.logoSvg, width: 200)],
          ),
        ),
      ),
    );
  }
}
