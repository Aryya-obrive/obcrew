import '../entities/dashboard_data.dart';

/// Contract defining real-time and REST dashboard operations for OBCREW partners
abstract class DashboardRepository {
  /// Fetches the latest snapshot of partner telemetry
  Future<DriverDashboardData> getDashboardData({
    required String partnerId,
    String? partnerName,
  });

  /// Real-time stream (WebSockets / Server-Sent Events / Firebase) of live telemetry updates
  Stream<DriverDashboardData> watchDashboardData({
    required String partnerId,
    String? partnerName,
  });

  /// Toggles partner online/offline dispatch status
  Future<bool> setOnlineStatus({
    required String partnerId,
    required bool isOnline,
  });

  /// Triggers a manual telemetry resync from remote server
  Future<DriverDashboardData> refreshDashboard({
    required String partnerId,
  });
}

