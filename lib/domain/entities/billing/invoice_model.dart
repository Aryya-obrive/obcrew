import 'billed_item.dart';
import 'catalog_item.dart';
import 'customer_details.dart';
import 'payment_method.dart';
import 'vehicle_details.dart';

enum InvoiceStatus {
  paid,
  pending,
  cancelled;

  String get label {
    switch (this) {
      case InvoiceStatus.paid:
        return 'Paid';
      case InvoiceStatus.pending:
        return 'Pending';
      case InvoiceStatus.cancelled:
        return 'Cancelled';
    }
  }
}

class InvoiceModel {
  final String id;
  final String invoiceNumber;
  final CustomerDetails customer;
  final VehicleDetails vehicle;
  final String mechanicName;
  final String mechanicPhone;
  final List<BilledItem> services;
  final List<BilledItem> parts;
  final double subtotal;
  final double discount;
  final double gst;
  final double totalAmount;
  final PaymentMethod paymentMethod;
  final InvoiceStatus status;
  final String dateFormatted;

  const InvoiceModel({
    required this.id,
    required this.invoiceNumber,
    required this.customer,
    required this.vehicle,
    this.mechanicName = 'Amit Kumar',
    this.mechanicPhone = '+91 76006 20506',
    required this.services,
    required this.parts,
    required this.subtotal,
    required this.discount,
    required this.gst,
    required this.totalAmount,
    this.paymentMethod = PaymentMethod.cash,
    this.status = InvoiceStatus.paid,
    required this.dateFormatted,
  });

  String get formattedSubtotal => '₹ ${_formatCurrency(subtotal)}';
  String get formattedDiscount => '-₹ ${_formatCurrency(discount)}';
  String get formattedGst => '₹ ${_formatCurrency(gst)}';
  String get formattedTotal => '₹ ${_formatCurrency(totalAmount)}';

  InvoiceModel copyWith({
    String? id,
    String? invoiceNumber,
    CustomerDetails? customer,
    VehicleDetails? vehicle,
    String? mechanicName,
    String? mechanicPhone,
    List<BilledItem>? services,
    List<BilledItem>? parts,
    double? subtotal,
    double? discount,
    double? gst,
    double? totalAmount,
    PaymentMethod? paymentMethod,
    InvoiceStatus? status,
    String? dateFormatted,
  }) {
    return InvoiceModel(
      id: id ?? this.id,
      invoiceNumber: invoiceNumber ?? this.invoiceNumber,
      customer: customer ?? this.customer,
      vehicle: vehicle ?? this.vehicle,
      mechanicName: mechanicName ?? this.mechanicName,
      mechanicPhone: mechanicPhone ?? this.mechanicPhone,
      services: services ?? this.services,
      parts: parts ?? this.parts,
      subtotal: subtotal ?? this.subtotal,
      discount: discount ?? this.discount,
      gst: gst ?? this.gst,
      totalAmount: totalAmount ?? this.totalAmount,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      status: status ?? this.status,
      dateFormatted: dateFormatted ?? this.dateFormatted,
    );
  }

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

  factory InvoiceModel.mockDefault() {
    return InvoiceModel(
      id: 'inv_001',
      invoiceNumber: '#OBM-20261003-001',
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
      mechanicName: 'Amit Kumar',
      mechanicPhone: '+91 76006 20506',
      services: const [
        BilledItem(
          id: 'srv_1',
          catalogItemId: 'srv_01',
          name: 'Engine Oil Change',
          type: CatalogItemType.service,
          unitPrice: 800.0,
          quantity: 1,
          discountPercent: 0.0,
        ),
        BilledItem(
          id: 'srv_2',
          catalogItemId: 'srv_04',
          name: 'AC Service',
          type: CatalogItemType.service,
          unitPrice: 1200.0,
          quantity: 1,
          discountPercent: 0.0,
        ),
      ],
      parts: const [
        BilledItem(
          id: 'prt_1',
          catalogItemId: 'prt_01',
          name: 'Engine Oil (1L)',
          type: CatalogItemType.part,
          unitPrice: 450.0,
          quantity: 1,
          discountPercent: 0.0,
        ),
        BilledItem(
          id: 'prt_2',
          catalogItemId: 'prt_02',
          name: 'Oil Filter',
          type: CatalogItemType.part,
          unitPrice: 300.0,
          quantity: 1,
          discountPercent: 0.0,
        ),
        BilledItem(
          id: 'prt_3',
          catalogItemId: 'prt_03',
          name: 'Air Filter',
          type: CatalogItemType.part,
          unitPrice: 400.0,
          quantity: 1,
          discountPercent: 0.0,
        ),
      ],
      subtotal: 3150.0,
      discount: 150.0,
      gst: 540.0,
      totalAmount: 3540.0,
      paymentMethod: PaymentMethod.cash,
      status: InvoiceStatus.paid,
      dateFormatted: '03 Oct 2026',
    );
  }
}
