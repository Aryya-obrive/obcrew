import '../entities/agency_invite.dart';

/// Contract for Duty Status & Agency Fleet Invitations
abstract class DutyRepository {
  /// Toggles partner online/offline dispatch status (PATCH /crew/duty-status)
  Future<bool> setDutyStatus({required bool isOnline});

  /// Fetches the latest online duty status from backend
  Future<bool> getDutyStatus();

  /// Retrieves list of pending agency invitations (GET /crew/agency-invites)
  Future<List<AgencyInvite>> getAgencyInvites();

  /// Responds to an agency invitation (POST /crew/agency-invites/:id/respond)
  Future<bool> respondToAgencyInvite({
    required String inviteId,
    required bool accept,
  });
}
