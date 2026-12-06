import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/repositories/mock_billing_repository.dart';
import '../domain/entities/billing/bill_draft.dart';
import '../domain/entities/billing/billed_item.dart';
import '../domain/entities/billing/catalog_item.dart';
import '../domain/entities/billing/customer_details.dart';
import '../domain/entities/billing/invoice_model.dart';
import '../domain/entities/billing/payment_method.dart';
import '../domain/entities/billing/service_requirement.dart';
import '../domain/entities/billing/vehicle_details.dart';
import '../domain/repositories/billing_repository.dart';

final billingRepositoryProvider = Provider<BillingRepository>((ref) {
  return MockBillingRepository();
});

class BillDraftNotifier extends Notifier<BillDraft> {
  @override
  BillDraft build() {
    return BillDraft.initial();
  }

  void setStep(int step) {
    if (step >= 0 && step <= 2) {
      state = state.copyWith(currentStep: step);
    }
  }

  void nextStep() {
    if (state.currentStep < 2) {
      state = state.copyWith(currentStep: state.currentStep + 1);
    }
  }

  void previousStep() {
    if (state.currentStep > 0) {
      state = state.copyWith(currentStep: state.currentStep - 1);
    }
  }

  void setCustomer(CustomerDetails customer) {
    state = state.copyWith(customer: customer);
  }

  void updateVehicleCategory(VehicleCategory category) {
    state = state.copyWith(
      vehicle: state.vehicle.copyWith(category: category),
    );
  }

  void updateVehicleNumber(String number) {
    state = state.copyWith(
      vehicle: state.vehicle.copyWith(vehicleNumber: number),
    );
  }

  void updateBrand(String brand) {
    state = state.copyWith(
      vehicle: state.vehicle.copyWith(brand: brand, model: ''),
    );
  }

  void updateModel(String model) {
    state = state.copyWith(
      vehicle: state.vehicle.copyWith(model: model),
    );
  }

  void updateFuelType(String fuel) {
    state = state.copyWith(
      vehicle: state.vehicle.copyWith(fuelType: fuel),
    );
  }

  void updateYear(String year) {
    state = state.copyWith(
      vehicle: state.vehicle.copyWith(year: year),
    );
  }

  void updateCurrentKm(String km) {
    state = state.copyWith(
      vehicle: state.vehicle.copyWith(currentKm: km),
    );
  }

  void addOrUpdateService(BilledItem item) {
    final list = List<BilledItem>.from(state.selectedServices);
    final index = list.indexWhere((e) => e.id == item.id);
    if (index >= 0) {
      list[index] = item;
    } else {
      list.add(item);
    }
    state = state.copyWith(selectedServices: list);
  }

  void removeService(String itemId) {
    state = state.copyWith(
      selectedServices:
          state.selectedServices.where((e) => e.id != itemId).toList(),
    );
  }

  void addOrUpdatePart(BilledItem item) {
    final list = List<BilledItem>.from(state.selectedParts);
    final index = list.indexWhere((e) => e.id == item.id);
    if (index >= 0) {
      list[index] = item;
    } else {
      list.add(item);
    }
    state = state.copyWith(selectedParts: list);
  }

  void removePart(String itemId) {
    state = state.copyWith(
      selectedParts:
          state.selectedParts.where((e) => e.id != itemId).toList(),
    );
  }

  void setPaymentMethod(PaymentMethod method) {
    state = state.copyWith(paymentMethod: method);
  }

  void setServiceRequirement(ServiceRequirement requirement) {
    state = state.copyWith(serviceRequirement: requirement);
  }

  Future<InvoiceModel> submitBill() async {
    final repo = ref.read(billingRepositoryProvider);
    final invoice = await repo.submitInvoice(state);
    ref.invalidate(allInvoicesProvider);
    return invoice;
  }

  void resetDraft() {
    state = BillDraft.initial();
  }
}

final billDraftProvider =
    NotifierProvider<BillDraftNotifier, BillDraft>(BillDraftNotifier.new);

final servicesCatalogProvider = FutureProvider<List<CatalogItem>>((ref) async {
  final repo = ref.watch(billingRepositoryProvider);
  return repo.getServicesCatalog();
});

final partsCatalogProvider = FutureProvider<List<CatalogItem>>((ref) async {
  final repo = ref.watch(billingRepositoryProvider);
  return repo.getPartsCatalog();
});

class CatalogSearchNotifier extends Notifier<String> {
  @override
  String build() => '';

  void setQuery(String q) => state = q;
  void clear() => state = '';
}

final catalogSearchQueryProvider =
    NotifierProvider<CatalogSearchNotifier, String>(CatalogSearchNotifier.new);

class InvoiceFilterNotifier extends Notifier<InvoiceStatus?> {
  @override
  InvoiceStatus? build() => null; // null means 'All Bills'

  void setFilter(InvoiceStatus? status) => state = status;
}

final invoiceFilterProvider =
    NotifierProvider<InvoiceFilterNotifier, InvoiceStatus?>(
  InvoiceFilterNotifier.new,
);

final allInvoicesProvider = FutureProvider<List<InvoiceModel>>((ref) async {
  final repo = ref.watch(billingRepositoryProvider);
  final filter = ref.watch(invoiceFilterProvider);
  return repo.getInvoices(status: filter);
});

