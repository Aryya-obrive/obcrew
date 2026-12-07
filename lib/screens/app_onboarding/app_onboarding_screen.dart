import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../auth/login_screen.dart';

class OnboardingSlideData {
  final String imagePath;
  final String title;
  final String subtitle;

  const OnboardingSlideData({
    required this.imagePath,
    required this.title,
    required this.subtitle,
  });
}

class AppOnboardingScreen extends StatefulWidget {
  final Widget? nextScreen;

  const AppOnboardingScreen({
    super.key,
    this.nextScreen,
  });

  @override
  State<AppOnboardingScreen> createState() => _AppOnboardingScreenState();
}

class _AppOnboardingScreenState extends State<AppOnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  static const List<OnboardingSlideData> _slides = [
    OnboardingSlideData(
      imagePath: 'assets/images/app_onboarding/onboarding1.png',
      title: 'DRIVE',
      subtitle: 'Your smarter way to book a\ntrusted driver.',
    ),
    OnboardingSlideData(
      imagePath: 'assets/images/app_onboarding/onboarding2.png',
      title: 'FIX',
      subtitle: 'Smarter car care, right at\nyour doorstep.',
    ),
    OnboardingSlideData(
      imagePath: 'assets/images/app_onboarding/onboarding3.png',
      title: 'MOVE',
      subtitle: 'From pickup to destination,\neffortlessly.',
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _navigateToNext() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('obcrew_has_seen_onboarding', true);
    } catch (_) {}

    if (!mounted) return;
    final destination = widget.nextScreen ?? const LoginScreen();
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => destination,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
        transitionDuration: const Duration(milliseconds: 500),
      ),
    );
  }

  void _nextPage() {
    if (_currentPage < _slides.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    } else {
      _navigateToNext();
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final imageHeight = (size.height * 0.40).clamp(240.0, 360.0);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      child: Scaffold(
        body: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFFBDFFF6),
                Color(0xFFE2FFFB),
              ],
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                // PageView for the 3 slides
                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    onPageChanged: (index) {
                      setState(() {
                        _currentPage = index;
                      });
                    },
                    itemCount: _slides.length,
                    itemBuilder: (context, index) {
                      final slide = _slides[index];
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Spacer(flex: 2),

                            // Isometric 3D Illustration
                            Image.asset(
                              slide.imagePath,
                              height: imageHeight,
                              fit: BoxFit.contain,
                              errorBuilder: (context, error, stackTrace) {
                                return const Icon(
                                  Icons.image_outlined,
                                  size: 100,
                                  color: Color(0xFF1A817F),
                                );
                              },
                            ),

                            const Spacer(flex: 1),

                            // Title
                            Text(
                              slide.title,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontFamily: 'Microgramma',
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF1A817F),
                                letterSpacing: 2.0,
                              ),
                            ),

                            const SizedBox(height: 12),

                            // Subtitle
                            Text(
                              slide.subtitle,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontFamily: 'Michroma',
                                fontSize: 13,
                                fontWeight: FontWeight.w400,
                                color: Color(0xFF50847F),
                                height: 1.5,
                                letterSpacing: 0.4,
                              ),
                            ),

                            const Spacer(flex: 2),
                          ],
                        ),
                      );
                    },
                  ),
                ),

                // Bottom Controls: SKIP/Dots/NEXT for slides 1 & 2; Get Started for slide 3
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
                  child: _currentPage == _slides.length - 1
                      ? _buildGetStartedButton()
                      : _buildBottomNavRow(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Row for Screen 1 & 2: SKIP (left) — Dots (center) — NEXT (right)
  Widget _buildBottomNavRow() {
    return SizedBox(
      height: 52,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // SKIP on Left
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: _navigateToNext,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              ),
              child: const Text(
                'SKIP',
                style: TextStyle(
                  fontFamily: 'Microgramma',
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF7EC7BC),
                  letterSpacing: 1.5,
                ),
              ),
            ),
          ),

          // 3 Indicator Dots in Center
          Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(_slides.length, (index) {
              final isActive = index == _currentPage;
              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 4),
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isActive
                      ? const Color(0xFF1A817F)
                      : const Color(0xFFA5E3DB),
                ),
              );
            }),
          ),

          // NEXT on Right
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _nextPage,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              ),
              child: const Text(
                'NEXT',
                style: TextStyle(
                  fontFamily: 'Microgramma',
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1A817F),
                  letterSpacing: 1.5,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Button for Screen 3: "Get Started" Pill Button
  Widget _buildGetStartedButton() {
    return Container(
      width: double.infinity,
      height: 56,
      decoration: BoxDecoration(
        color: const Color(0xFF1A817F),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1A817F).withValues(alpha: 0.25),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(28),
          onTap: _navigateToNext,
          child: const Center(
            child: Text(
              'Get Started',
              style: TextStyle(
                fontFamily: 'Michroma',
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.white,
                letterSpacing: 0.8,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
