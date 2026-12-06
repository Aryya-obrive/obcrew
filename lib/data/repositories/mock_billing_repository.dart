import '../../domain/entities/billing/bill_draft.dart';
import '../../domain/entities/billing/catalog_item.dart';
import '../../domain/entities/billing/customer_details.dart';
import '../../domain/entities/billing/invoice_model.dart';
import '../../domain/entities/billing/vehicle_details.dart';
import '../../domain/repositories/billing_repository.dart';

class MockBillingRepository implements BillingRepository {
  final List<CustomerDetails> _customers = [
    const CustomerDetails(
      id: 'cust_001',
      name: 'Nikhil Pathak',
      phoneNumber: '+91 76006 20506',
      email: 'nikhil.pathak@gmail.com',
      isVerified: true,
      rewardTier: 'Gold Partner',
    ),
    const CustomerDetails(
      id: 'cust_002',
      name: 'Vikram Joshi',
      phoneNumber: '+91 98450 12345',
      email: 'vikram.j@gmail.com',
      isVerified: true,
      rewardTier: 'Silver Partner',
    ),
    const CustomerDetails(
      id: 'cust_003',
      name: 'Ananya Sharma',
      phoneNumber: '+91 98860 54321',
      email: 'ananya.s@gmail.com',
      isVerified: true,
      rewardTier: 'Platinum Partner',
    ),
  ];

  final List<InvoiceModel> _invoices = [
    InvoiceModel.mockDefault(),
    InvoiceModel.mockDefault().copyWith(
      id: 'inv_002',
      status: InvoiceStatus.pending,
    ),
    InvoiceModel.mockDefault().copyWith(
      id: 'inv_003',
      status: InvoiceStatus.cancelled,
    ),
  ];

  final List<CatalogItem> _services = const [
    // Popular Services
    CatalogItem(
      id: 'srv_01',
      name: 'Engine Oil Change',
      type: CatalogItemType.service,
      isPopular: true,
      minPrice: 500,
      maxPrice: 1000,
      suggestedPrice: 850,
      description: 'Engine Oil Change & Filter Replacement',
    ),
    CatalogItem(
      id: 'srv_02',
      name: 'Brake Pad Replacement',
      type: CatalogItemType.service,
      isPopular: true,
      minPrice: 800,
      maxPrice: 1500,
      suggestedPrice: 1200,
      description: 'Front & Rear Brake Pad replacement with cleaning',
    ),
    CatalogItem(
      id: 'srv_03',
      name: 'Air Filter Change',
      type: CatalogItemType.service,
      isPopular: true,
      minPrice: 500,
      maxPrice: 800,
      suggestedPrice: 650,
      description: 'Intake Air Filter Cleaning and Replacement',
    ),
    CatalogItem(
      id: 'srv_04',
      name: 'AC Services',
      type: CatalogItemType.service,
      isPopular: true,
      minPrice: 1500,
      maxPrice: 2500,
      suggestedPrice: 2000,
      description: 'AC Gas Refill, Condenser Cleaning, and Filter Check',
    ),
    // All Services
    CatalogItem(
      id: 'srv_05',
      name: 'General Services',
      type: CatalogItemType.service,
      isPopular: false,
      minPrice: 500,
      maxPrice: 1000,
      suggestedPrice: 800,
      description: 'Comprehensive 40-point vehicle inspection',
    ),
    CatalogItem(
      id: 'srv_06',
      name: 'Battery Check/Replacement',
      type: CatalogItemType.service,
      isPopular: false,
      minPrice: 800,
      maxPrice: 1500,
      suggestedPrice: 1100,
      description: 'Voltage, load test, terminal cleaning and replacement',
    ),
    CatalogItem(
      id: 'srv_07',
      name: 'Tyre Replacement',
      type: CatalogItemType.service,
      isPopular: false,
      minPrice: 500,
      maxPrice: 800,
      suggestedPrice: 600,
      description: 'Tyre mounting, puncture repair, balancing',
    ),
    CatalogItem(
      id: 'srv_08',
      name: 'Wheel Alignment',
      type: CatalogItemType.service,
      isPopular: false,
      minPrice: 1500,
      maxPrice: 2500,
      suggestedPrice: 1800,
      description: 'Laser 3D camber, caster, and toe alignment',
    ),
  ];

  final List<CatalogItem> _parts = const [
    // Popular Parts
    CatalogItem(
      id: 'prt_01',
      name: 'Engine Oil (1 L)',
      type: CatalogItemType.part,
      isPopular: true,
      minPrice: 500,
      maxPrice: 800,
      suggestedPrice: 850,
      suggestedBrand: 'Castrol',
      description: 'Synthetic 5W-40 Premium Engine Oil',
    ),
    CatalogItem(
      id: 'prt_02',
      name: 'Oil Filter',
      type: CatalogItemType.part,
      isPopular: true,
      minPrice: 500,
      maxPrice: 900,
      suggestedPrice: 650,
      suggestedBrand: 'Bosch',
      description: 'Spin-on OEM Grade Oil Filter',
    ),
    CatalogItem(
      id: 'prt_03',
      name: 'Air Filter',
      type: CatalogItemType.part,
      isPopular: true,
      minPrice: 300,
      maxPrice: 800,
      suggestedPrice: 550,
      suggestedBrand: 'Mann',
      description: 'High Flow Pleated Air Filter',
    ),
    CatalogItem(
      id: 'prt_04',
      name: 'Brake Pad (Set)',
      type: CatalogItemType.part,
      isPopular: true,
      minPrice: 800,
      maxPrice: 2500,
      suggestedPrice: 1400,
      suggestedBrand: 'Brembo',
      description: 'Ceramic Composite Low-Dust Brake Pads',
    ),
    // All Parts
    CatalogItem(
      id: 'prt_05',
      name: 'Coolant',
      type: CatalogItemType.part,
      isPopular: false,
      minPrice: 500,
      maxPrice: 1000,
      suggestedPrice: 750,
      suggestedBrand: 'Castrol',
      description: 'Pre-mixed Long Life Anti-freeze Radiator Coolant',
    ),
    CatalogItem(
      id: 'prt_06',
      name: 'Spark Plug',
      type: CatalogItemType.part,
      isPopular: false,
      minPrice: 800,
      maxPrice: 1500,
      suggestedPrice: 950,
      suggestedBrand: 'NGK',
      description: 'Iridium Laser Tip High Performance Spark Plug',
    ),
    CatalogItem(
      id: 'prt_07',
      name: 'Wiper Blade',
      type: CatalogItemType.part,
      isPopular: false,
      minPrice: 500,
      maxPrice: 800,
      suggestedPrice: 650,
      suggestedBrand: 'Bosch',
      description: 'All-Weather Aerodynamic Frameless Wiper Blade',
    ),
    CatalogItem(
      id: 'prt_08',
      name: 'Brake Disc',
      type: CatalogItemType.part,
      isPopular: false,
      minPrice: 1500,
      maxPrice: 2500,
      suggestedPrice: 2200,
      suggestedBrand: 'Brembo',
      description: 'Ventilated Rotor Disc for Front Wheels',
    ),
  ];

  @override
  Future<List<CustomerDetails>> searchCustomers(String query) async {
    final clean = query.trim().toLowerCase();
    if (clean.isEmpty) return _customers;
    return _customers.where((c) {
      return c.name.toLowerCase().contains(clean) ||
          c.phoneNumber.contains(clean);
    }).toList();
  }

  @override
  Future<List<CatalogItem>> getServicesCatalog() async => _services;

  @override
  Future<List<CatalogItem>> getPartsCatalog() async => _parts;

  @override
  Future<List<String>> getVehicleBrands(VehicleCategory category) async {
    if (category == VehicleCategory.car) {
      return const [
        'Hyundai',
        'Maruti Suzuki',
        'Tata',
        'Honda',
        'Toyota',
        'Kia',
        'Mahindra',
      ];
    } else {
      return const [
        'Royal Enfield',
        'Honda',
        'Yamaha',
        'Bajaj',
        'TVS',
        'KTM',
      ];
    }
  }

  @override
  Future<List<String>> getVehicleModels(
    VehicleCategory category,
    String brand,
  ) async {
    switch (brand.toLowerCase()) {
      case 'hyundai':
        return const ['Creta', 'Venue', 'i20', 'Verna', 'Tucson'];
      case 'maruti suzuki':
        return const ['Baleno', 'Swift', 'Brezza', 'Grand Vitara', 'Ertiga'];
      case 'tata':
        return const ['Nexon', 'Harrier', 'Punch', 'Safari', 'Altroz'];
      case 'honda':
        return category == VehicleCategory.car
            ? const ['City', 'Amaze', 'Elevate']
            : const ['Activa', 'Shine', 'CB350', 'Hornet'];
      case 'royal enfield':
        return const ['Classic 350', 'Hunter 350', 'Meteor 350', 'Himalayan'];
      default:
        return const ['Base Model', 'Standard Variant', 'Sport Top Model'];
    }
  }

  @override
  Future<List<String>> getFuelTypes() async => const [
        'Petrol',
        'Diesel',
        'CNG',
        'Electric',
        'Hybrid',
      ];

  @override
  Future<List<String>> getVehicleYears() async => const [
        '2025',
        '2024',
        '2023',
        '2022',
        '2021',
        '2020',
        '2019',
        '2018',
      ];

  @override
  Future<List<String>> getPartBrands() async => const [
        'Castrol',
        'Bosch',
        'Mobil',
        'Motul',
        'Shell',
        'Total',
        'Brembo',
        'NGK',
        'Mann',
      ];

  @override
  Future<InvoiceModel> submitInvoice(BillDraft draft) async {
    final customer = draft.customer ?? CustomerDetails.mock();
    final invoice = InvoiceModel(
      id: 'inv_${DateTime.now().millisecondsSinceEpoch}',
      invoiceNumber: '#OBM-${DateTime.now().year}${DateTime.now().month.toString().padLeft(2, '0')}${DateTime.now().day.toString().padLeft(2, '0')}-001',
      customer: customer,
      vehicle: draft.vehicle,
      mechanicName: 'Amit Kumar',
      mechanicPhone: '+91 76006 20506',
      services: draft.selectedServices,
      parts: draft.selectedParts,
      subtotal: draft.subtotal,
      discount: draft.totalDiscountAmount,
      gst: draft.gstAmount,
      totalAmount: draft.grandTotalWithGst,
      paymentMethod: draft.paymentMethod,
      status: InvoiceStatus.paid,
      dateFormatted: '03 Oct 2026',
    );
    _invoices.insert(0, invoice);
    return invoice;
  }

  @override
  Future<List<InvoiceModel>> getInvoices({InvoiceStatus? status}) async {
    if (status == null) return _invoices;
    return _invoices.where((inv) => inv.status == status).toList();
  }
}

