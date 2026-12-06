import '../entities/booking_models.dart';

/// Contract for booking lifecycle operations (Phase 3).
/// Covers the state machine: DISPATCHED → ACCEPTED → ARRIVED → IN_PROGRESS → COMPLETED.
abstract class BookingRepository {
  /// Fetches all bookings for the authenticated crew partner.
  /// Results are ordered newest-first per backend contract.
  Future<List<BookingItem>> getMyBookings();

  /// Fetches the full detail of a single booking by its UUID.
  Future<BookingItem> getBookingById(String id);

  /// Atomically accepts a dispatched booking.
  /// Throws [BookingException] with statusCode 409 if already claimed by another crew.
  Future<BookingItem> acceptBooking(String id);

  /// Accepts a mechanic breakdown job with optional ETA (5..90 min).
  /// Calls POST /mechanic/dispatch/:id/accept.
  Future<BookingItem> acceptMechanicJob(String id, {int? estimatedArrivalMinutes});

  /// Marks arrival at the customer pickup/breakdown location.
  /// Transitions: ACCEPTED → ARRIVED.
  Future<BookingItem> arriveAtPickup(String id);

  /// Marks arrival at a mechanic breakdown site.
  /// Calls POST /mechanic/dispatch/:id/arrive.
  Future<BookingItem> arriveMechanicAtSite(String id);

  /// Verifies the customer's verbal 4-digit OTP and starts the job.
  /// Transitions: ARRIVED → IN_PROGRESS.
  /// Throws [BookingException] with statusCode 400 on wrong OTP.
  Future<BookingItem> startBooking(String id, String otp);

  /// Completes the job and records crew earnings (85% of finalFare).
  /// Transitions: IN_PROGRESS → COMPLETED.
  Future<BookingItem> completeBooking(String id);

  /// Cancels an unstarted booking (pre-trip).
  /// Allowed when status is DISPATCHED, ACCEPTED, or ARRIVED.
  Future<BookingItem> cancelBooking(String id, String reason);

  /// Submits post-trip customer feedback (1-5 star rating).
  Future<CrewRatingResult> rateCustomer(String id, {required int score, String? comment});

  /// Submits an incident report or dispute to admin.
  Future<IncidentReportResult> reportIncident(String id, {required String type, required String description});

  /// Fetches details and admin resolution notes for a filed incident (GET /incidents/:id).
  Future<IncidentReportResult> getIncidentById(String incidentId);

  /// Fetches customer intake contact details for an accepted mechanic request.
  /// (GET /mechanic/intake/contact/:bookingId)
  Future<MechanicCustomerContact> getMechanicCustomerContact(String bookingId);

  /// Submits parts and labor repair quotation for customer approval.
  /// (POST /mechanic/quote/:bookingId/submit)
  Future<RepairQuoteResult> submitMechanicQuote(String bookingId, RepairQuoteSubmission submission);

  /// Fetches the repair quotation for a mechanic booking, if one exists.
  /// (GET /mechanic/quote/:bookingId)
  Future<RepairQuoteResult?> getMechanicQuote(String bookingId);
}
