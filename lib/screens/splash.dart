import 'package:flutter/material.dart';

import '../db.dart';
import '../theme.dart';
import '../utils.dart';
import 'auth.dart';
import 'home.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..forward();

  @override
  void initState() {
    super.initState();
    _go();
  }

  Future<void> _go() async {
    await Future.delayed(const Duration(milliseconds: 2600));
    final logged = await Session.isLoggedIn();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => logged ? const HomeShell() : const AuthScreen()),
    );
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(colors: [C.navy, C.navy2], begin: Alignment.topCenter, end: Alignment.bottomCenter),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: FadeTransition(
                    opacity: _c,
                    child: ScaleTransition(
                      scale: CurvedAnimation(parent: _c, curve: Curves.easeOutBack),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const AppLogo(size: 116),
                          const SizedBox(height: 26),
                          const Text('ServisKu',
                              style: TextStyle(color: Colors.white, fontSize: 38, fontWeight: FontWeight.w800, letterSpacing: 0.5)),
                          const SizedBox(height: 8),
                          Container(width: 44, height: 4, decoration: BoxDecoration(color: C.orange, borderRadius: BorderRadius.circular(4))),
                          const SizedBox(height: 12),
                          const Text('Solusi Mudah Kelola Bengkel',
                              style: TextStyle(color: Colors.white70, fontSize: 16, letterSpacing: 0.3)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(bottom: 36),
                child: SizedBox(
                  width: 26,
                  height: 26,
                  child: CircularProgressIndicator(strokeWidth: 2.6, color: C.orange),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
