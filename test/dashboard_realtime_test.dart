import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obcrew_app/domain/entities/agency_invite.dart';
import 'package:obcrew_app/domain/entities/dashboard_data.dart';
import 'package:obcrew_app/domain/entities/partner_type.dart';
import 'package:obcrew_app/domain/repositories/duty_repository.dart';
import 'package:obcrew_app/providers/dashboard_provider.dart';
import 'package:obcrew_app/providers/duty_provider.dart';

class _FakeDutyRepository implements DutyRepository {
  bool _online = false;

  @override
  Future<List<AgencyInvite>> getAgencyInvites() async => const [];

  @override
  Future<bool> getDutyStatus() async => _online;

  @override
  Future<bool> respondToAgencyInvite({required String inviteId, required bool accept}) async => true;

  @override
  Future<bool> setDutyStatus({required bool isOnline}) async {
    _online = isOnline;
    return _online;
  }
}

void main() {
  group('Real-Time Dashboard Telemetry Architecture Tests', () {
    late ProviderContainer container;

    setUp(() {
      container = ProviderContainer(
        overrides: [
          dutyRepositoryProvider.overrideWithValue(_FakeDutyRepository()),
        ],
      );
    });

    tearDown(() {
      container.dispose();
    });

    test('Initializes with market-ready telemetry data', () {
      final telemetry = container.read(dashboardProvider);

      expect(telemetry.partnerName, 'Nikhil');
      expect(telemetry.partnerType, PartnerType.driver);
      expect(telemetry.rating, 4.8);
      expect(telemetry.totalLifetimeTrips, 350);
      expect(telemetry.todayEarnings, 2450.00);
      expect(telemetry.formattedTodayEarnings, '₹ 2,450.00');
      expect(telemetry.weekEarnings, 12680.00);
      expect(telemetry.formattedWeekEarnings, '₹ 12,680.00');
      expect(telemetry.milestone.completedTrips, 15);
      expect(telemetry.milestone.targetTrips, 20);
      expect(telemetry.milestone.remainingTrips, 5);
      expect(telemetry.milestone.bonusAmount, 250.0);
      expect(telemetry.overviewMetrics.completedTrips.value, 5);
      expect(telemetry.overviewMetrics.formattedOnlineDuration, '7h 15m');
      expect(telemetry.overviewMetrics.formattedEarnings, '₹2,450');
      expect(telemetry.referralMaxBonus, 1000.0);
    });

    test('Toggles online dispatch availability reactively', () async {
      final notifier = container.read(dashboardProvider.notifier);

      expect(container.read(dashboardProvider).isOnline, false);

      await notifier.toggleOnlineStatus();
      expect(container.read(dashboardProvider).isOnline, true);

      await notifier.toggleOnlineStatus();
      expect(container.read(dashboardProvider).isOnline, false);
    });

    test('Toggles earnings privacy mask state reactively', () {
      expect(container.read(earningsPrivacyProvider), false);

      container.read(earningsPrivacyProvider.notifier).toggle();
      expect(container.read(earningsPrivacyProvider), true);

      container.read(earningsPrivacyProvider.notifier).toggle();
      expect(container.read(earningsPrivacyProvider), false);
    });

    test('Processes real-time trip completion stream updates', () {
      final notifier = container.read(dashboardProvider.notifier);
      final initialToday = container.read(dashboardProvider).todayEarnings;
      final initialWeek = container.read(dashboardProvider).weekEarnings;
      final initialTrips = container.read(dashboardProvider).todayCompletedTrips;
      final initialMilestone = container.read(dashboardProvider).milestone.completedTrips;

      // Real-time trip completed event from WebSocket / live backend
      notifier.onIncomingTripCompleted(tripFare: 450.00);

      final updated = container.read(dashboardProvider);
      expect(updated.todayEarnings, initialToday + 450.00);
      expect(updated.weekEarnings, initialWeek + 450.00);
      expect(updated.todayCompletedTrips, initialTrips + 1);
      expect(updated.milestone.completedTrips, initialMilestone + 1);
      expect(updated.overviewMetrics.completedTrips.value, initialTrips + 1);
      expect(updated.overviewMetrics.earnings.value, initialToday + 450.00);
    });

    test('Serializes to and from JSON for REST and WebSocket payloads', () {
      final original = DriverDashboardData.initial(partnerName: 'Vikram');
      final json = original.toJson();

      final reconstructed = DriverDashboardData.fromJson(json);
      expect(reconstructed.partnerName, 'Vikram');
      expect(reconstructed.todayEarnings, original.todayEarnings);
      expect(reconstructed.weekEarnings, original.weekEarnings);
      expect(reconstructed.milestone.completedTrips, original.milestone.completedTrips);
      expect(reconstructed.overviewMetrics.completedTrips.value, 5);
    });
  });
}

