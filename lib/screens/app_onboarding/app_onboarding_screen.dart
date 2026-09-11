import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../onboarding_kyc/choose_partner_type_screen.dart';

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

  void _navigateToNext() {
    final destination = widget.nextScreen ?? const ChoosePartnerTypeScreen();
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
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFFBFFFF7),
                Color(0xFFCAFEF7),
                Color(0xFFD8FFFA),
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
                          children: [
                            const Spacer(flex: 2),

                            // Isometric 3D Illustration
                            Expanded(
                              flex: 12,
                              child: Center(
                                child: Image.asset(
                                  slide.imagePath,
                                  fit: BoxFit.contain,
                                  errorBuilder: (context, error, stackTrace) {
                                    return const Icon(
                                      Icons.image_outlined,
                                      size: 100,
                                      color: Color(0xFF1A817F),
                                    );
                                  },
                                ),
                              ),
                            ),

                            const Spacer(flex: 2),

                            // Title
                            Text(
                              slide.title,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Color(0xFF1A817F),
                                fontSize: 28,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 3.0,
                              ),
                            ),

                            const SizedBox(height: 12),

                            // Subtitle
                            Text(
                              slide.subtitle,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Color(0xFF4C877D),
                                fontSize: 16,
                                fontWeight: FontWeight.w400,
                                height: 1.45,
                                letterSpacing: 0.5,
                              ),
                            ),

                            const Spacer(flex: 3),
                          ],
                        ),
                      );
                    },
                  ),
                ),

                // Dots indicator
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(_slides.length, (index) {
                    final isActive = index == _currentPage;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isActive
                            ? const Color(0xFF0F4A42)
                            : const Color(0xFF8DC0B6),
                      ),
                    );
                  }),
                ),

                const SizedBox(height: 24),

                // Bottom Controls: SKIP/NEXT for slides 1 & 2; Get Started for slide 3
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: SizedBox(
                    height: 56,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      child: _currentPage == _slides.length - 1
                          ? SizedBox(
                              key: const ValueKey('get_started_btn'),
                              width: double.infinity,
                              height: 56,
                              child: ElevatedButton(
                                onPressed: _navigateToNext,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF0A443A),
                                  foregroundColor: Colors.white,
                                  elevation: 4,
                                  shadowColor: const Color(0x4000392F),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(28),
                                  ),
                                ),
                                child: const Text(
                                  'Get Started',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1.2,
                                  ),
                                ),
                              ),
                            )
                          : Row(
                              key: const ValueKey('skip_next_row'),
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                TextButton(
                                  onPressed: _navigateToNext,
                                  style: TextButton.styleFrom(
                                    foregroundColor: const Color(0xFF7BA89E),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 12,
                                    ),
                                  ),
                                  child: const Text(
                                    'SKIP',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 2.0,
                                    ),
                                  ),
                                ),
                                TextButton(
                                  onPressed: _nextPage,
                                  style: TextButton.styleFrom(
                                    foregroundColor: const Color(0xFF0D5341),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 12,
                                    ),
                                  ),
                                  child: const Text(
                                    'NEXT',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 2.0,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                ),

                const SizedBox(height: 28),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
