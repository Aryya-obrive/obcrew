import 'booking_models.dart';
import 'earnings_models.dart';

enum TripStatus {
  upcoming,
  completed,
  cancelled;

  String get displayName {
    switch (this) {
      case TripStatus.upcoming:
        return 'Upcoming';
      case TripStatus.completed:
        return 'Completed';
      case TripStatus.cancelled:
        return 'Cancelled';
    }
  }
}

/// Single Trip Entry displayed in My Trips List
class TripItem {
  final String id;
  final String time;
  final String pickup;
  final String drop;
  final String tripType;
  final double fare;
  final TripStatus status;
  final String dateGroup;

  const TripItem({
    required this.id,
    required this.time,
    required this.pickup,
    required this.drop,
    required this.tripType,
    required this.fare,
    required this.status,
    required this.dateGroup,
  });

  String get formattedFare {
    final fixed = fare.toStringAsFixed(2);
    final parts = fixed.split('.');
    final whole = parts[0].replaceAllMapped(
      RegExp(r'(\d+?)(?=(\d\d)+(\d)(?!\d))(\.\d+)?'),
      (Match m) => '${m[1]},',
    );
    return '₹ $whole.${parts[1]}';
  }

  TripItem copyWith({
    String? id,
    String? time,
    String? pickup,
    String? drop,
    String? tripType,
    double? fare,
    TripStatus? status,
    String? dateGroup,
  }) {
    return TripItem(
      id: id ?? this.id,
      time: time ?? this.time,
      pickup: pickup ?? this.pickup,
      drop: drop ?? this.drop,
      tripType: tripType ?? this.tripType,
      fare: fare ?? this.fare,
      status: status ?? this.status,
      dateGroup: dateGroup ?? this.dateGroup,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'time': time,
        'pickup': pickup,
        'drop': drop,
        'tripType': tripType,
        'fare': fare,
        'status': status.name,
        'dateGroup': dateGroup,
      };

  factory TripItem.fromJson(Map<String, dynamic> json) {
    return TripItem(
      id: json['id'] as String? ?? '',
      time: json['time'] as String? ?? '',
      pickup: json['pickup'] as String? ?? '',
      drop: json['drop'] as String? ?? '',
      tripType: json['tripType'] as String? ?? '',
      fare: (json['fare'] as num?)?.toDouble() ?? 0.0,
      status: TripStatus.values.firstWhere(
        (s) => s.name == json['status'],
        orElse: () => TripStatus.completed,
      ),
      dateGroup: json['dateGroup'] as String? ?? '',
    );
  }
}

/// Comprehensive details model for the dedicated Trip Completed Screen
class TripCompletedDetails {
  final String tripId;
  final String? bookingId;
  final String? customerName;
  final String? customerPhone;
  final String? vehicleInfo;
  final String partnerName;
  final double earnedAmount;
  final String pickupLocation;
  final String dropLocation;
  final String timestampText;
  final String rideCategory;
  final double distanceKm;
  final String durationText;
  final double tripFare;
  final double platformFee;
  final String paymentMethod;
  final int milestoneCurrent;
  final int milestoneTarget;
  final bool isMechanicService;
  final double? partsCost;
  final double? laborCost;

  const TripCompletedDetails({
    required this.tripId,
    this.bookingId,
    this.customerName,
    this.customerPhone,
    this.vehicleInfo,
    required this.partnerName,
    required this.earnedAmount,
    required this.pickupLocation,
    required this.dropLocation,
    required this.timestampText,
    required this.rideCategory,
    required this.distanceKm,
    required this.durationText,
    required this.tripFare,
    required this.platformFee,
    required this.paymentMethod,
    this.milestoneCurrent = 15,
    this.milestoneTarget = 20,
    this.isMechanicService = false,
    this.partsCost,
    this.laborCost,
  });

  String get formattedEarnedAmount => _formatRupee(earnedAmount);
  String get formattedTripFare => _formatRupee(tripFare);
  String get formattedPlatformFee => '-₹ ${platformFee.toStringAsFixed(2)}';
  String get formattedDistance => '${distanceKm.toInt()} Km';

  static String _formatRupee(double amount) {
    final fixed = amount.toStringAsFixed(2);
    final parts = fixed.split('.');
    final whole = parts[0].replaceAllMapped(
      RegExp(r'(\d+?)(?=(\d\d)+(\d)(?!\d))(\.\d+)?'),
      (Match m) => '${m[1]},',
    );
    return '₹ $whole.${parts[1]}';
  }

  TripCompletedDetails copyWith({
    String? tripId,
    String? bookingId,
    String? customerName,
    String? customerPhone,
    String? vehicleInfo,
    String? partnerName,
    double? earnedAmount,
    String? pickupLocation,
    String? dropLocation,
    String? timestampText,
    String? rideCategory,
    double? distanceKm,
    String? durationText,
    double? tripFare,
    double? platformFee,
    String? paymentMethod,
    int? milestoneCurrent,
    int? milestoneTarget,
    bool? isMechanicService,
    double? partsCost,
    double? laborCost,
  }) {
    return TripCompletedDetails(
      tripId: tripId ?? this.tripId,
      bookingId: bookingId ?? this.bookingId,
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      vehicleInfo: vehicleInfo ?? this.vehicleInfo,
      partnerName: partnerName ?? this.partnerName,
      earnedAmount: earnedAmount ?? this.earnedAmount,
      pickupLocation: pickupLocation ?? this.pickupLocation,
      dropLocation: dropLocation ?? this.dropLocation,
      timestampText: timestampText ?? this.timestampText,
      rideCategory: rideCategory ?? this.rideCategory,
      distanceKm: distanceKm ?? this.distanceKm,
      durationText: durationText ?? this.durationText,
      tripFare: tripFare ?? this.tripFare,
      platformFee: platformFee ?? this.platformFee,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      milestoneCurrent: milestoneCurrent ?? this.milestoneCurrent,
      milestoneTarget: milestoneTarget ?? this.milestoneTarget,
      isMechanicService: isMechanicService ?? this.isMechanicService,
      partsCost: partsCost ?? this.partsCost,
      laborCost: laborCost ?? this.laborCost,
    );
  }

  /// Resolves receipt & breakdown numbers from the completed booking, pre-completion
  /// snapshot, approved mechanic quote, and wallet ledger history so completed receipts
  /// never display ₹0 when any source already holds the settled or estimated fare.
  factory TripCompletedDetails.resolveFromBooking({
    required BookingItem completed,
    required BookingItem fallback,
    required String partnerName,
    List<WalletEarningItem> walletHistory = const <WalletEarningItem>[],
  }) {
    double? pos(double? v) => (v != null && v > 0) ? v : null;

    final rawQuote = completed.activeQuote ?? fallback.activeQuote;
    final approvedQuote =
        (rawQuote != null && rawQuote.isApproved) ? rawQuote : null;
    final isMechanic =
        completed.serviceType == BookingServiceType.mechanic ||
            fallback.serviceType == BookingServiceType.mechanic;

    WalletEarningItem? matchedWallet;
    for (final item in walletHistory) {
      if (item.matchesBooking(
        id: completed.id,
        code: completed.bookingCode ?? fallback.bookingCode,
        shortId: completed.shortId,
      )) {
        matchedWallet = item;
        break;
      }
    }

    final resolvedCustomer = completed.customer ?? fallback.customer;
    final resolvedVehicle = completed.vehicle ?? fallback.vehicle;
    final totalFare = pos(completed.fare.finalFare) ??
        pos(approvedQuote?.totalQuoteAmount) ??
        pos(completed.fare.estimatedFare) ??
        pos(fallback.fare.finalFare) ??
        pos(fallback.fare.estimatedFare) ??
        pos(matchedWallet?.totalFare) ??
        0.0;
    final earned = pos(completed.fare.crewEarning) ??
        pos(fallback.fare.crewEarning) ??
        pos(matchedWallet?.netEarnings) ??
        (totalFare * 0.85);
    final fee = pos(completed.fare.platformFee) ??
        pos(fallback.fare.platformFee) ??
        pos(matchedWallet?.platformFee) ??
        (totalFare * 0.15);

    final durMins = completed.durationMinutes ?? fallback.durationMinutes;
    final distKm =
        pos(completed.distanceKm) ?? pos(fallback.distanceKm) ?? 0.0;
    final resolvedName = partnerName.trim().isNotEmpty
        ? partnerName.trim()
        : (isMechanic ? 'Mechanic Partner' : 'Crew Partner');

    return TripCompletedDetails(
      tripId: completed.shortId,
      bookingId: completed.id,
      customerName: resolvedCustomer?.fullName,
      customerPhone: resolvedCustomer?.phoneNumber,
      vehicleInfo: resolvedVehicle?.licensePlate != null
          ? '${resolvedVehicle!.displayName} • ${resolvedVehicle.licensePlate}'
          : resolvedVehicle?.displayName,
      partnerName: resolvedName,
      earnedAmount: earned,
      pickupLocation: completed.pickupAddress ?? fallback.displayPickup,
      dropLocation: isMechanic
          ? (resolvedVehicle?.displayName ?? 'On-Site Breakdown Repair')
          : (completed.dropoffAddress ?? fallback.displayDropoff),
      timestampText: 'Just now',
      rideCategory: isMechanic ? 'Mechanic Service' : 'Driver Trip',
      distanceKm: distKm,
      durationText: durMins != null ? '${durMins}m' : 'Completed',
      tripFare: totalFare,
      platformFee: fee,
      paymentMethod: completed.fare.paymentMethod ??
          fallback.fare.paymentMethod ??
          'Wallet Transfer',
      isMechanicService: isMechanic,
      partsCost: approvedQuote?.totalPartsCost,
      laborCost: approvedQuote?.totalLaborCost,
    );
  }

  Map<String, dynamic> toJson() => {
        'tripId': tripId,
        'partnerName': partnerName,
        'earnedAmount': earnedAmount,
        'pickupLocation': pickupLocation,
        'dropLocation': dropLocation,
        'timestampText': timestampText,
        'rideCategory': rideCategory,
        'distanceKm': distanceKm,
        'durationText': durationText,
        'tripFare': tripFare,
        'platformFee': platformFee,
        'paymentMethod': paymentMethod,
        'milestoneCurrent': milestoneCurrent,
        'milestoneTarget': milestoneTarget,
      };

  factory TripCompletedDetails.fromJson(Map<String, dynamic> json) {
    return TripCompletedDetails(
      tripId: json['tripId'] as String? ?? '',
      partnerName: json['partnerName'] as String? ?? 'Partner',
      earnedAmount: (json['earnedAmount'] as num?)?.toDouble() ?? 0.0,
      pickupLocation: json['pickupLocation'] as String? ?? '',
      dropLocation: json['dropLocation'] as String? ?? '',
      timestampText: json['timestampText'] as String? ?? '',
      rideCategory: json['rideCategory'] as String? ?? '',
      distanceKm: (json['distanceKm'] as num?)?.toDouble() ?? 0.0,
      durationText: json['durationText'] as String? ?? '',
      tripFare: (json['tripFare'] as num?)?.toDouble() ?? 0.0,
      platformFee: (json['platformFee'] as num?)?.toDouble() ?? 0.0,
      paymentMethod: json['paymentMethod'] as String? ?? 'Cash',
      milestoneCurrent: (json['milestoneCurrent'] as num?)?.toInt() ?? 0,
      milestoneTarget: (json['milestoneTarget'] as num?)?.toInt() ?? 0,
    );
  }

  factory TripCompletedDetails.initial({String partnerName = 'Partner'}) {
    return TripCompletedDetails(
      tripId: '',
      partnerName: partnerName,
      earnedAmount: 0.0,
      pickupLocation: '',
      dropLocation: '',
      timestampText: '',
      rideCategory: '',
      distanceKm: 0.0,
      durationText: '',
      tripFare: 0.0,
      platformFee: 0.0,
      paymentMethod: 'Cash',
      milestoneCurrent: 0,
      milestoneTarget: 0,
    );
  }
}

/// Aggregate My Trips Telemetry Model
class MyTripsTelemetry {
  final String partnerId;
  final String partnerName;
  final int totalTrips;
  final int completedTrips;
  final int upcomingTrips;
  final int cancelledTrips;
  final String incentiveBannerTitle;
  final String incentiveBannerSubtitle;
  final String dateGroupTitle;
  final List<TripItem> trips;

  const MyTripsTelemetry({
    required this.partnerId,
    required this.partnerName,
    required this.totalTrips,
    required this.completedTrips,
    required this.upcomingTrips,
    required this.cancelledTrips,
    required this.incentiveBannerTitle,
    required this.incentiveBannerSubtitle,
    required this.dateGroupTitle,
    required this.trips,
  });

  MyTripsTelemetry copyWith({
    String? partnerId,
    String? partnerName,
    int? totalTrips,
    int? completedTrips,
    int? upcomingTrips,
    int? cancelledTrips,
    String? incentiveBannerTitle,
    String? incentiveBannerSubtitle,
    String? dateGroupTitle,
    List<TripItem>? trips,
  }) {
    return MyTripsTelemetry(
      partnerId: partnerId ?? this.partnerId,
      partnerName: partnerName ?? this.partnerName,
      totalTrips: totalTrips ?? this.totalTrips,
      completedTrips: completedTrips ?? this.completedTrips,
      upcomingTrips: upcomingTrips ?? this.upcomingTrips,
      cancelledTrips: cancelledTrips ?? this.cancelledTrips,
      incentiveBannerTitle: incentiveBannerTitle ?? this.incentiveBannerTitle,
      incentiveBannerSubtitle: incentiveBannerSubtitle ?? this.incentiveBannerSubtitle,
      dateGroupTitle: dateGroupTitle ?? this.dateGroupTitle,
      trips: trips ?? this.trips,
    );
  }

  Map<String, dynamic> toJson() => {
        'partnerId': partnerId,
        'partnerName': partnerName,
        'totalTrips': totalTrips,
        'completedTrips': completedTrips,
        'upcomingTrips': upcomingTrips,
        'cancelledTrips': cancelledTrips,
        'incentiveBannerTitle': incentiveBannerTitle,
        'incentiveBannerSubtitle': incentiveBannerSubtitle,
        'dateGroupTitle': dateGroupTitle,
        'trips': trips.map((t) => t.toJson()).toList(),
      };

  factory MyTripsTelemetry.fromJson(Map<String, dynamic> json) {
    return MyTripsTelemetry(
      partnerId: json['partnerId'] as String? ?? '',
      partnerName: json['partnerName'] as String? ?? 'Partner',
      totalTrips: (json['totalTrips'] as num?)?.toInt() ?? 0,
      completedTrips: (json['completedTrips'] as num?)?.toInt() ?? 0,
      upcomingTrips: (json['upcomingTrips'] as num?)?.toInt() ?? 0,
      cancelledTrips: (json['cancelledTrips'] as num?)?.toInt() ?? 0,
      incentiveBannerTitle: json['incentiveBannerTitle'] as String? ?? 'Keep going!',
      incentiveBannerSubtitle: json['incentiveBannerSubtitle'] as String? ?? '',
      dateGroupTitle: json['dateGroupTitle'] as String? ?? '',
      trips: (json['trips'] as List<dynamic>?)
              ?.map((item) => TripItem.fromJson(item as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }

  factory MyTripsTelemetry.initial({String partnerName = 'Partner'}) {
    return MyTripsTelemetry(
      partnerId: '',
      partnerName: partnerName,
      totalTrips: 0,
      completedTrips: 0,
      upcomingTrips: 0,
      cancelledTrips: 0,
      incentiveBannerTitle: 'Keep going, $partnerName!',
      incentiveBannerSubtitle: 'Your live trips and earnings update here.',
      dateGroupTitle: '',
      trips: const [],
    );
  }
}

