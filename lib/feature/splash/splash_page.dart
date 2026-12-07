import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:frontend/feature/splash/long_jump_splash_animation.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        context.go('/playback');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFA5C3ED),
      body: Center(
        child: SizedBox(
          width: math.min(340, MediaQuery.sizeOf(context).width * 0.88),
          child: const LongJumpSplashAnimation(),
        ),
      ),
    );
  }
}
