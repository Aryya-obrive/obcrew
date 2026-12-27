import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obcrew_app/core/theme/app_colors.dart';
import 'package:obcrew_app/core/widgets/liquid_glass_bottom_sheet.dart';
import 'package:obcrew_app/core/widgets/obcrew_bottom_nav.dart';
import 'package:obcrew_app/domain/entities/partner_type.dart';

void main() {
  tearDown(() {
    obcrewNavMorphProgress.value = 0.0;
  });

  testWidgets(
    'ObcrewBottomNav uses black for inactive tabs and brandContrast for active tab',
    (tester) async {
      var tappedIndex = -1;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            extendBody: true,
            body: const SizedBox.expand(),
            bottomNavigationBar: ObcrewBottomNav(
              currentIndex: 0,
              partnerType: PartnerType.driver,
              onTap: (i) => tappedIndex = i,
            ),
          ),
        ),
      );

      // Selected tab ("Home") renders in AppColors.brandContrast
      final homeIcon = tester.widget<Icon>(find.byIcon(Icons.home_rounded));
      expect(homeIcon.color, AppColors.brandContrast);
      expect(homeIcon.size, 22);

      final homeText = tester.widget<Text>(find.text('Home'));
      final homeStyle = DefaultTextStyle.of(
        tester.element(find.text('Home')),
      ).style;
      expect(homeText.data, 'Home');
      expect(homeStyle.color, AppColors.brandContrast);
      expect(homeStyle.fontSize, 10);
      expect(homeStyle.fontWeight, FontWeight.w700);

      // Inactive tab ("Jobs") renders in solid Colors.black
      final jobsIcon = tester.widget<Icon>(
        find.byIcon(Icons.work_outline_rounded),
      );
      expect(jobsIcon.color, Colors.black);
      expect(jobsIcon.size, 22);

      final jobsStyle = DefaultTextStyle.of(
        tester.element(find.text('Jobs')),
      ).style;
      expect(jobsStyle.color, Colors.black);
      expect(jobsStyle.fontSize, 10);
      expect(jobsStyle.fontWeight, FontWeight.w600);

      // Tapping an inactive tab fires onTap
      await tester.tap(find.text('Profile'));
      await tester.pump();
      expect(tappedIndex, 4);

      // Fades out & disables pointer events when obcrewNavMorphProgress rises
      obcrewNavMorphProgress.value = 0.5;
      await tester.pump();
      final opacityWidget = tester.widget<Opacity>(find.byType(Opacity));
      expect(opacityWidget.opacity, 0.0);
    },
  );

  testWidgets(
    'ObcrewBottomNav switches to Mechanic labels cleanly',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            extendBody: true,
            body: const SizedBox.expand(),
            bottomNavigationBar: ObcrewBottomNav(
              currentIndex: 2,
              partnerType: PartnerType.mechanic,
              onTap: (_) {},
            ),
          ),
        ),
      );

      expect(find.text('Billing'), findsOneWidget);
      expect(find.text('My Trips'), findsNothing);
      final billingIcon = tester.widget<Icon>(
        find.byIcon(Icons.receipt_long_rounded),
      );
      expect(billingIcon.color, AppColors.brandContrast);
    },
  );
}
