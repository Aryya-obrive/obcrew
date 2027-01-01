import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obcrew_app/core/theme/app_colors.dart';
import 'package:obcrew_app/core/widgets/liquid_glass_bottom_sheet.dart';
import 'package:obcrew_app/screens/profile/profile_tab_screen.dart';
import 'package:obcrew_app/screens/service_area/service_area_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('OBPARK #F8FAF5 Color & Surface Tokens', () {
    test('AppColors defines exact OBPARK production tokens', () {
      expect(AppColors.background, const Color(0xFFF8FAF5));
      expect(AppColors.scaffoldCanvas, const Color(0xFFF8FAF5));
      expect(AppColors.surface, const Color(0xFFFFFFFF));
      expect(AppColors.formCard, const Color(0xFFEAF2EF));
      expect(AppColors.secondarySurface, const Color(0xFFEAF2EF));
      expect(AppColors.formBorder, const Color(0xFFD5E1DC));
      expect(AppColors.brandPrimary, const Color(0xFFD5E24A));
      expect(AppColors.brandContrast, const Color(0xFF2A2720));
      expect(AppColors.textPrimary, const Color(0xFF263431));
      expect(AppColors.textSecondary, const Color(0xFF78857F));
      expect(AppColors.border, const Color(0xFFA3B197));
      expect(AppColors.success, const Color(0xFF23865A));
      expect(AppColors.warning, const Color(0xFFE99A35));
      expect(AppColors.error, const Color(0xFFD94B45));
    });

    test('Surface helpers enforce expected gradients and zero double-neumorphism', () {
      final neuro = AppColors.neumorphicDecoration();
      expect(
        (neuro.gradient as LinearGradient).colors,
        const [Color(0xFFF8FAF5), Color(0xFFECEFE8)],
      );
      expect(neuro.boxShadow, hasLength(2));

      final clay = AppColors.claymorphicDecoration();
      expect(
        (clay.gradient as LinearGradient).colors,
        const [Color(0xFFFFFFFF), Color(0xFFEFF2EB)],
      );

      final iconBadge = AppColors.flatIconBadgeDecoration();
      expect(iconBadge.color, const Color(0xFFEAF2EF));
      expect(iconBadge.border, isNull);
      expect(iconBadge.boxShadow, isNull);

      final form = AppColors.formCardDecoration();
      expect(form.color, const Color(0xFFEAF2EF));
      expect(
        (form.border as Border).top.color,
        const Color(0xFFD5E1DC),
      );
    });
  });

  group('Inline AnimatedSize Expansions', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    testWidgets(
      'ProfileTabScreen expands Logout pill inline without opening AlertDialog',
      (tester) async {
        await tester.pumpWidget(
          const ProviderScope(
            child: MaterialApp(
              home: ProfileTabScreen(partnerName: 'Aryya Test'),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final logoutText = find.text('Log Out');
        await tester.ensureVisible(logoutText);
        expect(find.byIcon(Icons.keyboard_arrow_down_rounded), findsNothing);
        await tester.tap(logoutText);
        await tester.pumpAndSettle();

        expect(find.byType(AlertDialog), findsNothing);
        expect(find.text('Are you sure you want to logout?'), findsOneWidget);
        expect(find.text('Yes Logout'), findsOneWidget);
        expect(find.text('Cancel'), findsOneWidget);

        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(find.text('Are you sure you want to logout?'), findsNothing);
      },
    );

    testWidgets(
      'ServiceAreaScreen expands City Selector inline without bottom sheet',
      (tester) async {
        await tester.pumpWidget(
          const ProviderScope(
            child: MaterialApp(
              home: ServiceAreaScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(AnimatedSize), findsOneWidget);
        await tester.tap(find.byIcon(Icons.keyboard_arrow_down_rounded));
        await tester.pumpAndSettle();

        // Inline list should contain Bangalore & check_circle icon without opening a ModalBottomSheet
        expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
      },
    );

    testWidgets(
      'showLiquidGlassBottomSheet removes bottom viewInsets for children so keyboard never double-pads',
      (tester) async {
        double? observedChildBottomInset;

        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(400, 800),
              viewInsets: EdgeInsets.only(bottom: 320),
            ),
            child: MaterialApp(
              home: Builder(
                builder: (ctx) => Scaffold(
                  body: ElevatedButton(
                    onPressed: () {
                      showLiquidGlassBottomSheet(
                        context: ctx,
                        isScrollControlled: true,
                        builder: (sheetCtx) {
                          observedChildBottomInset =
                              MediaQuery.of(sheetCtx).viewInsets.bottom;
                          return SingleChildScrollView(
                            padding: EdgeInsets.only(
                              left: 20,
                              right: 20,
                              top: 20,
                              bottom:
                                  MediaQuery.of(sheetCtx).viewInsets.bottom +
                                      24,
                            ),
                            child: const Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text('Edit Partner Profile'),
                                SizedBox(height: 180),
                                Text('Save Changes'),
                              ],
                            ),
                          );
                        },
                      );
                    },
                    child: const Text('Open Sheet'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open Sheet'));
        await tester.pumpAndSettle();

        expect(observedChildBottomInset, 0.0);
        expect(find.text('Edit Partner Profile'), findsOneWidget);
        expect(find.text('Save Changes'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
