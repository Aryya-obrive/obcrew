import 'billed_item.dart';
import 'customer_details.dart';
import 'payment_method.dart';
import 'service_requirement.dart';
import 'vehicle_details.dart';

class BillDraft {
  final int currentStep;
  final CustomerDetails? customer;
  final VehicleDetails vehicle;
  final List<BilledItem> selectedServices;
  final List<BilledItem> selectedParts;
  final PaymentMethod paymentMethod;
  final ServiceRequirement? serviceRequirement;

  const BillDraft({
    this.currentStep = 0,
    this.customer,
    this.vehicle = const VehicleDetails(),
    this.selectedServices = const [],
    this.selectedParts = const [],
    this.paymentMethod = PaymentMethod.cash,
    this.serviceRequirement,
  });

  bool get isStep1Valid =>
      customer != null && vehicle.vehicleNumber.trim().isNotEmpty;

  bool get isStep2Valid =>
      selectedServices.isNotEmpty || selectedParts.isNotEmpty;

  double get grossServicesAmount => selectedServices.fold(
        0.0,
        (sum, item) => sum + item.grossTotal,
      );

  double get grossPartsAmount => selectedParts.fold(
        0.0,
        (sum, item) => sum + item.grossTotal,
      );

  double get subtotal => grossServicesAmount + grossPartsAmount;

  double get totalServicesAmount => selectedServices.fold(
        0.0,
        (sum, item) => sum + item.netTotal,
      );

  double get totalPartsAmount => selectedParts.fold(
        0.0,
        (sum, item) => sum + item.netTotal,
      );

  double get totalDiscountAmount {
    final serviceDiscount = selectedServices.fold(
      0.0,
      (sum, item) => sum + item.discountAmount,
    );
    final partsDiscount = selectedParts.fold(
      0.0,
      (sum, item) => sum + item.discountAmount,
    );
    return serviceDiscount + partsDiscount;
  }

  double get taxableAmount {
    final taxable = subtotal - totalDiscountAmount;
    return taxable > 0 ? taxable : 0.0;
  }

  double get gstAmount => taxableAmount * 0.18;

  double get grandTotalWithGst => taxableAmount + gstAmount;

  double get grandTotal => grandTotalWithGst > 0 ? grandTotalWithGst : (totalServicesAmount + totalPartsAmount);

  String get formattedSubtotal => '₹ ${_formatCurrency(subtotal)}';
  String get formattedDiscount => '-₹ ${_formatCurrency(totalDiscountAmount)}';
  String get formattedGst => '₹ ${_formatCurrency(gstAmount)}';
  String get formattedGrandTotal => '₹ ${_formatCurrency(grandTotalWithGst)}';

  static String _formatCurrency(double amount) {
    final str = amount.toStringAsFixed(2);
    final parts = str.split('.');
    String intPart = parts[0];
    if (intPart.length > 3) {
      final lastThree = intPart.substring(intPart.length - 3);
      final remaining = intPart.substring(0, intPart.length - 3);
      final formattedRemaining = remaining.replaceAllMapped(
        RegExp(r'(\d)(?=(\d{2})+(?!\d))'),
        (Match m) => '${m[1]},',
      );
      intPart = '$formattedRemaining,$lastThree';
    }
    return '$intPart.${parts[1]}';
  }

  int get totalItemsCount => selectedServices.length + selectedParts.length;

  BillDraft copyWith({
    int? currentStep,
    CustomerDetails? customer,
    VehicleDetails? vehicle,
    List<BilledItem>? selectedServices,
    List<BilledItem>? selectedParts,
    PaymentMethod? paymentMethod,
    ServiceRequirement? serviceRequirement,
  }) {
    return BillDraft(
      currentStep: currentStep ?? this.currentStep,
      customer: customer ?? this.customer,
      vehicle: vehicle ?? this.vehicle,
      selectedServices: selectedServices ?? this.selectedServices,
      selectedParts: selectedParts ?? this.selectedParts,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      serviceRequirement: serviceRequirement ?? this.serviceRequirement,
    );
  }

  factory BillDraft.initial() => BillDraft(
        customer: CustomerDetails.mock(),
        vehicle: const VehicleDetails(
          category: VehicleCategory.car,
          vehicleNumber: 'MH 12 AB 1234',
          brand: 'Maruti Suzuki',
          model: 'Baleno',
          fuelType: 'Petrol',
          year: '2022',
          currentKm: '28000',
        ),
      );
}

