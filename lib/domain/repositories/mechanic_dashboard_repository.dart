import '../entities/mechanic_dashboard_data.dart';

abstract class MechanicDashboardRepository {
  Future<MechanicDashboardData> getDashboardData({required String partnerName});
  Future<void> toggleOnlineStatus({required bool currentStatus});
  Stream<MechanicDashboardData> watchDashboardData({required String partnerName});
}

