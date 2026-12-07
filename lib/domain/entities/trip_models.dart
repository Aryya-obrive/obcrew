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
      id: json['id'] as String? ?? 'TRIP-0000',
      time: json['time'] as String? ?? '10:30 AM',
      pickup: json['pickup'] as String? ?? 'S.G. Highway, Ahmedabad',
      drop: json['drop'] as String? ?? 'Vadodara Station',
      tripType: json['tripType'] as String? ?? 'One Way - Sedan',
      fare: (json['fare'] as num?)?.toDouble() ?? 1250.0,
      status: TripStatus.values.firstWhere(
        (s) => s.name == json['status'],
        orElse: () => TripStatus.completed,
      ),
      dateGroup: json['dateGroup'] as String? ?? 'Today, 16 May 2026',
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
  }) {
    return TripCompletedDetails(
      tripId: tripId ?? this.tripId,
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
      tripId: json['tripId'] as String? ?? 'OBCREW264',
      partnerName: json['partnerName'] as String? ?? 'Nikhil',
      earnedAmount: (json['earnedAmount'] as num?)?.toDouble() ?? 1250.0,
      pickupLocation: json['pickupLocation'] as String? ?? 'S.G. Highway\nAhmedabad',
      dropLocation: json['dropLocation'] as String? ?? 'Vadodara\nRailway Station',
      timestampText: json['timestampText'] as String? ?? '16 May 2026\n10:30 AM',
      rideCategory: json['rideCategory'] as String? ?? 'One Way - Sedan',
      distanceKm: (json['distanceKm'] as num?)?.toDouble() ?? 114.0,
      durationText: json['durationText'] as String? ?? '2h 15m',
      tripFare: (json['tripFare'] as num?)?.toDouble() ?? 1250.0,
      platformFee: (json['platformFee'] as num?)?.toDouble() ?? 100.0,
      paymentMethod: json['paymentMethod'] as String? ?? 'Cash',
      milestoneCurrent: json['milestoneCurrent'] as int? ?? 15,
      milestoneTarget: json['milestoneTarget'] as int? ?? 20,
    );
  }

  factory TripCompletedDetails.initial({String partnerName = 'Nikhil'}) {
    return TripCompletedDetails(
      tripId: 'OBCREW264',
      partnerName: partnerName,
      earnedAmount: 1250.00,
      pickupLocation: 'S.G. Highway\nAhmedabad',
      dropLocation: 'Vadodara\nRailway Station',
      timestampText: '16 May 2026\n10:30 AM',
      rideCategory: 'One Way - Sedan',
      distanceKm: 114.0,
      durationText: '2h 15m',
      tripFare: 1250.00,
      platformFee: 100.00,
      paymentMethod: 'Cash',
      milestoneCurrent: 15,
      milestoneTarget: 20,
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
      partnerId: json['partnerId'] as String? ?? 'OBPDRV12856',
      partnerName: json['partnerName'] as String? ?? 'Rajesh',
      totalTrips: json['totalTrips'] as int? ?? 350,
      completedTrips: json['completedTrips'] as int? ?? 325,
      upcomingTrips: json['upcomingTrips'] as int? ?? 18,
      cancelledTrips: json['cancelledTrips'] as int? ?? 7,
      incentiveBannerTitle: json['incentiveBannerTitle'] as String? ?? 'Keep going, Rajesh!',
      incentiveBannerSubtitle: json['incentiveBannerSubtitle'] as String? ??
          'Complete 5 more trips this week and earn ₹500 extra bonus.',
      dateGroupTitle: json['dateGroupTitle'] as String? ?? 'Today, 16 May 2026',
      trips: (json['trips'] as List<dynamic>?)
              ?.map((item) => TripItem.fromJson(item as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }

  factory MyTripsTelemetry.initial({String partnerName = 'Rajesh'}) {
    return MyTripsTelemetry(
      partnerId: 'OBPDRV12856',
      partnerName: partnerName,
      totalTrips: 350,
      completedTrips: 325,
      upcomingTrips: 18,
      cancelledTrips: 7,
      incentiveBannerTitle: 'Keep going, $partnerName!',
      incentiveBannerSubtitle: 'Complete 5 more trips this week and earn ₹500 extra bonus.',
      dateGroupTitle: 'Today, 16 May 2026',
      trips: const [
        TripItem(
          id: 'TRIP-8021',
          time: '10:30 AM',
          pickup: 'S.G. Highway, Ahmedabad',
          drop: 'Vadodara Station',
          tripType: 'One Way - Sedan',
          fare: 1250.00,
          status: TripStatus.upcoming,
          dateGroup: 'Today, 16 May 2026',
        ),
        TripItem(
          id: 'TRIP-8022',
          time: '10:30 AM',
          pickup: 'S.G. Highway, Ahmedabad',
          drop: 'Vadodara Station',
          tripType: 'One Way - Sedan',
          fare: 1250.00,
          status: TripStatus.completed,
          dateGroup: 'Today, 16 May 2026',
        ),
        TripItem(
          id: 'TRIP-8023',
          time: '10:30 AM',
          pickup: 'S.G. Highway, Ahmedabad',
          drop: 'Vadodara Station',
          tripType: 'One Way - Sedan',
          fare: 1250.00,
          status: TripStatus.completed,
          dateGroup: 'Today, 16 May 2026',
        ),
        TripItem(
          id: 'TRIP-8024',
          time: '10:30 AM',
          pickup: 'S.G. Highway, Ahmedabad',
          drop: 'Vadodara Station',
          tripType: 'One Way - Sedan',
          fare: 1250.00,
          status: TripStatus.cancelled,
          dateGroup: 'Today, 16 May 2026',
        ),
      ],
    );
  }
}

