import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/entities/billing/customer_details.dart';
import '../domain/entities/billing/invoice_model.dart';
import '../domain/entities/billing/vehicle_details.dart';
import '../domain/entities/booking_models.dart';
import '../domain/entities/mechanic/inventory_request_item.dart';
import '../domain/entities/mechanic/mechanic_service_item.dart';
import '../domain/entities/mechanic/service_history_record.dart';
import 'booking_provider.dart';
import 'profile_provider.dart';

// ── 1. MY SERVICES STATE & PROVIDER ──────────────────────────────────────────

class MechanicServicesState {
  final int selectedTabIndex; // 0: Active, 1: Completed, 2: Cancelled
  final List<MechanicServiceItem> allServices;

  const MechanicServicesState({
    this.selectedTabIndex = 0,
    required this.allServices,
  });

  List<MechanicServiceItem> get activeServices => allServices
      .where((s) => s.status == ServiceRequestStatus.inProgress)
      .toList();

  List<MechanicServiceItem> get completedServices => allServices
      .where((s) => s.status == ServiceRequestStatus.completed)
      .toList();

  List<MechanicServiceItem> get cancelledServices => allServices
      .where((s) => s.status == ServiceRequestStatus.cancelled)
      .toList();

  List<MechanicServiceItem> get currentList {
    switch (selectedTabIndex) {
      case 0:
        return activeServices;
      case 1:
        return completedServices;
      case 2:
        return cancelledServices;
      default:
        return activeServices;
    }
  }

  MechanicServicesState copyWith({
    int? selectedTabIndex,
    List<MechanicServiceItem>? allServices,
  }) {
    return MechanicServicesState(
      selectedTabIndex: selectedTabIndex ?? this.selectedTabIndex,
      allServices: allServices ?? this.allServices,
    );
  }
}

class MechanicServicesNotifier extends Notifier<MechanicServicesState> {
  @override
  MechanicServicesState build() {
    final bookings = ref.watch(myBookingsProvider).bookings;
    final mapped = bookings.map(_mapToServiceItem).toList();
    return MechanicServicesState(
      selectedTabIndex: 0,
      allServices: mapped,
    );
  }

  static MechanicServiceItem _mapToServiceItem(BookingItem b) {
    final status = b.isCompleted
        ? ServiceRequestStatus.completed
        : (b.status == BookingStatus.cancelled
            ? ServiceRequestStatus.cancelled
            : ServiceRequestStatus.inProgress);
    final stepIndex = b.isCompleted
        ? 2
        : (b.status == BookingStatus.inProgress || b.status == BookingStatus.arrived
            ? 1
            : 0);
    final dt = (b.completedAt ?? b.createdAt)?.toLocal();
    final dateFormatted =
        dt != null ? '${dt.day}/${dt.month}/${dt.year}' : 'Recent';
    final code =
        (b.bookingCode != null && b.bookingCode!.isNotEmpty) ? b.bookingCode! : b.id;
    final vehicleMakeModel = b.vehicle != null
        ? '${b.vehicle!.make ?? ''} ${b.vehicle!.model ?? ''}'.trim()
        : '';
    final customerName = b.customer != null
        ? '${b.customer!.firstName} ${b.customer!.lastName ?? ''}'.trim()
        : null;
    final amount = b.activeQuote?.totalQuoteAmount ??
        b.fare.finalFare ??
        b.fare.estimatedFare ??
        0.0;

    return MechanicServiceItem(
      id: code,
      title: b.serviceType == BookingServiceType.mechanic
          ? 'Mechanic Service'
          : 'Service Request',
      vehicleName: vehicleMakeModel.isNotEmpty ? vehicleMakeModel : 'Vehicle',
      vehiclePlate: b.vehicle?.licensePlate ?? '',
      status: status,
      currentStepIndex: stepIndex,
      estimatedCompletion: b.durationMinutes != null
          ? '${b.durationMinutes} min'
          : (status == ServiceRequestStatus.completed ? 'Completed' : 'In progress'),
      dateFormatted: dateFormatted,
      totalAmount: amount,
      customerName: customerName,
      customerPhone: b.customer?.phoneNumber,
    );
  }

  void setTab(int index) {
    state = state.copyWith(selectedTabIndex: index);
  }

  void advanceStep(String serviceId) {
    final updated = state.allServices.map((item) {
      if (item.id == serviceId && item.currentStepIndex < 2) {
        return item.copyWith(currentStepIndex: item.currentStepIndex + 1);
      }
      return item;
    }).toList();
    state = state.copyWith(allServices: updated);
  }
}

final mechanicServicesProvider =
    NotifierProvider<MechanicServicesNotifier, MechanicServicesState>(
  MechanicServicesNotifier.new,
);

// ── 2. INVENTORY REQUEST STATE & PROVIDER ────────────────────────────────────

class InventoryRequestState {
  final List<InventoryRequestItem> catalog;
  final String searchQuery;
  final bool isSubmitting;
  final String? lastSubmittedRequestId;

  const InventoryRequestState({
    required this.catalog,
    this.searchQuery = '',
    this.isSubmitting = false,
    this.lastSubmittedRequestId,
  });

  List<InventoryRequestItem> get filteredCatalog {
    if (searchQuery.trim().isEmpty) return catalog;
    final query = searchQuery.trim().toLowerCase();
    return catalog.where((item) {
      return item.name.toLowerCase().contains(query) ||
          item.subtitle.toLowerCase().contains(query) ||
          item.category.toLowerCase().contains(query);
    }).toList();
  }

  List<InventoryRequestItem> get selectedItems =>
      catalog.where((item) => item.isSelected).toList();

  int get totalSelectedCount =>
      selectedItems.fold(0, (sum, item) => sum + item.quantity);

  double get totalSelectedPrice =>
      selectedItems.fold(0.0, (sum, item) => sum + (item.unitPrice * item.quantity));

  InventoryRequestState copyWith({
    List<InventoryRequestItem>? catalog,
    String? searchQuery,
    bool? isSubmitting,
    String? lastSubmittedRequestId,
  }) {
    return InventoryRequestState(
      catalog: catalog ?? this.catalog,
      searchQuery: searchQuery ?? this.searchQuery,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      lastSubmittedRequestId:
          lastSubmittedRequestId ?? this.lastSubmittedRequestId,
    );
  }
}

class InventoryRequestNotifier extends Notifier<InventoryRequestState> {
  @override
  InventoryRequestState build() {
    return InventoryRequestState(
      catalog: InventoryRequestItem.defaultCatalog(),
    );
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void toggleItemSelection(String itemId) {
    final updated = state.catalog.map((item) {
      if (item.id == itemId) {
        final newSelected = !item.isSelected;
        return item.copyWith(
          isSelected: newSelected,
          quantity: newSelected && item.quantity == 0 ? 1 : item.quantity,
        );
      }
      return item;
    }).toList();
    state = state.copyWith(catalog: updated);
  }

  void incrementQuantity(String itemId) {
    final updated = state.catalog.map((item) {
      if (item.id == itemId) {
        final newQty = item.quantity + 1;
        return item.copyWith(
          quantity: newQty,
          isSelected: true,
        );
      }
      return item;
    }).toList();
    state = state.copyWith(catalog: updated);
  }

  void decrementQuantity(String itemId) {
    final updated = state.catalog.map((item) {
      if (item.id == itemId) {
        final newQty = item.quantity > 1 ? item.quantity - 1 : 1;
        final isStillSelected = item.quantity > 1 ? item.isSelected : false;
        return item.copyWith(
          quantity: newQty,
          isSelected: isStillSelected,
        );
      }
      return item;
    }).toList();
    state = state.copyWith(catalog: updated);
  }

  Future<String> submitRequest() async {
    state = state.copyWith(isSubmitting: true);
    await Future.delayed(const Duration(milliseconds: 600));

    final newRequestId =
        '#REQ-${DateTime.now().millisecondsSinceEpoch.toString().substring(7, 11)}';

    // Reset selection after submitting
    final resetCatalog = state.catalog.map((item) {
      return item.copyWith(isSelected: false, quantity: 1);
    }).toList();

    state = state.copyWith(
      catalog: resetCatalog,
      isSubmitting: false,
      lastSubmittedRequestId: newRequestId,
    );

    return newRequestId;
  }
}

final inventoryRequestProvider =
    NotifierProvider<InventoryRequestNotifier, InventoryRequestState>(
  InventoryRequestNotifier.new,
);

// ── 3. SERVICE HISTORY STATE & PROVIDER ──────────────────────────────────────

class ServiceHistoryState {
  final ServiceHistoryCategory activeCategory;
  final List<ServiceHistoryRecord> allRecords;

  const ServiceHistoryState({
    this.activeCategory = ServiceHistoryCategory.all,
    required this.allRecords,
  });

  List<ServiceHistoryRecord> get filteredRecords {
    if (activeCategory == ServiceHistoryCategory.all) {
      return allRecords;
    }
    return allRecords
        .where((record) => record.category == activeCategory)
        .toList();
  }

  ServiceHistoryState copyWith({
    ServiceHistoryCategory? activeCategory,
    List<ServiceHistoryRecord>? allRecords,
  }) {
    return ServiceHistoryState(
      activeCategory: activeCategory ?? this.activeCategory,
      allRecords: allRecords ?? this.allRecords,
    );
  }
}

class ServiceHistoryNotifier extends Notifier<ServiceHistoryState> {
  @override
  ServiceHistoryState build() {
    final bookings = ref.watch(myBookingsProvider).bookings;
    final profile = ref.watch(profileProvider);
    final records = bookings
        .where((b) => b.isCompleted || b.status == BookingStatus.cancelled)
        .map((b) => _mapToHistoryRecord(b, profile.fullName, profile.phoneNumber))
        .toList();

    return ServiceHistoryState(
      activeCategory: ServiceHistoryCategory.all,
      allRecords: records,
    );
  }

  static ServiceHistoryRecord _mapToHistoryRecord(
    BookingItem b,
    String mechanicName,
    String mechanicPhone,
  ) {
    final dt = (b.completedAt ?? b.createdAt)?.toLocal();
    final dateFormatted =
        dt != null ? '${dt.day}/${dt.month}/${dt.year}' : 'Recent';
    final code =
        (b.bookingCode != null && b.bookingCode!.isNotEmpty) ? b.bookingCode! : b.id;
    final amount = b.activeQuote?.totalQuoteAmount ??
        b.fare.finalFare ??
        b.fare.estimatedFare ??
        0.0;
    final customerName = b.customer != null
        ? '${b.customer!.firstName} ${b.customer!.lastName ?? ''}'.trim()
        : 'Customer';

    return ServiceHistoryRecord(
      id: b.id,
      title: b.serviceType == BookingServiceType.mechanic
          ? 'Mechanic Service'
          : 'Service Job',
      invoiceNumber: code,
      dateFormatted: dateFormatted,
      amount: amount,
      status: b.status.name.toUpperCase(),
      category: ServiceHistoryCategory.services,
      vehicleIcon: Icons.build_circle_rounded,
      invoiceModel: InvoiceModel(
        id: b.id,
        invoiceNumber: code,
        customer: CustomerDetails(
          id: b.id,
          name: customerName.isNotEmpty ? customerName : 'Customer',
          phoneNumber: b.customer?.phoneNumber ?? '',
        ),
        vehicle: VehicleDetails(
          brand: b.vehicle?.make ?? 'Vehicle',
          model: b.vehicle?.model ?? '',
          vehicleNumber: b.vehicle?.licensePlate ?? '',
        ),
        mechanicName: mechanicName,
        mechanicPhone: mechanicPhone,
        services: const [],
        parts: const [],
        subtotal: amount,
        discount: 0,
        gst: 0,
        totalAmount: amount,
        status: b.status == BookingStatus.cancelled
            ? InvoiceStatus.cancelled
            : InvoiceStatus.paid,
        dateFormatted: dateFormatted,
      ),
    );
  }

  void setCategory(ServiceHistoryCategory category) {
    state = state.copyWith(activeCategory: category);
  }
}

final serviceHistoryProvider =
    NotifierProvider<ServiceHistoryNotifier, ServiceHistoryState>(
  ServiceHistoryNotifier.new,
);

