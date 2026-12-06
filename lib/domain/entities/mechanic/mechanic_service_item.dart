enum ServiceRequestStatus {
  inProgress,
  completed,
  cancelled;

  String get label {
    switch (this) {
      case ServiceRequestStatus.inProgress:
        return 'In Progress';
      case ServiceRequestStatus.completed:
        return 'Completed';
      case ServiceRequestStatus.cancelled:
        return 'Cancelled';
    }
  }
}

class MechanicServiceItem {
  final String id;
  final String title;
  final String vehicleName;
  final String vehiclePlate;
  final ServiceRequestStatus status;
  final int currentStepIndex; // 0: Request Received, 1: Service In Progress, 2: Ready Soon
  final List<String> stepTitles;
  final String estimatedCompletion;
  final String dateFormatted;
  final double totalAmount;
  final String? customerName;
  final String? customerPhone;

  const MechanicServiceItem({
    required this.id,
    required this.title,
    required this.vehicleName,
    required this.vehiclePlate,
    required this.status,
    this.currentStepIndex = 1,
    this.stepTitles = const [
      'Request Received',
      'Service In Progress',
      'Ready Soon',
    ],
    required this.estimatedCompletion,
    required this.dateFormatted,
    this.totalAmount = 2450.0,
    this.customerName = 'Rahul Sharma',
    this.customerPhone = '+91 98765 43210',
  });

  MechanicServiceItem copyWith({
    String? id,
    String? title,
    String? vehicleName,
    String? vehiclePlate,
    ServiceRequestStatus? status,
    int? currentStepIndex,
    List<String>? stepTitles,
    String? estimatedCompletion,
    String? dateFormatted,
    double? totalAmount,
    String? customerName,
    String? customerPhone,
  }) {
    return MechanicServiceItem(
      id: id ?? this.id,
      title: title ?? this.title,
      vehicleName: vehicleName ?? this.vehicleName,
      vehiclePlate: vehiclePlate ?? this.vehiclePlate,
      status: status ?? this.status,
      currentStepIndex: currentStepIndex ?? this.currentStepIndex,
      stepTitles: stepTitles ?? this.stepTitles,
      estimatedCompletion: estimatedCompletion ?? this.estimatedCompletion,
      dateFormatted: dateFormatted ?? this.dateFormatted,
      totalAmount: totalAmount ?? this.totalAmount,
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
    );
  }

  static List<MechanicServiceItem> mockList() {
    return const [
      MechanicServiceItem(
        id: '#SR-1024',
        title: 'Car Service & Repair',
        vehicleName: 'Toyota Camry',
        vehiclePlate: 'MH 01 AB 1234',
        status: ServiceRequestStatus.inProgress,
        currentStepIndex: 1,
        estimatedCompletion: 'Today, 6:00 PM',
        dateFormatted: 'Today, 10:30 AM',
        totalAmount: 2450.0,
        customerName: 'Rahul Sharma',
        customerPhone: '+91 98765 43210',
      ),
      MechanicServiceItem(
        id: '#SR-1020',
        title: 'Brake Pad Replacement',
        vehicleName: 'Hyundai Creta',
        vehiclePlate: 'DL 03 XY 8899',
        status: ServiceRequestStatus.completed,
        currentStepIndex: 2,
        estimatedCompletion: 'Completed',
        dateFormatted: '24 Oct 2026',
        totalAmount: 1850.0,
        customerName: 'Priya Mehra',
        customerPhone: '+91 98111 22334',
      ),
      MechanicServiceItem(
        id: '#SR-1018',
        title: 'Periodic Maintenance & Oil Flush',
        vehicleName: 'Maruti Suzuki Swift',
        vehiclePlate: 'KA 05 MN 5678',
        status: ServiceRequestStatus.completed,
        currentStepIndex: 2,
        estimatedCompletion: 'Completed',
        dateFormatted: '22 Oct 2026',
        totalAmount: 3200.0,
        customerName: 'Karan Patel',
        customerPhone: '+91 99000 88776',
      ),
      MechanicServiceItem(
        id: '#SR-1015',
        title: 'AC Gas Refill & Cooling Coil Cleaning',
        vehicleName: 'Honda City',
        vehiclePlate: 'MH 12 CD 3456',
        status: ServiceRequestStatus.completed,
        currentStepIndex: 2,
        estimatedCompletion: 'Completed',
        dateFormatted: '18 Oct 2026',
        totalAmount: 2100.0,
        customerName: 'Deepak Joshi',
        customerPhone: '+91 97654 32109',
      ),
    ];
  }
}

