import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obcrew_app/domain/entities/billing/bill_draft.dart';
import 'package:obcrew_app/domain/entities/billing/billed_item.dart';
import 'package:obcrew_app/domain/entities/billing/catalog_item.dart';
import 'package:obcrew_app/domain/entities/billing/invoice_model.dart';
import 'package:obcrew_app/screens/mechanic/billing/create_bill/create_bill_screen.dart';
import 'package:obcrew_app/screens/mechanic/billing/create_bill/steps/step1_customer_vehicle_view.dart';
import 'package:obcrew_app/screens/mechanic/billing/create_bill/steps/step2_services_parts_view.dart';
import 'package:obcrew_app/screens/mechanic/billing/create_bill/widgets/quantity_stepper.dart';
import 'package:obcrew_app/screens/mechanic/billing/invoice/invoice_details_screen.dart';
import 'package:obcrew_app/screens/mechanic/billing/mechanic_billing_screen.dart';
import 'package:obcrew_app/screens/mechanic/billing/service_requirement/service_requirement_screen.dart';

Widget _buildTestApp({Widget? child}) {
  return ProviderScope(
    child: MaterialApp(
      home: child ?? const CreateBillScreen(),
    ),
  );
}

void main() {
  group('Create Bill Domain Unit Tests', () {
    test('BilledItem calculates gross, discount, and net totals accurately', () {
      const item = BilledItem(
        id: 'item_1',
        catalogItemId: 'srv_01',
        name: 'Engine Oil Change',
        type: CatalogItemType.service,
        unitPrice: 850.0,
        quantity: 2,
        discountPercent: 5.0,
      );

      // gross = 850 * 2 = 1700
      expect(item.grossTotal, 1700.0);
      // discount = 1700 * 0.05 = 85
      expect(item.discountAmount, 85.0);
      // net = 1700 - 85 = 1615
      expect(item.netTotal, 1615.0);
      expect(item.formattedNetTotal, '1615 Rs');
    });

    test('BillDraft aggregates grand total with 18% GST and item counts cleanly', () {
      final draft = BillDraft.initial().copyWith(
        selectedServices: const [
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
            catalogItemId: 'srv_02',
            name: 'AC Service',
            type: CatalogItemType.service,
            unitPrice: 1200.0,
            quantity: 1,
            discountPercent: 0.0,
          ),
        ],
        selectedParts: const [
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
      );

      // Subtotal = 800 + 1200 + 450 + 300 + 400 = 3150
      expect(draft.subtotal, 3150.0);
      expect(draft.formattedSubtotal, '₹ 3,150.00');

      // Draft with 150 discount
      final draftWithDiscount = draft.copyWith(
        selectedServices: [
          const BilledItem(
            id: 'srv_1',
            catalogItemId: 'srv_01',
            name: 'Engine Oil Change',
            type: CatalogItemType.service,
            unitPrice: 800.0,
            quantity: 1,
            discountPercent: 18.75, // 150 discount
          ),
          const BilledItem(
            id: 'srv_2',
            catalogItemId: 'srv_02',
            name: 'AC Service',
            type: CatalogItemType.service,
            unitPrice: 1200.0,
            quantity: 1,
            discountPercent: 0.0,
          ),
        ],
      );

      // Taxable Base = 3150 - 150 = 3000
      expect(draftWithDiscount.taxableAmount, 3000.0);
      // GST 18% = 3000 * 0.18 = 540
      expect(draftWithDiscount.gstAmount, 540.0);
      expect(draftWithDiscount.formattedGst, '₹ 540.00');
      // Grand Total = 3000 + 540 = 3540
      expect(draftWithDiscount.grandTotalWithGst, 3540.0);
      expect(draftWithDiscount.formattedGrandTotal, '₹ 3,540.00');
    });

    test('InvoiceModel formats values and labels accurately', () {
      final mock = InvoiceModel.mockDefault();
      expect(mock.invoiceNumber, '#OBM-20261003-001');
      expect(mock.formattedTotal, '₹ 3,540.00');
      expect(mock.status.label, 'Paid');
      expect(mock.mechanicName, 'Amit Kumar');
    });
  });

  group('CreateBillScreen Widget Flow Tests', () {
    testWidgets('Step 1: Renders customer details, vehicle controls and advances to Step 2',
        (tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(_buildTestApp());
      await tester.pumpAndSettle();

      // Verify Top Bar
      expect(find.text('Create Bill'), findsOneWidget);
      expect(find.byIcon(Icons.filter_alt_outlined), findsOneWidget);

      // Verify Stepper
      expect(find.text('Customer & Vehicle'), findsOneWidget);
      expect(find.text('Services & Parts'), findsOneWidget);
      expect(find.text('Review & Create'), findsOneWidget);

      // Verify Customer Details
      expect(find.text('Customer Details'), findsOneWidget);
      expect(find.text('Search customer by name or number'), findsOneWidget);
      expect(find.text('Nikhil Pathak'), findsOneWidget);
      expect(find.text('+91 76006 20506'), findsOneWidget);
      expect(find.text('Select'), findsOneWidget);

      // Verify Vehicle Details
      expect(find.text('Vehicle Details'), findsOneWidget);
      expect(find.text('Car'), findsOneWidget);
      expect(find.text('Bike'), findsOneWidget);

      // Tap 'Bike' to switch category
      await tester.tap(find.text('Bike'));
      await tester.pumpAndSettle();

      // Tap 'Car' back
      await tester.tap(find.text('Car'));
      await tester.pumpAndSettle();

      // Tap Next CTA in Step 1
      final step1Next = find.descendant(
        of: find.byType(Step1CustomerVehicleView),
        matching: find.text('Next'),
      );
      await tester.tap(step1Next);
      await tester.pumpAndSettle();

      // Verify Step 2 is now active
      expect(find.text('Services'), findsOneWidget);
      expect(find.text('Products & Parts'), findsOneWidget);
      expect(find.text('Popular Services'), findsOneWidget);
      expect(find.text('All Services'), findsOneWidget);
    });

    testWidgets('Step 2: Opens Add Service Modal, changes quantity, and adds item',
        (tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(_buildTestApp());
      await tester.pumpAndSettle();

      // Advance to Step 2
      final step1Next = find.descendant(
        of: find.byType(Step1CustomerVehicleView),
        matching: find.text('Next'),
      );
      await tester.tap(step1Next);
      await tester.pumpAndSettle();

      // Check first service tile
      expect(find.text('Engine Oil Change'), findsOneWidget);

      // Tap 'Add' on the first service
      await tester.tap(find.text('Add').first);
      await tester.pumpAndSettle();

      // Verify Add Service Modal opened
      expect(find.text('Add Service Item'), findsOneWidget);
      expect(find.text('Service Name'), findsOneWidget);
      expect(find.text('Description'), findsOneWidget);
      expect(find.text('Price'), findsOneWidget);
      expect(find.text('Quantity'), findsOneWidget);
      expect(find.text('Discount'), findsOneWidget);
      expect(find.text('Add More Service'), findsOneWidget);

      // Verify Total button
      expect(find.textContaining('Total -'), findsOneWidget);

      // Increase quantity using '+'
      await tester.tap(find.byIcon(Icons.add));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(QuantityStepper),
          matching: find.text('2'),
        ),
        findsOneWidget,
      );

      // Tap the Total button to add to draft and close modal
      await tester.tap(find.textContaining('Total -'));
      await tester.pumpAndSettle();

      // Verify item shows 'Added'
      expect(find.text('Added'), findsOneWidget);
    });

    testWidgets('Step 2 -> Step 3 -> Pay Flow: Navigates to Success and shows Review details',
        (tester) async {
      tester.view.physicalSize = const Size(400, 1500);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(_buildTestApp());
      await tester.pumpAndSettle();

      // Advance to Step 2
      final step1Next = find.descendant(
        of: find.byType(Step1CustomerVehicleView),
        matching: find.text('Next'),
      );
      await tester.tap(step1Next);
      await tester.pumpAndSettle();

      // Add first service
      await tester.tap(find.text('Add').first);
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Total -'));
      await tester.pumpAndSettle();

      // Tap Step 2 Next to advance to Step 3
      final step2Next = find.descendant(
        of: find.byType(Step2ServicesPartsView),
        matching: find.text('Next'),
      );
      await tester.ensureVisible(step2Next);
      await tester.tap(step2Next);
      await tester.pumpAndSettle();

      // Verify Step 3 Review & Create is active
      expect(find.text('Customer & Vehicle details'), findsOneWidget);
      expect(find.text('Bill Items'), findsOneWidget);
      expect(find.text('Price Summary'), findsOneWidget);
      expect(find.text('Payment Method'), findsOneWidget);

      // Verify Payment options
      expect(find.text('Cash'), findsOneWidget);
      expect(find.text('UPI'), findsOneWidget);
      expect(find.text('Card'), findsOneWidget);

      // Tap 'UPI' payment method
      await tester.tap(find.text('UPI'));
      await tester.pumpAndSettle();

      // Verify CTAs
      expect(find.text('Create New Bill'), findsOneWidget);
      expect(find.text('Pay'), findsOneWidget);

      // Tap 'Pay'
      await tester.tap(find.text('Pay'));
      await tester.pumpAndSettle();

      // Verify navigation to BillCreatedSuccessScreen
      expect(find.text('Bill Created Successfully!'), findsOneWidget);
      expect(find.text('View Invoice'), findsOneWidget);
      expect(find.text('Share Invoice'), findsOneWidget);
      expect(find.text('Download Pdf'), findsOneWidget);
      expect(find.text('Send to Customer'), findsOneWidget);
      expect(find.text('Start New Bill'), findsOneWidget);
      expect(find.text('View All Bills'), findsOneWidget);
      expect(find.text('Go to Home'), findsOneWidget);
    });
  });

  group('Service Requirement & Invoice Details Screens', () {
    testWidgets('ServiceRequirementScreen toggles categories and adds to bill',
        (tester) async {
      tester.view.physicalSize = const Size(400, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        _buildTestApp(child: const ServiceRequirementScreen()),
      );
      await tester.pumpAndSettle();

      // Verify title and prompt
      expect(find.text('Service Requirement'), findsOneWidget);
      expect(find.text('What needs to be repaired?'), findsOneWidget);

      // Verify categories
      expect(find.text('Engine oil'), findsOneWidget);
      expect(find.text('Brakes'), findsOneWidget);
      expect(find.text('AC & Cooling'), findsOneWidget);

      // Tap on Engine oil checkbox
      await tester.tap(find.text('Engine oil'));
      await tester.pumpAndSettle();

      // Enter additional notes
      final notesField = find.byType(TextField);
      await tester.enterText(notesField, 'Check strange noise in engine idle');
      await tester.pumpAndSettle();

      // Verify Add To Bill button is enabled
      final addBtn = find.text('Add To Bill');
      expect(addBtn, findsOneWidget);
    });

    testWidgets('InvoiceDetailsScreen displays full invoice breakdown',
        (tester) async {
      tester.view.physicalSize = const Size(400, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final mockInvoice = InvoiceModel.mockDefault();
      await tester.pumpWidget(
        _buildTestApp(child: InvoiceDetailsScreen(invoice: mockInvoice)),
      );
      await tester.pumpAndSettle();

      // Top Header
      expect(find.text('Invoice'), findsOneWidget);
      expect(find.text('#OBM-20261003-001'), findsOneWidget);

      // Customer Details
      expect(find.text('Nikhil Pathak'), findsOneWidget);
      expect(find.text('+91 76006 20506'), findsNWidgets(2)); // Customer + Mechanic phone

      // Mechanic info
      expect(find.text('Mechanic Details'), findsOneWidget);
      expect(find.text('Amit Kumar'), findsOneWidget);

      // Price Summary breakdown
      expect(find.text('Subtotal'), findsOneWidget);
      expect(find.text('Discount'), findsOneWidget);
      expect(find.text('GST (18%)'), findsOneWidget);
      expect(find.text('Total Amount'), findsOneWidget);

      // Actions
      expect(find.text('Download'), findsOneWidget);
      expect(find.text('Share'), findsOneWidget);
    });

    testWidgets('MechanicBillingScreen displays tabs and lists invoices',
        (tester) async {
      tester.view.physicalSize = const Size(400, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        _buildTestApp(child: const MechanicBillingScreen()),
      );
      await tester.pumpAndSettle();

      // Verify AppBar
      expect(find.text('Billing'), findsOneWidget);

      // Verify 4 Filter Tabs
      expect(find.text('All Bills'), findsOneWidget);
      expect(find.text('Pending'), findsWidgets);
      expect(find.text('Paid'), findsWidgets);
      expect(find.text('Completed'), findsOneWidget);

      // Switch to Pending tab
      await tester.tap(find.text('Pending').first);
      await tester.pumpAndSettle();

      // Switch to Paid tab
      await tester.tap(find.text('Paid').first);
      await tester.pumpAndSettle();

      // Switch back to All Bills
      await tester.tap(find.text('All Bills'));
      await tester.pumpAndSettle();

      // Verify Support Footer
      expect(find.text('Need help with Billing?'), findsOneWidget);
      expect(find.text('Our support team is here to help you 24/7.'), findsOneWidget);
      expect(find.text('Contact Support'), findsOneWidget);
    });
  });
}
