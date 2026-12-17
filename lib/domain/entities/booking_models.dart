/// Domain entities for the Core Booking Lifecycle (Phase 3).
/// Covers DISPATCHED → ACCEPTED → ARRIVED → IN_PROGRESS → COMPLETED transitions.
library;

// ── Booking Status State Machine ─────────────────────────────────────────────

enum BookingStatus {
  pending,
  dispatched,
  accepted,
  arrived,
  inProgress,
  completed,
  cancelled,
  unknown;

  /// Parses raw backend string (e.g. "IN_PROGRESS") into enum
  static BookingStatus fromString(String? raw) {
    switch ((raw ?? '').toUpperCase()) {
      case 'PENDING':
        return BookingStatus.pending;
      case 'DISPATCHED':
        return BookingStatus.dispatched;
      case 'ACCEPTED':
        return BookingStatus.accepted;
      case 'ARRIVED':
        return BookingStatus.arrived;
      case 'IN_PROGRESS':
        return BookingStatus.inProgress;
      case 'COMPLETED':
        return BookingStatus.completed;
      case 'CANCELLED':
        return BookingStatus.cancelled;
      default:
        return BookingStatus.unknown;
    }
  }

  String get displayName {
    switch (this) {
      case BookingStatus.pending:
      case BookingStatus.dispatched:
        return 'Incoming Request';
      case BookingStatus.accepted:
        return 'Navigating to Pickup';
      case BookingStatus.arrived:
        return 'Arrived at Location';
      case BookingStatus.inProgress:
        return 'In Progress';
      case BookingStatus.completed:
        return 'Completed';
      case BookingStatus.cancelled:
        return 'Cancelled';
      case BookingStatus.unknown:
        return 'Unknown';
    }
  }

  String get rawValue {
    switch (this) {
      case BookingStatus.pending:
        return 'PENDING';
      case BookingStatus.dispatched:
        return 'DISPATCHED';
      case BookingStatus.accepted:
        return 'ACCEPTED';
      case BookingStatus.arrived:
        return 'ARRIVED';
      case BookingStatus.inProgress:
        return 'IN_PROGRESS';
      case BookingStatus.completed:
        return 'COMPLETED';
      case BookingStatus.cancelled:
        return 'CANCELLED';
      case BookingStatus.unknown:
        return 'UNKNOWN';
    }
  }

  bool get isActive =>
      this == BookingStatus.accepted ||
      this == BookingStatus.arrived ||
      this == BookingStatus.inProgress;

  bool get isActionable =>
      this == BookingStatus.pending ||
      this == BookingStatus.dispatched ||
      this == BookingStatus.accepted ||
      this == BookingStatus.arrived ||
      this == BookingStatus.inProgress;
}

// ── Booking Service Type ──────────────────────────────────────────────────────

enum BookingServiceType {
  driver,
  mechanic;

  static BookingServiceType fromString(String? raw) {
    switch ((raw ?? '').toUpperCase()) {
      case 'MECHANIC':
        return BookingServiceType.mechanic;
      default:
        return BookingServiceType.driver;
    }
  }

  String get rawValue =>
      this == BookingServiceType.mechanic ? 'MECHANIC' : 'DRIVER';
}

// ── Customer Info ─────────────────────────────────────────────────────────────

class BookingCustomer {
  final String id;
  final String firstName;
  final String? lastName;
  final String? phoneNumber;
  final String? profileImage;

  const BookingCustomer({
    required this.id,
    required this.firstName,
    this.lastName,
    this.phoneNumber,
    this.profileImage,
  });

  String get fullName =>
      (lastName != null && lastName!.trim().isNotEmpty)
          ? '$firstName $lastName'.trim()
          : firstName;

  factory BookingCustomer.fromJson(Map<String, dynamic> json) {
    final rawPhone = (json['phoneNumber'] as String?)?.trim();
    return BookingCustomer(
      id: json['id'] as String? ?? '',
      firstName: json['firstName'] as String? ?? 'Customer',
      lastName: json['lastName'] as String?,
      phoneNumber: (rawPhone != null && rawPhone.isNotEmpty) ? rawPhone : null,
      profileImage: json['profileImage'] as String?,
    );
  }
}

// ── Vehicle Info ──────────────────────────────────────────────────────────────

class BookingVehicle {
  final String? id;
  final String? make;
  final String? model;
  final String? licensePlate;
  final String? color;
  final String? vehicleType;

  const BookingVehicle({
    this.id,
    this.make,
    this.model,
    this.licensePlate,
    this.color,
    this.vehicleType,
  });

  String get displayName {
    final parts = [?make, ?model];
    return parts.isNotEmpty ? parts.join(' ') : 'Vehicle';
  }

  factory BookingVehicle.fromJson(Map<String, dynamic> json) {
    return BookingVehicle(
      id: json['id'] as String?,
      make: json['make'] as String?,
      model: json['model'] as String?,
      licensePlate: json['licensePlate'] as String? ?? json['registrationNo'] as String?,
      color: json['color'] as String?,
      vehicleType: json['vehicleType'] as String?,
    );
  }
}

// ── Helpers ──────────────────────────────────────────────────────────────────

double? _toDouble(dynamic val) {
  if (val == null) return null;
  if (val is num) return val.toDouble();
  if (val is String) return double.tryParse(val);
  return null;
}

// ── Fare Breakdown ────────────────────────────────────────────────────────────

class BookingFare {
  final double? estimatedFare;
  final double? finalFare;
  final double? crewEarning; // 85% of finalFare
  final double? platformFee; // 15% of finalFare
  final String? paymentMethod;

  const BookingFare({
    this.estimatedFare,
    this.finalFare,
    this.crewEarning,
    this.platformFee,
    this.paymentMethod,
  });

  double get effectiveFare {
    if (finalFare != null && finalFare! > 0) return finalFare!;
    if (estimatedFare != null && estimatedFare! > 0) return estimatedFare!;
    return 0.0;
  }
  double get baseFare => effectiveFare;

  String get formattedFare => formatRupee(effectiveFare);
  String get formattedCrewEarning =>
      crewEarning != null ? formatRupee(crewEarning!) : formatRupee(effectiveFare * 0.85);
  String get formattedPlatformFee =>
      platformFee != null ? '-₹ ${platformFee!.toStringAsFixed(2)}' : '-₹ ${(effectiveFare * 0.15).toStringAsFixed(2)}';

  static String formatRupee(double amount) {
    final fixed = amount.toStringAsFixed(2);
    final parts = fixed.split('.');
    final whole = parts[0].replaceAllMapped(
      RegExp(r'(\d+?)(?=(\d\d)+(\d)(?!\d))(\.d+)?'),
      (m) => '${m[1]},',
    );
    return '₹ $whole.${parts[1]}';
  }

  factory BookingFare.fromJson(Map<String, dynamic> json) {
    double? nestedTotal(dynamic obj, {bool requireApproved = false}) {
      if (obj is Map) {
        if (requireApproved) {
          final status = obj['status']?.toString().toUpperCase();
          if (status != null && status != 'APPROVED') {
            return null;
          }
        }
        return _toDouble(
          obj['totalQuoteAmount'] ??
              obj['totalAmount'] ??
              obj['total'] ??
              obj['finalAmount'] ??
              obj['amount'],
        );
      }
      return null;
    }

    final resolvedFinalFare = _toDouble(
          json['finalFare'] ??
              json['finalAmount'] ??
              json['totalAmount'] ??
              json['actualFare'] ??
              json['billAmount'] ??
              json['amount'],
        ) ??
        nestedTotal(json['repairQuote'], requireApproved: true) ??
        nestedTotal(json['quote'], requireApproved: true) ??
        nestedTotal(json['mechanicQuote'], requireApproved: true) ??
        nestedTotal(json['invoice']);

    return BookingFare(
      estimatedFare: _toDouble(json['estimatedFare']),
      finalFare: resolvedFinalFare,
      crewEarning: _toDouble(
        json['crewEarning'] ??
            json['netCrewEarning'] ??
            json['netEarnings'] ??
            json['earning'] ??
            json['netEarning'],
      ),
      platformFee: _toDouble(
        json['platformFee'] ?? json['platformCommission'],
      ),
      paymentMethod: json['paymentMethod'] as String?,
    );
  }
}

// ── Core Booking Entity ───────────────────────────────────────────────────────

class BookingItem {
  final String id;
  final String? bookingCode;
  final BookingStatus status;
  final BookingServiceType serviceType;

  // Location
  final String? pickupAddress;
  final double? pickupLat;
  final double? pickupLng;
  final String? dropoffAddress;
  final double? dropoffLat;
  final double? dropoffLng;
  final double? distanceKm;
  final int? durationMinutes;

  // Relations
  final BookingCustomer? customer;
  final BookingVehicle? vehicle;
  final BookingFare fare;

  // Timestamps
  final DateTime? createdAt;
  final DateTime? acceptedAt;
  final DateTime? arrivedAt;
  final DateTime? startedAt;
  final DateTime? completedAt;

  // Metadata
  final String? cancellationReason;
  final String? notes;
  final RepairQuoteResult? activeQuote;

  const BookingItem({
    required this.id,
    this.bookingCode,
    required this.status,
    required this.serviceType,
    this.pickupAddress,
    this.pickupLat,
    this.pickupLng,
    this.dropoffAddress,
    this.dropoffLat,
    this.dropoffLng,
    this.distanceKm,
    this.durationMinutes,
    this.customer,
    this.vehicle,
    required this.fare,
    this.createdAt,
    this.acceptedAt,
    this.arrivedAt,
    this.startedAt,
    this.completedAt,
    this.cancellationReason,
    this.notes,
    this.activeQuote,
  });

  // ── Status Action Gates ──────────────────────────────────────────────────
  bool get canAccept =>
      status == BookingStatus.pending || status == BookingStatus.dispatched;
  bool get canArrive => status == BookingStatus.accepted;
  bool get canStart => status == BookingStatus.arrived;
  bool get canComplete => status == BookingStatus.inProgress;
  bool get canQuote =>
      status == BookingStatus.inProgress &&
      (activeQuote == null || activeQuote!.isRejected);
  bool get hasSubmittedQuote => activeQuote != null;
  bool get canCancel =>
      status == BookingStatus.pending ||
      status == BookingStatus.dispatched ||
      status == BookingStatus.accepted ||
      status == BookingStatus.arrived;
  bool get isActive =>
      status.isActive ||
      status == BookingStatus.dispatched ||
      status == BookingStatus.pending;
  bool get isCompleted => status == BookingStatus.completed;

  // ── Display Helpers ──────────────────────────────────────────────────────
  String get shortId {
    if (bookingCode != null && bookingCode!.isNotEmpty) return bookingCode!;
    if (id.length > 8) return 'OB${id.substring(0, 6).toUpperCase()}';
    return 'OB$id';
  }

  String get displayPickup => pickupAddress ?? 'Pickup Location';
  String get displayDropoff => dropoffAddress ?? 'Dropoff Location';
  String get displayDrop => displayDropoff;

  /// Relative creation time, e.g. "2 min ago"
  String get relativeTime {
    final ts = createdAt;
    if (ts == null) return '';
    final diff = DateTime.now().difference(ts);
    if (diff.inSeconds < 60) return '${diff.inSeconds}s ago';
    if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  BookingItem copyWith({
    String? id,
    String? bookingCode,
    BookingStatus? status,
    BookingServiceType? serviceType,
    String? pickupAddress,
    double? pickupLat,
    double? pickupLng,
    String? dropoffAddress,
    double? dropoffLat,
    double? dropoffLng,
    double? distanceKm,
    int? durationMinutes,
    BookingCustomer? customer,
    BookingVehicle? vehicle,
    BookingFare? fare,
    DateTime? createdAt,
    DateTime? acceptedAt,
    DateTime? arrivedAt,
    DateTime? startedAt,
    DateTime? completedAt,
    String? cancellationReason,
    String? notes,
    RepairQuoteResult? activeQuote,
  }) {
    return BookingItem(
      id: id ?? this.id,
      bookingCode: bookingCode ?? this.bookingCode,
      status: status ?? this.status,
      serviceType: serviceType ?? this.serviceType,
      pickupAddress: pickupAddress ?? this.pickupAddress,
      pickupLat: pickupLat ?? this.pickupLat,
      pickupLng: pickupLng ?? this.pickupLng,
      dropoffAddress: dropoffAddress ?? this.dropoffAddress,
      dropoffLat: dropoffLat ?? this.dropoffLat,
      dropoffLng: dropoffLng ?? this.dropoffLng,
      distanceKm: distanceKm ?? this.distanceKm,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      customer: customer ?? this.customer,
      vehicle: vehicle ?? this.vehicle,
      fare: fare ?? this.fare,
      createdAt: createdAt ?? this.createdAt,
      acceptedAt: acceptedAt ?? this.acceptedAt,
      arrivedAt: arrivedAt ?? this.arrivedAt,
      startedAt: startedAt ?? this.startedAt,
      completedAt: completedAt ?? this.completedAt,
      cancellationReason: cancellationReason ?? this.cancellationReason,
      notes: notes ?? this.notes,
      activeQuote: activeQuote ?? this.activeQuote,
    );
  }

  factory BookingItem.fromJson(Map<String, dynamic> json) {
    // Customer may be nested under 'customer' or 'user' key
    final customerJson = json['customer'] as Map<String, dynamic>?
        ?? (json['user'] is Map ? Map<String, dynamic>.from(json['user'] as Map) : null);

    // Vehicle may be nested under 'vehicle' or 'vehicleDetails'
    final vehicleJson = json['vehicle'] as Map<String, dynamic>?
        ?? (json['vehicleDetails'] is Map ? Map<String, dynamic>.from(json['vehicleDetails'] as Map) : null);

    return BookingItem(
      id: json['id'] as String? ?? '',
      bookingCode: json['bookingCode'] as String?,
      status: BookingStatus.fromString(json['status'] as String?),
      serviceType: BookingServiceType.fromString(json['serviceType'] as String?),
      pickupAddress: json['pickupAddress'] as String?,
      pickupLat: _toDouble(json['pickupLat']),
      pickupLng: _toDouble(json['pickupLng']),
      dropoffAddress: json['dropoffAddress'] as String?,
      dropoffLat: _toDouble(json['dropoffLat']),
      dropoffLng: _toDouble(json['dropoffLng']),
      distanceKm: _toDouble(json['distanceKm']),
      durationMinutes: (json['durationMinutes'] as num?)?.toInt(),
      customer: customerJson != null ? BookingCustomer.fromJson(customerJson) : null,
      vehicle: vehicleJson != null ? BookingVehicle.fromJson(vehicleJson) : null,
      fare: BookingFare.fromJson(json),
      createdAt: json['createdAt'] != null ? DateTime.tryParse(json['createdAt'] as String) : null,
      acceptedAt: json['acceptedAt'] != null ? DateTime.tryParse(json['acceptedAt'] as String) : null,
      arrivedAt: json['arrivedAt'] != null ? DateTime.tryParse(json['arrivedAt'] as String) : null,
      startedAt: json['startedAt'] != null ? DateTime.tryParse(json['startedAt'] as String) : null,
      completedAt: json['completedAt'] != null ? DateTime.tryParse(json['completedAt'] as String) : null,
      cancellationReason: json['cancelReason'] as String? ?? json['cancellationReason'] as String?,
      notes: json['customerProblemDesc'] as String? ?? json['notes'] as String?,
      activeQuote: json['repairQuote'] != null && json['repairQuote'] is Map
          ? RepairQuoteResult.fromJson(Map<String, dynamic>.from(json['repairQuote'] as Map))
          : (json['quote'] != null && json['quote'] is Map
              ? RepairQuoteResult.fromJson(Map<String, dynamic>.from(json['quote'] as Map))
              : null),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'bookingCode': bookingCode,
        'status': status.rawValue,
        'serviceType': serviceType.rawValue,
        'pickupAddress': pickupAddress,
        'pickupLat': pickupLat,
        'pickupLng': pickupLng,
        'dropoffAddress': dropoffAddress,
        'dropoffLat': dropoffLat,
        'dropoffLng': dropoffLng,
        'distanceKm': distanceKm,
        'durationMinutes': durationMinutes,
        if (customer != null)
          'customer': {
            'id': customer!.id,
            'firstName': customer!.firstName,
            'lastName': customer!.lastName,
            'phoneNumber': customer!.phoneNumber,
            'profileImage': customer!.profileImage,
          },
        if (vehicle != null)
          'vehicle': {
            'id': vehicle!.id,
            'make': vehicle!.make,
            'model': vehicle!.model,
            'licensePlate': vehicle!.licensePlate,
            'color': vehicle!.color,
            'vehicleType': vehicle!.vehicleType,
          },
        'notes': notes,
        'cancellationReason': cancellationReason,
        'estimatedFare': fare.estimatedFare,
        'finalFare': fare.finalFare,
        'crewEarning': fare.crewEarning,
        'platformFee': fare.platformFee,
        'paymentMethod': fare.paymentMethod,
        'createdAt': createdAt?.toIso8601String(),
        'acceptedAt': acceptedAt?.toIso8601String(),
        'arrivedAt': arrivedAt?.toIso8601String(),
        'startedAt': startedAt?.toIso8601String(),
        'completedAt': completedAt?.toIso8601String(),
      };
}

// ── Booking Exception ─────────────────────────────────────────────────────────

class BookingException implements Exception {
  final String message;
  final int? statusCode;

  const BookingException(this.message, {this.statusCode});

  @override
  String toString() => 'BookingException: $message (statusCode: $statusCode)';
}

// ── Quality Loop Entities (Module 5) ──────────────────────────────────────────

/// Backend-supported incident categories for POST /bookings/:id/incident
enum IncidentType {
  propertyDamage,
  misconduct,
  fraud,
  safetyConcern,
  serviceQuality,
  overcharging,
  other;

  static IncidentType fromString(String? raw) {
    switch ((raw ?? '').toUpperCase().trim()) {
      case 'PROPERTY_DAMAGE':
        return IncidentType.propertyDamage;
      case 'MISCONDUCT':
        return IncidentType.misconduct;
      case 'FRAUD':
        return IncidentType.fraud;
      case 'SAFETY_CONCERN':
        return IncidentType.safetyConcern;
      case 'SERVICE_QUALITY':
        return IncidentType.serviceQuality;
      case 'OVERCHARGING':
        return IncidentType.overcharging;
      default:
        return IncidentType.other;
    }
  }

  String get apiValue {
    switch (this) {
      case IncidentType.propertyDamage:
        return 'PROPERTY_DAMAGE';
      case IncidentType.misconduct:
        return 'MISCONDUCT';
      case IncidentType.fraud:
        return 'FRAUD';
      case IncidentType.safetyConcern:
        return 'SAFETY_CONCERN';
      case IncidentType.serviceQuality:
        return 'SERVICE_QUALITY';
      case IncidentType.overcharging:
        return 'OVERCHARGING';
      case IncidentType.other:
        return 'OTHER';
    }
  }

  String get displayName {
    switch (this) {
      case IncidentType.propertyDamage:
        return 'Vehicle / Property Damage';
      case IncidentType.misconduct:
        return 'Customer Misconduct';
      case IncidentType.fraud:
        return 'Fraud / Payment Dispute';
      case IncidentType.safetyConcern:
        return 'Safety Concern / Threat';
      case IncidentType.serviceQuality:
        return 'Service Quality Dispute';
      case IncidentType.overcharging:
        return 'Fare / Overcharging Dispute';
      case IncidentType.other:
        return 'Other Issue';
    }
  }
}

/// Result returned from POST /bookings/:id/crew-rate
class CrewRatingResult {
  final bool success;
  final String message;
  final String? bookingCode;
  final String? bookingId;
  final int score;

  const CrewRatingResult({
    required this.success,
    required this.message,
    this.bookingCode,
    this.bookingId,
    required this.score,
  });

  factory CrewRatingResult.fromJson(Map<String, dynamic> json) {
    final rating = json['rating'] as Map<String, dynamic>?;
    return CrewRatingResult(
      success: json['success'] as bool? ?? true,
      message: json['message'] as String? ?? 'Rating submitted successfully.',
      bookingCode: rating?['bookingCode'] as String? ?? json['bookingCode'] as String?,
      bookingId: rating?['bookingId'] as String? ?? json['bookingId'] as String?,
      score: (rating?['score'] as num?)?.toInt() ?? (json['score'] as num?)?.toInt() ?? 5,
    );
  }
}

/// Result returned from POST /bookings/:id/incident and GET /incidents/:id
class IncidentReportResult {
  final bool success;
  final String message;
  final String? incidentId;
  final String? bookingCode;
  final String? type;
  final String? description;
  final String? status;
  final String? adminNotes;
  final DateTime? createdAt;
  final DateTime? resolvedAt;

  const IncidentReportResult({
    required this.success,
    required this.message,
    this.incidentId,
    this.bookingCode,
    this.type,
    this.description,
    this.status,
    this.adminNotes,
    this.createdAt,
    this.resolvedAt,
  });

  factory IncidentReportResult.fromJson(Map<String, dynamic> json) {
    final rawIncident = json['incident'] ?? json['data'];
    final incident = rawIncident is Map
        ? Map<String, dynamic>.from(rawIncident)
        : null;
    return IncidentReportResult(
      success: json['success'] as bool? ?? true,
      message: json['message'] as String? ?? 'Incident report submitted.',
      incidentId: incident?['incidentId'] as String? ??
          incident?['id'] as String? ??
          json['incidentId'] as String? ??
          json['id'] as String?,
      bookingCode: incident?['bookingCode'] as String? ?? json['bookingCode'] as String?,
      type: incident?['type'] as String? ?? json['type'] as String?,
      description: incident?['description'] as String? ?? json['description'] as String?,
      status: incident?['status'] as String? ?? json['status'] as String? ?? 'OPEN',
      adminNotes: incident?['adminNotes'] as String? ?? json['adminNotes'] as String?,
      createdAt: (incident?['createdAt'] ?? json['createdAt']) != null
          ? DateTime.tryParse((incident?['createdAt'] ?? json['createdAt']).toString())
          : null,
      resolvedAt: (incident?['resolvedAt'] ?? json['resolvedAt']) != null
          ? DateTime.tryParse((incident?['resolvedAt'] ?? json['resolvedAt']).toString())
          : null,
    );
  }
}

// ── Mechanic Intake & Quotation Entities (Module 6) ──────────────────────────

/// Customer intake and contact details for an accepted mechanic booking.
/// Returned by GET /mechanic/intake/contact/:bookingId
class MechanicCustomerContact {
  final String bookingCode;
  final String status;
  final String customerName;
  final String customerPhone;
  final String? mechanicName;
  final String? mechanicPhone;

  const MechanicCustomerContact({
    required this.bookingCode,
    required this.status,
    required this.customerName,
    required this.customerPhone,
    this.mechanicName,
    this.mechanicPhone,
  });

  factory MechanicCustomerContact.fromJson(Map<String, dynamic> json) {
    final data = json['data'] as Map<String, dynamic>? ?? json;
    final customer = data['customer'] as Map<String, dynamic>?;
    final mechanic = data['mechanic'] as Map<String, dynamic>?;
    return MechanicCustomerContact(
      bookingCode: data['bookingCode'] as String? ?? '',
      status: data['status'] as String? ?? '',
      customerName: (customer?['name'] as String?)?.trim().isNotEmpty == true
          ? (customer!['name'] as String).trim()
          : 'Customer',
      customerPhone: (customer?['phone'] as String?)?.trim() ?? '',
      mechanicName: (mechanic?['name'] as String?)?.trim(),
      mechanicPhone: (mechanic?['phone'] as String?)?.trim(),
    );
  }
}

/// An individual line item in a repair quotation (spare part or labor charge).
class QuoteItem {
  final String title;
  final bool isSparePart;
  final int quantity;
  final double unitPrice;

  const QuoteItem({
    required this.title,
    required this.isSparePart,
    this.quantity = 1,
    required this.unitPrice,
  });

  double get totalPrice => quantity * unitPrice;

  Map<String, dynamic> toJson() => {
        'title': title,
        'isSparePart': isSparePart,
        'quantity': quantity,
        'unitPrice': unitPrice,
      };

  factory QuoteItem.fromJson(Map<String, dynamic> json) {
    return QuoteItem(
      title: json['title'] as String? ?? 'Service Item',
      isSparePart: json['isSparePart'] as bool? ?? false,
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
      unitPrice: (json['unitPrice'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

/// Payload submitted to POST /mechanic/quote/:bookingId/submit
class RepairQuoteSubmission {
  final List<QuoteItem> items;
  final String? notes;

  const RepairQuoteSubmission({
    required this.items,
    this.notes,
  });

  double get totalPartsCost => items
      .where((i) => i.isSparePart)
      .fold(0.0, (sum, i) => sum + i.totalPrice);

  double get totalLaborCost => items
      .where((i) => !i.isSparePart)
      .fold(0.0, (sum, i) => sum + i.totalPrice);

  double get totalQuoteAmount => totalPartsCost + totalLaborCost;

  Map<String, dynamic> toJson() => {
        'items': items.map((i) => i.toJson()).toList(),
        if (notes != null && notes!.trim().isNotEmpty) 'notes': notes!.trim(),
        'laborCost': totalLaborCost,
        'partsCost': totalPartsCost,
        'partsDescription': items
            .where((i) => i.isSparePart)
            .map((i) => '${i.title} (x${i.quantity})')
            .join(', '),
      };
}

/// Response returned from POST /mechanic/quote/:bookingId/submit
class RepairQuoteResult {
  final bool success;
  final String? quoteId;
  final double totalPartsCost;
  final double totalLaborCost;
  final double totalQuoteAmount;
  final String status;
  final int itemCount;
  final DateTime? otpExpiresAt;
  final String? message;
  final String? rejectionReason;

  const RepairQuoteResult({
    required this.success,
    this.quoteId,
    required this.totalPartsCost,
    required this.totalLaborCost,
    required this.totalQuoteAmount,
    required this.status,
    required this.itemCount,
    this.otpExpiresAt,
    this.message,
    this.rejectionReason,
  });

  bool get isApproved => status.toUpperCase() == 'APPROVED';
  bool get isRejected => status.toUpperCase() == 'REJECTED';
  bool get isPendingApproval => !isApproved && !isRejected;

  RepairQuoteResult copyWith({
    bool? success,
    String? quoteId,
    double? totalPartsCost,
    double? totalLaborCost,
    double? totalQuoteAmount,
    String? status,
    int? itemCount,
    DateTime? otpExpiresAt,
    String? message,
    String? rejectionReason,
  }) {
    return RepairQuoteResult(
      success: success ?? this.success,
      quoteId: quoteId ?? this.quoteId,
      totalPartsCost: totalPartsCost ?? this.totalPartsCost,
      totalLaborCost: totalLaborCost ?? this.totalLaborCost,
      totalQuoteAmount: totalQuoteAmount ?? this.totalQuoteAmount,
      status: status ?? this.status,
      itemCount: itemCount ?? this.itemCount,
      otpExpiresAt: otpExpiresAt ?? this.otpExpiresAt,
      message: message ?? this.message,
      rejectionReason: rejectionReason ?? this.rejectionReason,
    );
  }

  factory RepairQuoteResult.fromJson(Map<String, dynamic> json) {
    final raw = json['quote'] is Map
        ? Map<String, dynamic>.from(json['quote'] as Map)
        : (json['repairQuote'] is Map
            ? Map<String, dynamic>.from(json['repairQuote'] as Map)
            : (json['data'] is Map
                ? Map<String, dynamic>.from(json['data'] as Map)
                : json));
    final parts = _toDouble(raw['totalPartsCost'] ?? raw['partsCost']) ?? 0.0;
    final labor = _toDouble(raw['totalLaborCost'] ?? raw['laborCost']) ?? 0.0;
    final total = _toDouble(
          raw['totalQuoteAmount'] ?? raw['totalAmount'] ?? raw['total'],
        ) ??
        (parts + labor);
    return RepairQuoteResult(
      success: raw['success'] as bool? ?? json['success'] as bool? ?? true,
      quoteId: (raw['quoteId'] ?? raw['id']) as String?,
      totalPartsCost: parts,
      totalLaborCost: labor,
      totalQuoteAmount: total,
      status: raw['status'] as String? ?? 'PENDING_APPROVAL',
      itemCount: (raw['itemCount'] as num?)?.toInt() ??
          (raw['items'] is List ? (raw['items'] as List).length : 0),
      otpExpiresAt: raw['otpExpiresAt'] != null
          ? DateTime.tryParse(raw['otpExpiresAt'].toString())
          : null,
      message: (raw['message'] ?? json['message']) as String?,
      rejectionReason: (raw['rejectionReason'] ??
              raw['rejectReason'] ??
              raw['reason'] ??
              json['rejectionReason'])
          ?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'success': success,
        if (quoteId != null) 'quoteId': quoteId,
        'totalPartsCost': totalPartsCost,
        'totalLaborCost': totalLaborCost,
        'totalQuoteAmount': totalQuoteAmount,
        'status': status,
        'itemCount': itemCount,
        if (otpExpiresAt != null) 'otpExpiresAt': otpExpiresAt!.toIso8601String(),
        if (message != null) 'message': message,
        if (rejectionReason != null) 'rejectionReason': rejectionReason,
      };
}
