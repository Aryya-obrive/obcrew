import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/theme/app_colors.dart';
import 'core/widgets/force_update_gate.dart';
import 'core/widgets/start_job/mechanic_torque_header.dart';
import 'core/widgets/start_job/seat_belt_ride_header.dart';
import 'domain/entities/partner_type.dart';
import 'providers/start_job_banner_provider.dart';
import 'screens/splash_screen/splash_screen.dart';

/// Root navigator key allowing global overlays to navigate back to the shell.
final GlobalKey<NavigatorState> obcrewNavigatorKey = GlobalKey<NavigatorState>();

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }
  } catch (_) {}
  debugPrint('[OBCrew FCM] Background message received: ${message.messageId}');
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp();
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  } catch (error) {
    debugPrint('Firebase initialization warning: $error');
  }

  try {
    await dotenv.load(fileName: '.env');
  } catch (error) {
    debugPrint('Optional .env file was not loaded: $error');
  }

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
    ),
  );

  runApp(
    const ProviderScope(
      child: OBCrewApp(),
    ),
  );
}

class OBCrewApp extends StatelessWidget {
  final Widget? home;

  const OBCrewApp({
    super.key,
    this.home,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: obcrewNavigatorKey,
      title: 'OBCREW',
      debugShowCheckedModeBanner: false,
      builder: (context, child) {
        return ForceUpdateGate(
          child: Stack(
            children: [
              ?child,
              const _GlobalStartJobHeaderOverlay(),
            ],
          ),
        );
      },
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'HelveticaNeue',
        textTheme: ThemeData.light().textTheme
            .apply(
              fontFamily: 'HelveticaNeue',
              bodyColor: AppColors.textPrimary,
              displayColor: AppColors.brandTeal,
            )
            .copyWith(
              titleLarge: const TextStyle(
                fontFamily: 'HelveticaNeue',
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.brandTeal,
              ),
              titleMedium: const TextStyle(
                fontFamily: 'HelveticaNeue',
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppColors.brandTeal,
              ),
              bodyMedium: const TextStyle(
                fontFamily: 'HelveticaNeue',
                fontSize: 15,
                fontWeight: FontWeight.w400,
                color: AppColors.textPrimary,
              ),
              bodySmall: const TextStyle(
                fontFamily: 'HelveticaNeue',
                fontSize: 13,
                fontWeight: FontWeight.w400,
                color: AppColors.textSecondary,
              ),
            ),
        scaffoldBackgroundColor: AppColors.scaffoldCanvas,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.brandTeal,
          primary: AppColors.brandLime,
          onPrimary: AppColors.brandTeal,
          secondary: AppColors.brandTeal,
          onSecondary: Colors.white,
          surface: Colors.white,
          surfaceContainerLowest: Colors.white,
          error: AppColors.error,
          onError: Colors.white,
          outline: AppColors.cardBorder,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          surfaceTintColor: Colors.transparent,
          foregroundColor: AppColors.textPrimary,
        ),
        cardTheme: CardThemeData(
          color: AppColors.background,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(
              color: Colors.white.withValues(alpha: 0.75),
              width: 1.0,
            ),
          ),
        ),
        inputDecorationTheme: const InputDecorationTheme(
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          errorBorder: InputBorder.none,
          focusedErrorBorder: InputBorder.none,
        ),
        dialogTheme: DialogThemeData(
          backgroundColor: Colors.white.withValues(alpha: 0.90),
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(
              color: Colors.white.withValues(alpha: 0.78),
              width: 1.15,
            ),
          ),
        ),
        bottomSheetTheme: const BottomSheetThemeData(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
          ),
        ),
        splashFactory: InkSparkle.splashFactory,
        pageTransitionsTheme: const PageTransitionsTheme(
          builders: {
            TargetPlatform.android: _ObcrewPageTransitionsBuilder(),
            TargetPlatform.iOS: _ObcrewPageTransitionsBuilder(),
          },
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.brandLime,
            foregroundColor: AppColors.brandTeal,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            overlayColor: AppColors.brandTeal.withValues(alpha: 0.14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: AppColors.brandLime,
          foregroundColor: AppColors.brandTeal,
          elevation: 2,
        ),
        switchTheme: SwitchThemeData(
          thumbColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return AppColors.brandTeal;
            }
            return Colors.white;
          }),
          trackColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return AppColors.brandLime;
            }
            return AppColors.cardBorder;
          }),
          trackOutlineColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return AppColors.brandLime;
            }
            return AppColors.cardBorder;
          }),
        ),
        tabBarTheme: const TabBarThemeData(
          labelColor: AppColors.brandTeal,
          unselectedLabelColor: AppColors.textSecondary,
          indicatorColor: AppColors.brandLime,
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.brandTeal,
            overlayColor: AppColors.brandTeal.withValues(alpha: 0.10),
            side: const BorderSide(color: AppColors.brandTeal, width: 1.3),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            foregroundColor: AppColors.brandTeal,
            overlayColor: AppColors.brandLime.withValues(alpha: 0.22),
          ),
        ),
        iconButtonTheme: IconButtonThemeData(
          style: IconButton.styleFrom(
            overlayColor: AppColors.brandTeal.withValues(alpha: 0.10),
          ),
        ),
        snackBarTheme: SnackBarThemeData(
          backgroundColor: AppColors.darkBackground,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      home: home ?? const SplashScreen(),
    );
  }
}

class _GlobalStartJobHeaderOverlay extends ConsumerWidget {
  const _GlobalStartJobHeaderOverlay();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final event = ref.watch(startJobBannerProvider);
    if (event == null) return const SizedBox.shrink();

    void handleTap() {
      ref.read(shellTabJumpProvider.notifier).jumpTo(1);
      obcrewNavigatorKey.currentState?.popUntil((route) => route.isFirst);
    }

    void handleDismiss() {
      ref.read(startJobBannerProvider.notifier).dismissCurrent();
    }

    return Positioned(
      top: MediaQuery.viewPaddingOf(context).top,
      left: 0,
      right: 0,
      child: event.partnerType == PartnerType.mechanic
          ? MechanicTorqueHeader(
              key: ValueKey(event.onceKey),
              bookingId: event.bookingId,
              customerName: event.customerName,
              bookingCode: event.bookingCode,
              onTap: handleTap,
              onDismissed: handleDismiss,
            )
          : SeatBeltRideHeader(
              key: ValueKey(event.onceKey),
              bookingId: event.bookingId,
              customerName: event.customerName,
              bookingCode: event.bookingCode,
              onTap: handleTap,
              onDismissed: handleDismiss,
            ),
    );
  }
}

/// Smooth directional glide + fade route transition for pushed screens.
class _ObcrewPageTransitionsBuilder extends PageTransitionsBuilder {
  const _ObcrewPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final isReversed = animation.status == AnimationStatus.reverse;
    final curve = isReversed ? Curves.easeInCubic : Curves.easeOutCubic;
    final curved = CurvedAnimation(parent: animation, curve: curve);
    final slide = Tween<Offset>(
      begin: const Offset(0.06, 0.0),
      end: Offset.zero,
    ).animate(curved);

    final exitFade = Tween<double>(begin: 1.0, end: 0.92).animate(
      CurvedAnimation(parent: secondaryAnimation, curve: Curves.easeOut),
    );

    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: slide,
        child: FadeTransition(
          opacity: exitFade,
          child: child,
        ),
      ),
    );
  }
}
