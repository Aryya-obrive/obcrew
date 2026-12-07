import 'dart:async';
import '../../domain/entities/mechanic_dashboard_data.dart';
import '../../domain/repositories/mechanic_dashboard_repository.dart';

class MockMechanicDashboardRepository implements MechanicDashboardRepository {
  MechanicDashboardData _data = MechanicDashboardData.mock();
  final StreamController<MechanicDashboardData> _controller =
      StreamController<MechanicDashboardData>.broadcast();

  @override
  Future<MechanicDashboardData> getDashboardData({
    required String partnerName,
  }) async {
    _data = _data.copyWith(partnerName: partnerName);
    return _data;
  }

  @override
  Future<void> toggleOnlineStatus({required bool currentStatus}) async {
    _data = _data.copyWith(isOnline: !currentStatus);
    _controller.add(_data);
  }

  @override
  Stream<MechanicDashboardData> watchDashboardData({
    required String partnerName,
  }) {
    _data = _data.copyWith(partnerName: partnerName);
    return _controller.stream;
  }

  void dispose() {
    _controller.close();
  }
}

