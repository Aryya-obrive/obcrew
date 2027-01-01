import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../data/repositories/http_booking_repository.dart';
import '../data/services/crew_socket_service.dart';
import '../data/services/job_alert_sound_service.dart';
import '../data/services/quote_persistence_service.dart';
import '../data/services/routing_service.dart';
import '../domain/entities/booking_models.dart';
import '../domain/repositories/booking_repository.dart';
import 'auth_provider.dart';
import 'duty_provider.dart';
import 'earnings_provider.dart';
import 'start_job_banner_provider.dart';

// ── DI: Repository Provider ───────────────────────────────────────────────────

final bookingRepositoryProvider = Provider<BookingRepository>((ref) {
  final authRepo = ref.watch(authRepositoryProvider);
  return HttpBookingRepository(authRepository: authRepo);
});

// ── Active Booking State ──────────────────────────────────────────────────────

/// Tracks the single in-flight booking for the partner (the job currently
/// being worked on). Null means no active job.
class ActiveBookingState {
  final BookingItem? booking;
  final bool isLoading;
  final String? errorMessage;
  final MechanicCustomerContact? customerContact;
  final RepairQuoteResult? activeQuote;
  final Set<String> declinedOfferIds;

  const ActiveBookingState({
    this.booking,
    this.isLoading = false,
    this.errorMessage,
    this.customerContact,
    this.activeQuote,
    this.declinedOfferIds = const <String>{},
  });

  ActiveBookingState copyWith({
    BookingItem? booking,
    bool? isLoading,
    String? errorMessage,
    MechanicCustomerContact? customerContact,
    RepairQuoteResult? activeQuote,
    Set<String>? declinedOfferIds,
    bool clearBooking = false,
    bool clearError = false,
    bool clearContact = false,
    bool clearQuote = false,
  }) {
    return ActiveBookingState(
      booking: clearBooking ? null : (booking ?? this.booking),
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      customerContact:
          clearContact ? null : (customerContact ?? this.customerContact),
      activeQuote: clearQuote ? null : (activeQuote ?? this.activeQuote),
      declinedOfferIds: declinedOfferIds ?? this.declinedOfferIds,
    );
  }
}

/// Notifier that drives the full booking state machine for one live booking.
/// DISPATCHED → ACCEPTED → ARRIVED → IN_PROGRESS → COMPLETED
class ActiveBookingNotifier extends Notifier<ActiveBookingState> {
  static const String _activeBookingPrefPrefix = 'obcrew_active_booking_';
  static const Duration _declineCooldown = Duration(minutes: 3);
  String? _currentUserId;
  Timer? _quotePollTimer;
  final Map<String, DateTime> _declinedOfferExpiry = <String, DateTime>{};

  @override
  ActiveBookingState build() {
    ref.onDispose(_stopQuotePolling);
    final userId = ref.watch(authNotifierProvider.select((s) => s.user?.id));
    if (_currentUserId != userId) {
      _declinedOfferExpiry.clear();
    }
    _currentUserId = userId;
    if (userId == null || userId.isEmpty) {
      _stopQuotePolling();
      return const ActiveBookingState();
    }
    Future.microtask(() => _restorePersistedActiveBooking(userId));
    return const ActiveBookingState();
  }

  void _stopQuotePolling() {
    _quotePollTimer?.cancel();
    _quotePollTimer = null;
  }

  void _syncQuotePolling() {
    final booking = state.booking;
    final quote = state.activeQuote ?? booking?.activeQuote;
    final shouldPoll = booking != null &&
        booking.isActive &&
        booking.serviceType == BookingServiceType.mechanic &&
        quote != null &&
        quote.isPendingApproval;

    if (!shouldPoll) {
      _stopQuotePolling();
      return;
    }

    if (_quotePollTimer?.isActive == true) return;
    _quotePollTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      final current = state.booking;
      final currentQuote = state.activeQuote ?? current?.activeQuote;
      if (!ref.mounted ||
          current == null ||
          !current.isActive ||
          currentQuote == null ||
          !currentQuote.isPendingApproval) {
        _stopQuotePolling();
        return;
      }
      refreshActiveQuoteStatus(current.id);
    });
  }

  Future<void> _persistActiveBooking(BookingItem? booking) async {
    final userId = _currentUserId;
    if (userId == null || userId.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = '$_activeBookingPrefPrefix$userId';
      final shouldPersist = booking != null &&
          (booking.status == BookingStatus.accepted ||
              booking.status == BookingStatus.arrived ||
              booking.status == BookingStatus.inProgress);
      if (shouldPersist) {
        await prefs.setString(key, jsonEncode(booking.toJson()));
      } else {
        await prefs.remove(key);
      }
    } catch (_) {}
  }

  Future<void> _restorePersistedActiveBooking(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!ref.mounted) return;
      final raw = prefs.getString('$_activeBookingPrefPrefix$userId');
      if (raw == null || raw.isEmpty) return;

      final map = jsonDecode(raw) as Map<String, dynamic>;
      final restored = BookingItem.fromJson(map);
      if (restored.id.isEmpty) return;

      if (state.booking == null) {
        state = ActiveBookingState(
          booking: restored,
          activeQuote: restored.activeQuote,
        );
        _syncQuotePolling();
      }

      // Verify latest status with backend without clearing on transient network errors
      try {
        final fresh = await ref
            .read(bookingRepositoryProvider)
            .getBookingById(restored.id);
        if (!ref.mounted || _currentUserId != userId) return;
        if (fresh.status == BookingStatus.completed ||
            fresh.status == BookingStatus.cancelled) {
          dismiss();
        } else if (fresh.isActive) {
          final quote = fresh.activeQuote ??
              await ref
                  .read(bookingRepositoryProvider)
                  .getMechanicQuote(fresh.id) ??
              restored.activeQuote;
          if (!ref.mounted || _currentUserId != userId) return;
          if (quote != null) {
            await QuotePersistenceService.saveQuote(fresh.id, quote);
          }
          final merged = fresh.copyWith(activeQuote: quote);
          state = ActiveBookingState(booking: merged, activeQuote: quote);
          await _persistActiveBooking(merged);
          _syncQuotePolling();
        }
      } catch (_) {}
    } catch (_) {}
  }

  /// Sets a dispatched booking as the current active booking (from the job list).
  void setDispatched(BookingItem booking) {
    // Retain existing activeQuote from persistent cache or active state
    final cachedQuote = QuotePersistenceService.getQuoteSync(booking.id) ??
        ((state.booking?.id == booking.id) ? state.activeQuote : null);
    final resolvedQuote = booking.activeQuote ?? cachedQuote;
    final resolved = booking.copyWith(activeQuote: resolvedQuote);
    state = ActiveBookingState(
      booking: resolved,
      activeQuote: resolvedQuote,
      customerContact: (state.booking?.id == booking.id) ? state.customerContact : null,
    );
    _persistActiveBooking(resolved);
    _syncQuotePolling();
    if (resolvedQuote != null && resolvedQuote.isPendingApproval) {
      refreshActiveQuoteStatus(booking.id);
    }
  }

  /// Polls `GET /mechanic/quote/:bookingId` (and `GET /bookings/:id` fallback)
  /// to sync customer APPROVED / REJECTED quote responses.
  Future<void> refreshActiveQuoteStatus(String bookingId) async {
    final current = state.booking;
    if (current == null || current.id != bookingId) return;
    final repo = ref.read(bookingRepositoryProvider);
    try {
      RepairQuoteResult? latestQuote = await repo.getMechanicQuote(bookingId);
      BookingItem? freshBooking;
      try {
        freshBooking = await repo.getBookingById(bookingId);
        latestQuote ??= freshBooking.activeQuote;
      } catch (_) {}

      if (!ref.mounted || state.booking?.id != bookingId) return;

      final mergedQuote = latestQuote ?? state.activeQuote ?? current.activeQuote;
      if (mergedQuote != null) {
        await QuotePersistenceService.saveQuote(bookingId, mergedQuote);
      }
      final updatedBooking =
          (freshBooking ?? current).copyWith(activeQuote: mergedQuote);
      state = state.copyWith(
        booking: updatedBooking,
        activeQuote: mergedQuote,
      );
      await _persistActiveBooking(updatedBooking);
      _syncQuotePolling();
    } catch (_) {}
  }

  /// Immediately applies a `notification:alert` (Socket.IO or FCM) quote status
  /// update (`APPROVED` / `REJECTED`) and syncs full quote details.
  void handleQuoteStatusAlert(QuoteStatusAlert alert) {
    final current = state.booking;
    if (current == null) return;
    final matches = current.id == alert.bookingId ||
        current.bookingCode == alert.bookingId ||
        current.shortId == alert.bookingId;
    if (!matches) return;

    final baseQuote = state.activeQuote ??
        current.activeQuote ??
        QuotePersistenceService.getQuoteSync(current.id) ??
        RepairQuoteResult(
          success: true,
          quoteId: alert.quoteId,
          totalPartsCost: 0.0,
          totalLaborCost: 0.0,
          totalQuoteAmount: 0.0,
          status: alert.status,
          itemCount: 0,
        );

    final updatedQuote = baseQuote.copyWith(
      quoteId: alert.quoteId ?? baseQuote.quoteId,
      status: alert.status,
      rejectionReason: alert.rejectionReason,
    );
    QuotePersistenceService.saveQuote(current.id, updatedQuote);
    final updatedBooking = current.copyWith(activeQuote: updatedQuote);
    state = state.copyWith(
      booking: updatedBooking,
      activeQuote: updatedQuote,
    );
    _persistActiveBooking(updatedBooking);
    _syncQuotePolling();
    refreshActiveQuoteStatus(current.id);
  }

  Set<String> _activeDeclinedIds() {
    final now = DateTime.now();
    _declinedOfferExpiry.removeWhere((_, expiresAt) => !now.isBefore(expiresAt));
    return Set<String>.unmodifiable(_declinedOfferExpiry.keys);
  }

  /// Returns `true` if the partner recently declined this booking offer.
  bool isDeclined(String bookingId) =>
      _activeDeclinedIds().contains(bookingId);

  /// Handles an incoming `NEW_JOB_OFFER` pushed over Socket.IO.
  /// Does not replace an already-active accepted/arrived/in-progress trip.
  void receiveJobOffer(BookingItem offer) {
    if (isDeclined(offer.id)) return;
    final current = state.booking;
    // Guard: only block if the driver already has an accepted/arrived/in-progress trip.
    // Do NOT block if current is null, completed, cancelled, or another pending/dispatched offer.
    if (current != null &&
        (current.status == BookingStatus.accepted ||
            current.status == BookingStatus.arrived ||
            current.status == BookingStatus.inProgress)) {
      return;
    }
    if (current?.id == offer.id) return;

    state = ActiveBookingState(
      booking: offer,
      declinedOfferIds: _activeDeclinedIds(),
    );
    unawaited(JobAlertSoundService.playNewJobAlert());

    // Enrich missing coordinates/customer details from GET /bookings/:id,
    // with fallback to getMyBookings() and Google Geocoding if coordinates are missing.
    _enrichOffer(offer);
  }

  Future<void> _enrichOffer(BookingItem offer) async {
    BookingItem? resolved;
    final repo = ref.read(bookingRepositoryProvider);

    // Start geocoding pickupAddress in parallel if coordinates are missing,
    // so the map can show the pickup pin immediately even if GET /bookings/:id is slow or 403.
    final Future<(double, double)?>? parallelPickupGeocode =
        (offer.pickupLat == null || offer.pickupLng == null) &&
                (offer.pickupAddress?.isNotEmpty ?? false)
            ? _geocodeAddress(offer.pickupAddress!)
            : null;

    try {
      resolved = await repo.getBookingById(offer.id);
      debugPrint(
        '[OBCrew Booking] Enriched ${offer.id}: '
        'pickup=(${resolved.pickupLat},${resolved.pickupLng}) '
        'dropoff=(${resolved.dropoffLat},${resolved.dropoffLng}) '
        'dropoffAddr=${resolved.dropoffAddress}',
      );
    } catch (e) {
      debugPrint('[OBCrew Booking] getBookingById(${offer.id}) failed: $e');
      try {
        final list = await repo.getMyBookings();
        for (final item in list) {
          if (item.id == offer.id) {
            resolved = item;
            break;
          }
        }
      } catch (e2) {
        debugPrint('[OBCrew Booking] getMyBookings fallback failed: $e2');
      }
    }

    var candidate = resolved ?? offer;

    // Geocode any still-missing pickup or dropoff coordinates in parallel
    final needsPickup = (candidate.pickupLat == null || candidate.pickupLng == null) &&
        (candidate.pickupAddress?.isNotEmpty ?? false);
    final needsDropoff = (candidate.dropoffLat == null || candidate.dropoffLng == null) &&
        (candidate.dropoffAddress?.isNotEmpty ?? false);

    if (needsPickup || needsDropoff) {
      final pickupFuture = needsPickup
          ? (parallelPickupGeocode ?? _geocodeAddress(candidate.pickupAddress!))
          : Future<(double, double)?>.value(null);
      final dropoffFuture = needsDropoff
          ? _geocodeAddress(candidate.dropoffAddress!)
          : Future<(double, double)?>.value(null);

      final results = await Future.wait([pickupFuture, dropoffFuture]);
      final pickupCoords = results[0];
      final dropoffCoords = results[1];

      if (pickupCoords != null || dropoffCoords != null) {
        candidate = candidate.copyWith(
          pickupLat: pickupCoords?.$1,
          pickupLng: pickupCoords?.$2,
          dropoffLat: dropoffCoords?.$1,
          dropoffLng: dropoffCoords?.$2,
        );
      }
    }

    // Populate missing distanceKm / durationMinutes (common on Mechanic jobs
    // which have pickup coordinates but no dropoff) from partner GPS -> pickup.
    if ((candidate.distanceKm == null || candidate.durationMinutes == null) &&
        candidate.pickupLat != null &&
        candidate.pickupLng != null) {
      final metrics = await _resolveRouteMetrics(candidate);
      if (metrics != null) {
        candidate = candidate.copyWith(
          distanceKm: candidate.distanceKm ?? metrics.$1,
          durationMinutes: candidate.durationMinutes ?? metrics.$2,
        );
      }
    }

    // Only apply if this offer is still the active one awaiting acceptance
    if (state.booking?.id == offer.id && state.booking!.canAccept) {
      state = ActiveBookingState(
        booking: candidate.canAccept
            ? candidate
            : candidate.copyWith(status: BookingStatus.dispatched),
      );
    }
  }

  Future<(double, double)?> _geocodeAddress(String address) async {
    try {
      if (!dotenv.isInitialized) return null;
      final apiKey = dotenv.maybeGet('MAPS_API_KEY') ?? '';
      if (apiKey.isEmpty) return null;

      final uri = Uri.https('maps.googleapis.com', '/maps/api/geocode/json', {
        'address': address,
        'key': apiKey,
      });
      final resp = await http.get(uri).timeout(const Duration(seconds: 8));
      if (resp.statusCode != 200) return null;

      final body = jsonDecode(resp.body) as Map<String, dynamic>;
      final results = body['results'] as List<dynamic>?;
      if (results == null || results.isEmpty) return null;

      final location =
          (results.first as Map<String, dynamic>)['geometry']?['location'];
      if (location is Map<String, dynamic>) {
        final lat = (location['lat'] as num?)?.toDouble();
        final lng = (location['lng'] as num?)?.toDouble();
        if (lat != null && lng != null) return (lat, lng);
      }
    } catch (e) {
      debugPrint('[OBCrew Booking] Geocode failed for "$address": $e');
    }
    return null;
  }

  Future<(double, int)?> _resolveRouteMetrics(BookingItem item) async {
    final destLat = item.pickupLat;
    final destLng = item.pickupLng;
    if (destLat == null || destLng == null) return null;

    LatLng? origin;
    LatLng? destination;

    if (item.dropoffLat != null && item.dropoffLng != null) {
      origin = LatLng(destLat, destLng);
      destination = LatLng(item.dropoffLat!, item.dropoffLng!);
    } else {
      destination = LatLng(destLat, destLng);
      try {
        final pos = await Geolocator.getLastKnownPosition() ??
            await Geolocator.getCurrentPosition(
              locationSettings: const LocationSettings(
                accuracy: LocationAccuracy.medium,
              ),
            ).timeout(const Duration(seconds: 3));
        origin = LatLng(pos.latitude, pos.longitude);
      } catch (_) {}
    }

    if (origin == null) return null;

    try {
      final route = await RoutingService().fetchDirections(
        origin: origin,
        destination: destination,
      );
      if (route != null && route.distanceKm > 0) {
        return (route.distanceKm, route.durationMinutes);
      }
    } catch (_) {}

    final meters = Geolocator.distanceBetween(
      origin.latitude,
      origin.longitude,
      destination.latitude,
      destination.longitude,
    );
    if (meters <= 0) return null;
    final approxRoadKm = (meters / 1000.0) * 1.25;
    final etaMins = ((approxRoadKm / 25.0) * 60.0).round().clamp(3, 90);
    return (approxRoadKm, etaMins);
  }

  /// Clears the active booking after completion / dismissal.
  void dismiss() {
    _stopQuotePolling();
    state = ActiveBookingState(declinedOfferIds: _activeDeclinedIds());
    _persistActiveBooking(null);
  }

  /// Declines a dispatched offer locally with a cooldown so polling does not
  /// resurrect it immediately while still allowing any other incoming job.
  void declineOffer(String bookingId) {
    final trimmed = bookingId.trim();
    if (trimmed.isNotEmpty) {
      _declinedOfferExpiry[trimmed] = DateTime.now().add(_declineCooldown);
    }
    dismiss();
  }

  /// Immediately clears [state] when a completed job has already been handed off
  /// to `TripCompletedScreen`.
  void clearCompletedIfBooking(String bookingId) {
    final current = state.booking;
    if (current != null && current.id == bookingId && current.isCompleted) {
      dismiss();
    }
  }

  /// Accepts the dispatched booking: DISPATCHED → ACCEPTED.
  /// Routes MECHANIC bookings to POST /mechanic/dispatch/:id/accept.
  Future<bool> accept(String bookingId, {int? estimatedArrivalMinutes}) async {
    final isMechanic = state.booking?.serviceType == BookingServiceType.mechanic;
    return _performAction(
      bookingId,
      (repo) => isMechanic
          ? repo.acceptMechanicJob(
              bookingId,
              estimatedArrivalMinutes: estimatedArrivalMinutes,
            )
          : repo.acceptBooking(bookingId),
      'accept',
    );
  }

  /// Marks the partner arrived at the pickup/breakdown location: ACCEPTED → ARRIVED.
  /// Routes MECHANIC bookings to POST /mechanic/dispatch/:id/arrive.
  Future<bool> arrive(String bookingId) async {
    final isMechanic = state.booking?.serviceType == BookingServiceType.mechanic;
    return _performAction(
      bookingId,
      (repo) => isMechanic
          ? repo.arriveMechanicAtSite(bookingId)
          : repo.arriveAtPickup(bookingId),
      'arrive',
    );
  }

  /// Verifies the customer's 4-digit OTP and starts the job: ARRIVED → IN_PROGRESS.
  Future<bool> startWithOtp(String bookingId, String otp) async {
    return _performAction(
      bookingId,
      (repo) => repo.startBooking(bookingId, otp),
      'start',
    );
  }

  /// Completes the job and credits crew earnings: IN_PROGRESS → COMPLETED.
  Future<bool> complete(String bookingId) async {
    return _performAction(
      bookingId,
      (repo) => repo.completeBooking(bookingId),
      'complete',
    );
  }

  /// Cancels an unstarted booking (pre-trip): PENDING/DISPATCHED/ACCEPTED/ARRIVED → CANCELLED.
  Future<bool> cancel(String bookingId, String reason) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final repo = ref.read(bookingRepositoryProvider);
    try {
      await repo.cancelBooking(bookingId, reason);
      state = ActiveBookingState(declinedOfferIds: _activeDeclinedIds());
      _persistActiveBooking(null);
      ref.read(myBookingsProvider.notifier).refresh();
      return true;
    } on BookingException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Unexpected error cancelling booking: $e',
      );
      return false;
    }
  }

  /// Submits post-trip customer feedback (1-5 star rating).
  Future<CrewRatingResult?> rateCustomer(
    String bookingId, {
    required int score,
    String? comment,
  }) async {
    final repo = ref.read(bookingRepositoryProvider);
    try {
      return await repo.rateCustomer(
        bookingId,
        score: score,
        comment: comment,
      );
    } catch (_) {
      rethrow;
    }
  }

  /// Submits an incident report or dispute to admin.
  Future<IncidentReportResult?> reportIncident(
    String bookingId, {
    required String type,
    required String description,
  }) async {
    final repo = ref.read(bookingRepositoryProvider);
    try {
      return await repo.reportIncident(
        bookingId,
        type: type,
        description: description,
      );
    } catch (_) {
      rethrow;
    }
  }

  /// Fetches details and adminNotes for a filed incident (GET /incidents/:id).
  Future<IncidentReportResult?> fetchIncidentDetails(String incidentId) async {
    final repo = ref.read(bookingRepositoryProvider);
    try {
      return await repo.getIncidentById(incidentId);
    } catch (_) {
      rethrow;
    }
  }

  /// Fetches customer intake contact details for an accepted mechanic request.
  Future<MechanicCustomerContact?> fetchCustomerContact(String bookingId) async {
    final repo = ref.read(bookingRepositoryProvider);
    try {
      final contact = await repo.getMechanicCustomerContact(bookingId);
      state = state.copyWith(customerContact: contact);
      return contact;
    } on BookingException catch (e) {
      state = state.copyWith(errorMessage: e.message);
      return null;
    } catch (e) {
      state = state.copyWith(errorMessage: 'Failed to fetch contact: $e');
      return null;
    }
  }

  /// Submits parts and labor repair quotation for customer approval.
  Future<RepairQuoteResult?> submitQuote(
    String bookingId,
    RepairQuoteSubmission submission,
  ) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final repo = ref.read(bookingRepositoryProvider);
    try {
      final result = await repo.submitMechanicQuote(bookingId, submission);
      await QuotePersistenceService.saveQuote(bookingId, result);
      final updatedBooking = state.booking?.copyWith(activeQuote: result);
      state = state.copyWith(
        isLoading: false,
        activeQuote: result,
        booking: updatedBooking,
      );
      await _persistActiveBooking(updatedBooking);
      _syncQuotePolling();
      return result;
    } on BookingException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return null;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Unexpected error submitting quote: $e',
      );
      return null;
    }
  }

  BookingItem _mergeWithPreviousBooking(
    BookingItem? previous,
    BookingItem updated,
    RepairQuoteResult? preservedQuote,
  ) {
    if (previous == null || previous.id != updated.id) {
      return updated.copyWith(activeQuote: preservedQuote);
    }

    double? pickPositive(double? primary, double? fallback) {
      if (primary != null && primary > 0) return primary;
      if (fallback != null && fallback > 0) return fallback;
      return primary ?? fallback;
    }

    final mergedFare = BookingFare(
      estimatedFare:
          pickPositive(updated.fare.estimatedFare, previous.fare.estimatedFare),
      finalFare: pickPositive(updated.fare.finalFare, previous.fare.finalFare),
      crewEarning:
          pickPositive(updated.fare.crewEarning, previous.fare.crewEarning),
      platformFee:
          pickPositive(updated.fare.platformFee, previous.fare.platformFee),
      paymentMethod: updated.fare.paymentMethod ?? previous.fare.paymentMethod,
    );

    return updated.copyWith(
      bookingCode: (updated.bookingCode?.isNotEmpty ?? false)
          ? updated.bookingCode
          : previous.bookingCode,
      pickupAddress: (updated.pickupAddress?.isNotEmpty ?? false)
          ? updated.pickupAddress
          : previous.pickupAddress,
      pickupLat: updated.pickupLat ?? previous.pickupLat,
      pickupLng: updated.pickupLng ?? previous.pickupLng,
      dropoffAddress: (updated.dropoffAddress?.isNotEmpty ?? false)
          ? updated.dropoffAddress
          : previous.dropoffAddress,
      dropoffLat: updated.dropoffLat ?? previous.dropoffLat,
      dropoffLng: updated.dropoffLng ?? previous.dropoffLng,
      distanceKm: pickPositive(updated.distanceKm, previous.distanceKm),
      durationMinutes: (updated.durationMinutes != null &&
              updated.durationMinutes! > 0)
          ? updated.durationMinutes
          : previous.durationMinutes,
      customer: updated.customer ?? previous.customer,
      vehicle: updated.vehicle ?? previous.vehicle,
      fare: mergedFare,
      activeQuote: preservedQuote,
    );
  }

  Future<bool> _performAction(
    String bookingId,
    Future<BookingItem> Function(BookingRepository) action,
    String actionName,
  ) async {
    final previousBooking = state.booking;
    state = state.copyWith(isLoading: true, clearError: true);
    final repo = ref.read(bookingRepositoryProvider);
    try {
      final updated = await action(repo);
      final preservedQuote = updated.activeQuote ??
          (state.booking?.id == updated.id ? state.activeQuote : null);
      final merged = _mergeWithPreviousBooking(
        previousBooking,
        updated,
        preservedQuote,
      );
      state = ActiveBookingState(
        booking: merged,
        activeQuote: preservedQuote,
        customerContact: state.customerContact,
        declinedOfferIds: _activeDeclinedIds(),
        isLoading: false,
      );
      _persistActiveBooking(merged);
      _syncQuotePolling();

      if (actionName == 'start' &&
          merged.status == BookingStatus.inProgress) {
        ref.read(startJobBannerProvider.notifier).triggerForBooking(merged);
      }

      // After completion, refresh duty/history/wallet then clear state quickly
      // so sockets & polling accept the next job offer immediately.
      if (updated.status == BookingStatus.completed) {
        if (preservedQuote != null) {
          await QuotePersistenceService.saveQuote(updated.id, preservedQuote);
        }
        ref.read(myBookingsProvider.notifier).refresh();
        ref.read(earningsProvider.notifier).refresh();
        ref.read(dutyStateProvider.notifier).fetchDutyStatus();
        // Brief fallback cleanup in case the UI didn't call clearCompletedIfBooking.
        Future.delayed(const Duration(seconds: 1), () {
          if (ref.mounted) {
            clearCompletedIfBooking(updated.id);
          }
        });
      }
      return true;
    } on BookingException catch (e) {
      // If another partner claimed this booking first (409 Conflict), clear the
      // stale offer immediately so this partner returns to idle for the next job.
      final shouldClearClaimedOffer =
          actionName == 'accept' && e.statusCode == 409;
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.message,
        clearBooking: shouldClearClaimedOffer,
      );
      return false;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Unexpected error during $actionName: $e',
      );
      return false;
    }
  }
}

final activeBookingProvider =
    NotifierProvider<ActiveBookingNotifier, ActiveBookingState>(
  ActiveBookingNotifier.new,
);

// ── My Bookings History State ─────────────────────────────────────────────────

/// State for the booking history / assigned jobs list from GET /bookings/my
class MyBookingsState {
  final List<BookingItem> bookings;
  final bool isLoading;
  final String? errorMessage;

  const MyBookingsState({
    this.bookings = const [],
    this.isLoading = false,
    this.errorMessage,
  });

  MyBookingsState copyWith({
    List<BookingItem>? bookings,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return MyBookingsState(
      bookings: bookings ?? this.bookings,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  /// Returns bookings that require action (not yet completed/cancelled)
  List<BookingItem> get activeBookings =>
      bookings.where((b) => b.isActive).toList();

  /// Returns completed bookings sorted newest first
  List<BookingItem> get completedBookings =>
      bookings.where((b) => b.isCompleted).toList();

  /// Returns dispatched / pending bookings waiting for acceptance
  List<BookingItem> get pendingBookings => bookings
      .where((b) =>
          b.status == BookingStatus.dispatched ||
          b.status == BookingStatus.pending)
      .toList();
}

/// Notifier for the partner's full booking history (GET /bookings/my).
/// Fetches on mount and exposes a manual refresh.
class MyBookingsNotifier extends Notifier<MyBookingsState> {
  @override
  MyBookingsState build() {
    final userId = ref.watch(authNotifierProvider.select((s) => s.user?.id));
    if (userId == null || userId.isEmpty) {
      return const MyBookingsState();
    }
    Future.microtask(() => _load());
    return const MyBookingsState(isLoading: true);
  }

  Future<void> _load() async {
    final repo = ref.read(bookingRepositoryProvider);
    try {
      final bookings = await repo.getMyBookings();
      final hydrated = <BookingItem>[];
      for (final b in bookings) {
        final quote = b.activeQuote ?? await QuotePersistenceService.getQuote(b.id);
        hydrated.add(b.copyWith(activeQuote: quote));
      }
      state = MyBookingsState(bookings: hydrated, isLoading: false);

      // Hydrate top 5 completed mechanic bookings from live server endpoints
      // (ensures identical pricing across devices without relying on local cache).
      unawaited(_hydrateCompletedMechanicDetails(repo, hydrated));

      // Auto-promote the most recent active/dispatched booking to activeBookingProvider
      // while skipping offers the partner already declined during this cooldown window.
      final activeNotifier = ref.read(activeBookingProvider.notifier);
      final actionable = hydrated
          .where(
            (b) => b.isActive && !(b.canAccept && activeNotifier.isDeclined(b.id)),
          )
          .toList();
      if (actionable.isNotEmpty) {
        final top = actionable.first;
        activeNotifier.setDispatched(top);
      } else {
        // Do not blindly dismiss an active accepted/arrived/in-progress trip if
        // GET /bookings/my omits it. Verify its actual status via GET /bookings/:id.
        final currentBooking = ref.read(activeBookingProvider).booking;
        if (currentBooking != null && !currentBooking.canAccept) {
          try {
            final verified = await repo.getBookingById(currentBooking.id);
            if (verified.status == BookingStatus.completed ||
                verified.status == BookingStatus.cancelled) {
              ref.read(activeBookingProvider.notifier).dismiss();
            } else if (verified.isActive) {
              ref.read(activeBookingProvider.notifier).setDispatched(verified);
            }
          } catch (_) {
            // Keep the active booking intact on transient network errors
          }
        }
      }
    } on BookingException catch (e) {
      state = MyBookingsState(isLoading: false, errorMessage: e.message);
    } catch (e) {
      state = MyBookingsState(
        isLoading: false,
        errorMessage: 'Failed to load bookings: $e',
      );
    }
  }

  Future<void> _hydrateCompletedMechanicDetails(
    BookingRepository repo,
    List<BookingItem> currentList,
  ) async {
    final targets = currentList
        .where((b) =>
            b.isCompleted &&
            b.serviceType == BookingServiceType.mechanic &&
            (b.fare.finalFare == null ||
                b.fare.finalFare == b.fare.estimatedFare ||
                b.activeQuote == null ||
                b.activeQuote!.isPendingApproval))
        .take(5)
        .toList();
    if (targets.isEmpty) return;

    final updatedById = <String, BookingItem>{};
    await Future.wait(targets.map((b) async {
      try {
        BookingItem? freshBooking;
        RepairQuoteResult? freshQuote;
        await Future.wait([
          repo.getBookingById(b.id).then((v) {
            freshBooking = v;
          }).catchError((_) {}),
          repo.getMechanicQuote(b.id).then((q) {
            freshQuote = q;
          }).catchError((_) {}),
        ]);
        final mergedQuote = freshQuote ?? freshBooking?.activeQuote ?? b.activeQuote;
        if (mergedQuote != null) {
          await QuotePersistenceService.saveQuote(b.id, mergedQuote);
        }
        final merged = (freshBooking ?? b).copyWith(activeQuote: mergedQuote);
        updatedById[b.id] = merged;
        debugPrint(
          '[OBCrew MechanicPricing] id=${b.id} finalFare=${merged.fare.finalFare} '
          'estFare=${merged.fare.estimatedFare} quoteStatus=${mergedQuote?.status} '
          'quoteTotal=${mergedQuote?.totalQuoteAmount}',
        );
      } catch (_) {}
    }));

    if (updatedById.isEmpty || !ref.mounted) return;
    final nextList = state.bookings
        .map((b) => updatedById[b.id] ?? b)
        .toList();
    state = state.copyWith(bookings: nextList);
  }

  Future<void> refresh() async {
    state = state.copyWith(isLoading: true, clearError: true);
    await _load();
  }
}

final myBookingsProvider =
    NotifierProvider<MyBookingsNotifier, MyBookingsState>(
  MyBookingsNotifier.new,
);
