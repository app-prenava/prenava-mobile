import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/utils/shared_prefs_helper.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../profile/presentation/providers/profile_providers.dart';
import '../../../screening/presentation/providers/screening_providers.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _setupAnimations();
    _animationController.forward();
    _navigateAfterDelay();
  }

  void _setupAnimations() {
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeInOut,
      ),
    );

    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeOutBack,
      ),
    );
  }

  Future<void> _navigateAfterDelay() async {
    await Future.delayed(const Duration(milliseconds: 1500));
    if (!mounted) return;

    await _performNavigation();
  }

  Future<void> _performNavigation() async {
    // Pastikan auth state sudah di-load dari local storage/backend
    await ref.read(authNotifierProvider.notifier).initialize();

    final authState = ref.read(authNotifierProvider);

    if (!mounted) return;

    // Jika user terbukti memiliki sesi aktif dan data user valid
    if (authState.isAuthenticated && authState.user != null) {
      try {
        await ref.read(profileNotifierProvider.notifier).loadProfile();
      } catch (_) {}
      final profileState = ref.read(profileNotifierProvider);

      if (!mounted) return;

      if (profileState.hasProfile) {
        final screeningResult =
            await ref.read(screeningNotifierProvider.notifier).loadLatest();
        if (!mounted) return;
        if (screeningResult != null && !screeningResult.hasCompletedScreening) {
          context.go('/screening', extra: {'isInitial': true});
        } else {
          context.go('/home');
        }
      } else {
        context.go('/profile-onboarding');
      }
      return;
    }

    // If not authenticated, check onboarding status
    final prefsHelper = SharedPrefsHelper();
    final onboardingDone = await prefsHelper.isOnboardingComplete();

    if (!mounted) return;

    if (onboardingDone) {
      // User already saw onboarding, go to login
      context.go('/login');
    } else {
      // First time user, show onboarding
      context.go('/onboarding');
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: AnimatedBuilder(
          animation: _animationController,
          builder: (context, child) {
            final screenWidth = MediaQuery.of(context).size.width;
            final logoSize = screenWidth * 0.18; // smaller and responsive
            return FadeTransition(
              opacity: _fadeAnimation,
              child: ScaleTransition(
                scale: _scaleAnimation,
                child: Image.asset(
                  'assets/images/prenava_logo.png',
                  width: logoSize,
                  height: logoSize,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) {
                    return const SizedBox.shrink();
                  },
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
