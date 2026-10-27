// import 'dart:async';
// import 'package:flutter/material.dart';
// import '../constants/colors.dart';
// import '../constants/strings.dart';
// import 'home_screen.dart';

// class SplashScreen extends StatefulWidget {
//   const SplashScreen({super.key});

//   @override
//   State<SplashScreen> createState() => _SplashScreenState();
// }

// class _SplashScreenState extends State<SplashScreen>
//     with SingleTickerProviderStateMixin {
//   late AnimationController _controller;
//   late Animation<double> _fadeAnimation;
//   late Animation<double> _scaleAnimation;

//   @override
//   void initState() {
//     super.initState();

//     _controller = AnimationController(
//       vsync: this,
//       duration: const Duration(milliseconds: 1500),
//     );

//     _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
//       CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
//     );

//     _scaleAnimation = Tween<double>(begin: 0.5, end: 1.0).animate(
//       CurvedAnimation(parent: _controller, curve: Curves.elasticOut),
//     );

//     _controller.forward();

//     Timer(const Duration(seconds: 3), () {
//       if (mounted) {
//         Navigator.of(context).pushReplacement(
//           PageRouteBuilder(
//             pageBuilder: (_, __, ___) => const HomeScreen(),
//             transitionsBuilder: (_, animation, __, child) {
//               return FadeTransition(opacity: animation, child: child);
//             },
//             transitionDuration: const Duration(milliseconds: 600),
//           ),
//         );
//       }
//     });
//   }

//   @override
//   void dispose() {
//     _controller.dispose();
//     super.dispose();
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       body: Container(
//         width: double.infinity,
//         height: double.infinity,
//         decoration: const BoxDecoration(
//           gradient: LinearGradient(
//             begin: Alignment.topCenter,
//             end: Alignment.bottomCenter,
//             colors: [
//               AppColors.primaryDark,
//               AppColors.primary,
//               AppColors.primaryLight,
//             ],
//           ),
//         ),
//         child: FadeTransition(
//           opacity: _fadeAnimation,
//           child: ScaleTransition(
//             scale: _scaleAnimation,
//             child: Column(
//               mainAxisAlignment: MainAxisAlignment.center,
//               children: [
//                 // ── Logo PNG ──
//                 Container(
//                   width: 160,
//                   height: 160,
//                   decoration: BoxDecoration(
//                     color: AppColors.white.withOpacity(0.15),
//                     shape: BoxShape.circle,
//                   ),
//                   child: ClipOval(
//                     child: Padding(
//                       padding: const EdgeInsets.all(20),
//                       child: Image.asset(
//                         'assets/vitrityalabs.png',
//                         fit: BoxFit.contain,
//                         errorBuilder: (_, __, ___) {
//                           // Fallback if image not found
//                           return const Icon(
//                             Icons.monitor_heart,
//                             size: 80,
//                             color: AppColors.splashText,
//                           );
//                         },
//                       ),
//                     ),
//                   ),
//                 ),
//                 const SizedBox(height: 30),
//                 const Text(
//                   AppStrings.appName,
//                   style: TextStyle(
//                     fontSize: 28,
//                     fontWeight: FontWeight.bold,
//                     color: AppColors.splashText,
//                     letterSpacing: 1.2,
//                   ),
//                 ),
//                 const SizedBox(height: 10),
//                 Text(
//                   AppStrings.splashTagline,
//                   style: TextStyle(
//                     fontSize: 16,
//                     color: AppColors.splashText.withOpacity(0.8),
//                     letterSpacing: 0.5,
//                   ),
//                 ),
//                 const SizedBox(height: 50),
//                 SizedBox(
//                   width: 40,
//                   height: 40,
//                   child: CircularProgressIndicator(
//                     strokeWidth: 3,
//                     valueColor: AlwaysStoppedAnimation<Color>(
//                       AppColors.splashText.withOpacity(0.7),
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         ),
//       ),
//     );
//   }
// }


import 'dart:async';
import 'package:flutter/material.dart'; 
import 'home_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Timer(const Duration(seconds: 3), () {
      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => const HomeScreen(),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Image.asset(
          'assets/vitrityalabs.png',
          width: 200,
          height: 200,
        ),
      ),
    );
  }
}
