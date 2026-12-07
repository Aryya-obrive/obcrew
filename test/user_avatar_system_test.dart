import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:obcrew_app/core/widgets/user_avatar.dart';
import 'package:obcrew_app/data/repositories/mock_profile_repository.dart';
import 'package:obcrew_app/domain/entities/profile_models.dart';
import 'package:obcrew_app/domain/services/image_picker_service.dart';
import 'package:obcrew_app/providers/profile_provider.dart';
import 'package:obcrew_app/screens/home/home_screen.dart';
import 'package:obcrew_app/screens/mechanic/home/mechanic_home_screen.dart';
import 'package:obcrew_app/screens/profile/profile_tab_screen.dart';

class FakeImagePickerService implements ImagePickerService {
  String? nextResult;

  @override
  Future<String?> pickFromCamera() async => nextResult;

  @override
  Future<String?> pickFromGallery() async => nextResult;
}

Widget _buildTestApp({
  Widget? child,
  ImagePickerService? pickerService,
}) {
  return ProviderScope(
    overrides: [
      profileRepositoryProvider.overrideWithValue(MockProfileRepository()),
      if (pickerService != null)
        imagePickerServiceProvider.overrideWithValue(pickerService),
    ],
    child: MaterialApp(
      home: child ?? const ProfileTabScreen(),
    ),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('PartnerProfile Domain Initials & Avatar Tests', () {
    test('Default initial profile has empty avatar and correct initials', () {
      final profile = PartnerProfile.initial(name: 'Nikhil Pathak');
      expect(profile.avatarUrl, isEmpty);
      expect(profile.hasCustomAvatar, isFalse);
      expect(profile.initials, 'NP');
    });

    test('Initials extraction handles multi-word, single-word and empty names', () {
      final multi = PartnerProfile.initial(name: 'Amit Kumar Sharma');
      expect(multi.initials, 'AK');

      final single = PartnerProfile.initial(name: 'Rajesh');
      expect(single.initials, 'RA');

      final oneLetter = PartnerProfile.initial(name: 'R');
      expect(oneLetter.initials, 'R');

      final empty = PartnerProfile.initial(name: '   ');
      expect(empty.initials, 'U');
    });

    test('hasCustomAvatar is true when avatarUrl is provided', () {
      final profile = PartnerProfile.initial(name: 'Nikhil Pathak')
          .copyWith(avatarUrl: '/path/to/custom_avatar.jpg');
      expect(profile.hasCustomAvatar, isTrue);
      expect(profile.avatarUrl, '/path/to/custom_avatar.jpg');
    });
  });

  group('UserAvatar Widget Presentation Tests', () {
    testWidgets('Renders monogram initials on teal gradient when no avatar set',
        (tester) async {
      await tester.pumpWidget(
        _buildTestApp(
          child: const Scaffold(
            body: Center(
              child: UserAvatar(size: 60, name: 'Nikhil Pathak'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(UserAvatar), findsOneWidget);
      expect(find.text('NP'), findsOneWidget);
    });

    testWidgets('Renders camera edit badge when showEditBadge is true',
        (tester) async {
      await tester.pumpWidget(
        _buildTestApp(
          child: const Scaffold(
            body: Center(
              child: UserAvatar(
                size: 74,
                name: 'Nikhil Pathak',
                showEditBadge: true,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.camera_alt_rounded), findsOneWidget);
    });

    testWidgets('Triggers onTap when tapped', (tester) async {
      var tapped = false;
      await tester.pumpWidget(
        _buildTestApp(
          child: Scaffold(
            body: Center(
              child: UserAvatar(
                size: 60,
                name: 'Rajesh Patel',
                onTap: () => tapped = true,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byType(UserAvatar));
      await tester.pumpAndSettle();
      expect(tapped, isTrue);
    });
  });

  group('ProfileTabScreen Photo Selection & Modification Flow', () {
    testWidgets('Tapping avatar opens Change Profile Photo sheet and updates avatar',
        (tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final fakePicker = FakeImagePickerService()
        ..nextResult = 'assets/images/obcrew_main_app_icon.png';

      await tester.pumpWidget(
        _buildTestApp(
          pickerService: fakePicker,
          child: const ProfileTabScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // Find avatar in ProfileTabScreen
      final avatarFinder = find.byType(UserAvatar);
      expect(avatarFinder, findsOneWidget);

      // Tap avatar to open bottom sheet
      await tester.tap(avatarFinder);
      await tester.pumpAndSettle();

      // Verify bottom sheet title and options
      expect(find.text('Change Profile Photo'), findsOneWidget);
      expect(find.text('Take a new photo'), findsOneWidget);
      expect(find.text('Choose from gallery'), findsOneWidget);

      // Tap 'Choose from gallery'
      await tester.tap(find.text('Choose from gallery'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();

      // Verify success snackbar
      expect(find.text('Profile photo updated successfully!'), findsOneWidget);
    });
  });

  group('Dashboards UserAvatar Integration Tests', () {
    testWidgets('Driver HomeScreen renders UserAvatar instead of hardcoded demo image',
        (tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        _buildTestApp(child: const HomeScreen()),
      );
      await tester.pumpAndSettle();

      expect(find.byType(UserAvatar), findsOneWidget);
    });

    testWidgets('Mechanic HomeScreen renders UserAvatar instead of hardcoded demo image',
        (tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        _buildTestApp(child: const MechanicHomeScreen()),
      );
      await tester.pumpAndSettle();

      expect(find.byType(UserAvatar), findsOneWidget);
    });
  });
}
