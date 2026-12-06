import 'package:flutter/material.dart';
import '../billing/billed_item.dart';
import '../billing/catalog_item.dart';
import '../billing/customer_details.dart';
import '../billing/invoice_model.dart';
import '../billing/payment_method.dart';
import '../billing/vehicle_details.dart';

enum ServiceHistoryCategory {
  all,
  services,
  repairs,
  inventory;

  String get label {
    switch (this) {
      case ServiceHistoryCategory.all:
        return 'All';
      case ServiceHistoryCategory.services:
        return 'Services';
      case ServiceHistoryCategory.repairs:
        return 'Repairs';
      case ServiceHistoryCategory.inventory:
        return 'Inventory';
    }
  }
}

class ServiceHistoryRecord {
  final String id;
  final String title;
  final String invoiceNumber;
  final String dateFormatted;
  final double amount;
  final String status;
  final ServiceHistoryCategory category;
  final IconData vehicleIcon;
  final InvoiceModel invoiceModel;

  const ServiceHistoryRecord({
    required this.id,
    required this.title,
    required this.invoiceNumber,
    required this.dateFormatted,
    required this.amount,
    this.status = 'Service Completed',
    required this.category,
    this.vehicleIcon = Icons.directions_car_rounded,
    required this.invoiceModel,
  });

  String get formattedPrice => '₹${amount.toInt().toString().replaceAllMapped(
        RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
        (Match m) => '${m[1]},',
      )}';

  static List<ServiceHistoryRecord> mockList() {
    return [
      ServiceHistoryRecord(
        id: 'hist_001',
        title: 'Car Service & Repair',
        invoiceNumber: 'Invoice #INV-1024',
        dateFormatted: '24 Oct 2026',
        amount: 2450.0,
        category: ServiceHistoryCategory.services,
        invoiceModel: InvoiceModel(
          id: 'INV-1024',
          invoiceNumber: 'INV-1024',
          customer: const CustomerDetails(
            id: 'cust_1024',
            name: 'Rahul Sharma',
            phoneNumber: '+91 98765 43210',
            email: 'rahul.sharma@gmail.com',
            isVerified: true,
            rewardTier: 'Gold Partner',
          ),
          vehicle: const VehicleDetails(
            brand: 'Toyota',
            model: 'Camry',
            vehicleNumber: 'MH 01 AB 1234',
            category: VehicleCategory.car,
            fuelType: 'Petrol',
            year: '2022',
            currentKm: '34,200 km',
          ),
          mechanicName: 'Amit Kumar',
          mechanicPhone: '+91 76006 20506',
          services: const [
            BilledItem(
              id: 'srv_cs_01',
              catalogItemId: 'srv_01',
              name: 'Car Service & Repair',
              type: CatalogItemType.service,
              quantity: 1,
              unitPrice: 1650.0,
            ),
          ],
          parts: const [
            BilledItem(
              id: 'part_cs_01',
              catalogItemId: 'part_01',
              name: 'Engine Oil Filter',
              type: CatalogItemType.part,
              quantity: 1,
              unitPrice: 428.0,
            ),
          ],
          subtotal: 2078.0,
          discount: 0.0,
          gst: 372.0,
          totalAmount: 2450.0,
          paymentMethod: PaymentMethod.upi,
          status: InvoiceStatus.paid,
          dateFormatted: '24 Oct 2026, 04:30 PM',
        ),
      ),
      ServiceHistoryRecord(
        id: 'hist_002',
        title: 'General Service',
        invoiceNumber: 'Invoice #INV-0956',
        dateFormatted: '12 Aug 2026',
        amount: 2100.0,
        category: ServiceHistoryCategory.services,
        invoiceModel: InvoiceModel(
          id: 'INV-0956',
          invoiceNumber: 'INV-0956',
          customer: const CustomerDetails(
            id: 'cust_0956',
            name: 'Vikram Joshi',
            phoneNumber: '+91 98450 12345',
            email: 'vikram.j@gmail.com',
            isVerified: true,
            rewardTier: 'Silver Partner',
          ),
          vehicle: const VehicleDetails(
            brand: 'Hyundai',
            model: 'i20',
            vehicleNumber: 'KA 05 AB 1204',
            category: VehicleCategory.car,
            fuelType: 'Diesel',
            year: '2021',
            currentKm: '28,150 km',
          ),
          mechanicName: 'Amit Kumar',
          mechanicPhone: '+91 76006 20506',
          services: const [
            BilledItem(
              id: 'srv_gen_01',
              catalogItemId: 'srv_02',
              name: 'General Service & Inspection',
              type: CatalogItemType.service,
              quantity: 1,
              unitPrice: 1400.0,
            ),
          ],
          parts: const [
            BilledItem(
              id: 'part_gen_01',
              catalogItemId: 'part_02',
              name: 'Castrol 5W-40 Synthetic Oil',
              type: CatalogItemType.part,
              quantity: 1,
              unitPrice: 380.0,
            ),
          ],
          subtotal: 1780.0,
          discount: 0.0,
          gst: 320.0,
          totalAmount: 2100.0,
          paymentMethod: PaymentMethod.cash,
          status: InvoiceStatus.paid,
          dateFormatted: '12 Aug 2026, 02:15 PM',
        ),
      ),
      ServiceHistoryRecord(
        id: 'hist_003',
        title: 'AC Service',
        invoiceNumber: 'Invoice #INV-0873',
        dateFormatted: '18 Jun 2026',
        amount: 1800.0,
        category: ServiceHistoryCategory.repairs,
        invoiceModel: InvoiceModel(
          id: 'INV-0873',
          invoiceNumber: 'INV-0873',
          customer: const CustomerDetails(
            id: 'cust_0873',
            name: 'Ananya Sharma',
            phoneNumber: '+91 98860 54321',
            email: 'ananya.s@gmail.com',
            isVerified: true,
            rewardTier: 'Platinum Partner',
          ),
          vehicle: const VehicleDetails(
            brand: 'Honda',
            model: 'City',
            vehicleNumber: 'KA 03 XY 3419',
            category: VehicleCategory.car,
            fuelType: 'Petrol',
            year: '2020',
            currentKm: '41,000 km',
          ),
          mechanicName: 'Amit Kumar',
          mechanicPhone: '+91 76006 20506',
          services: const [
            BilledItem(
              id: 'srv_ac_01',
              catalogItemId: 'srv_03',
              name: 'AC Gas Refill & Coil Clean',
              type: CatalogItemType.service,
              quantity: 1,
              unitPrice: 1250.0,
            ),
          ],
          parts: const [
            BilledItem(
              id: 'part_ac_01',
              catalogItemId: 'part_03',
              name: 'R134a AC Gas Canister',
              type: CatalogItemType.part,
              quantity: 1,
              unitPrice: 275.0,
            ),
          ],
          subtotal: 1525.0,
          discount: 0.0,
          gst: 275.0,
          totalAmount: 1800.0,
          paymentMethod: PaymentMethod.card,
          status: InvoiceStatus.paid,
          dateFormatted: '18 Jun 2026, 11:45 AM',
        ),
      ),
      ServiceHistoryRecord(
        id: 'hist_004',
        title: 'OEM Brake Pads Dispatch',
        invoiceNumber: 'Invoice #INV-0761',
        dateFormatted: '02 May 2026',
        amount: 1250.0,
        category: ServiceHistoryCategory.inventory,
        vehicleIcon: Icons.inventory_2_rounded,
        invoiceModel: InvoiceModel(
          id: 'INV-0761',
          invoiceNumber: 'INV-0761',
          customer: const CustomerDetails(
            id: 'cust_0761',
            name: 'Karan Mehra',
            phoneNumber: '+91 98220 11223',
            email: 'karan.m@gmail.com',
            isVerified: true,
            rewardTier: 'Silver Partner',
          ),
          vehicle: const VehicleDetails(
            brand: 'Maruti Suzuki',
            model: 'Swift',
            vehicleNumber: 'MH 14 PQ 9012',
            category: VehicleCategory.car,
            fuelType: 'Petrol',
            year: '2019',
            currentKm: '55,000 km',
          ),
          mechanicName: 'Amit Kumar',
          mechanicPhone: '+91 76006 20506',
          services: const [],
          parts: const [
            BilledItem(
              id: 'part_inv_01',
              catalogItemId: 'part_04',
              name: 'Bosch Front Brake Pads',
              type: CatalogItemType.part,
              quantity: 1,
              unitPrice: 1060.0,
            ),
          ],
          subtotal: 1060.0,
          discount: 0.0,
          gst: 190.0,
          totalAmount: 1250.0,
          paymentMethod: PaymentMethod.upi,
          status: InvoiceStatus.paid,
          dateFormatted: '02 May 2026, 05:10 PM',
        ),
      ),
    ];
  }
}

