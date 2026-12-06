import 'dart:async';
import '../../domain/entities/dashboard_data.dart';
import '../../domain/repositories/dashboard_repository.dart';

/// Production-ready mock implementation simulating real-time telemetry updates.
/// When the real backend WebSocket or REST API is configured, swap this repository
/// via Riverpod without altering any UI components.
class MockDashboardRepository implements DashboardRepository {
  DriverDashboardData? _currentData;
  final StreamController<DriverDashboardData> _telemetryStreamController =
      StreamController<DriverDashboardData>.broadcast();

  DriverDashboardData _getOrCreateData({
    required String partnerId,
    String? partnerName,
  }) {
    if (_currentData != null &&
        (partnerName == null || _currentData!.partnerName == partnerName)) {
      return _currentData!;
    }
    _currentData = DriverDashboardData.initial(
      partnerName: (partnerName != null && partnerName.trim().isNotEmpty)
          ? partnerName.trim()
          : 'Nikhil',
    );
    return _currentData!;
  }

  @override
  Future<DriverDashboardData> getDashboardData({
    required String partnerId,
    String? partnerName,
  }) async {
    // Simulate brief network delay
    await Future.delayed(const Duration(milliseconds: 100));
    final data = _getOrCreateData(partnerId: partnerId, partnerName: partnerName);
    return data;
  }

  @override
  Stream<DriverDashboardData> watchDashboardData({
    required String partnerId,
    String? partnerName,
  }) async* {
    final initialData = _getOrCreateData(
      partnerId: partnerId,
      partnerName: partnerName,
    );
    yield initialData;
    yield* _telemetryStreamController.stream;
  }

  @override
  Future<bool> setOnlineStatus({
    required String partnerId,
    required bool isOnline,
  }) async {
    final current = _getOrCreateData(partnerId: partnerId);
    final updated = current.copyWith(isOnline: isOnline);
    _currentData = updated;
    _telemetryStreamController.add(updated);
    return true;
  }

  @override
  Future<DriverDashboardData> refreshDashboard({
    required String partnerId,
  }) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final current = _getOrCreateData(partnerId: partnerId);
    _telemetryStreamController.add(current);
    return current;
  }

  void dispose() {
    _telemetryStreamController.close();
  }
}

