import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obcrew_app/domain/entities/mechanic/inventory_request_item.dart';
import 'package:obcrew_app/domain/entities/mechanic/mechanic_service_item.dart';
import 'package:obcrew_app/domain/entities/mechanic/service_history_record.dart';
import 'package:obcrew_app/screens/mechanic/billing/invoice/invoice_details_screen.dart';
import 'package:obcrew_app/screens/mechanic/history/mechanic_history_screen.dart';
import 'package:obcrew_app/screens/mechanic/inventory/mechanic_inventory_screen.dart';
import 'package:obcrew_app/screens/mechanic/services/mechanic_services_screen.dart';

void main() {
  group('Mechanic Three Screens - Unit & Domain Tests', () {
    test('MechanicServiceItem initializes mock list correctly', () {
      final list = MechanicServiceItem.mockList();
      expect(list.isNotEmpty, true);
      expect(list.first.id, '#SR-1024');
      expect(list.first.title, 'Car Service & Repair');
      expect(list.first.vehicleName, 'Toyota Camry');
      expect(list.first.vehiclePlate, 'MH 01 AB 1234');
      expect(list.first.status, ServiceRequestStatus.inProgress);
    });

    test('InventoryRequestItem default catalog has all required items', () {
      final catalog = InventoryRequestItem.defaultCatalog();
      final names = catalog.map((e) => e.name).toList();
      expect(names, contains('Brake Pads'));
      expect(names, contains('Engine Oil (5W-30)'));
      expect(names, contains('Air Filter'));
      expect(names, contains('Battery'));
      expect(names, contains('Windshield Wiper'));
    });

    test('ServiceHistoryRecord mock list contains reference invoices', () {
      final records = ServiceHistoryRecord.mockList();
      expect(records.length, greaterThanOrEqualTo(3));
      expect(records[0].invoiceNumber, 'Invoice #INV-1024');
      expect(records[0].amount, 2450.0);
      expect(records[1].invoiceNumber, 'Invoice #INV-0956');
      expect(records[1].amount, 2100.0);
      expect(records[2].invoiceNumber, 'Invoice #INV-0873');
      expect(records[2].amount, 1800.0);
    });
  });

  group('MechanicServicesScreen Widget Tests', () {
    testWidgets('renders all information from image in OBCrew design',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: MechanicServicesScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Title & Hero Banner
      expect(find.text('My Service'), findsOneWidget);
      expect(find.text('Your Vehicle\nOur Priority'), findsOneWidget);
      expect(
        find.text('Book, Track and Manage your service requests seamlessly.'),
        findsOneWidget,
      );

      // Filter Tabs
      expect(find.text('Active (1)'), findsOneWidget);
      expect(find.text('Completed (3)'), findsOneWidget);
      expect(find.text('Cancelled (0)'), findsOneWidget);

      // Active Service Card details
      expect(find.text('In Progress'), findsOneWidget);
      expect(find.text('#SR-1024'), findsOneWidget);
      expect(find.text('Car Service & Repair'), findsOneWidget);
      expect(find.text('Toyota Camry • MH 01 AB 1234'), findsOneWidget);

      // Stepper labels
      expect(find.text('Request Received'), findsOneWidget);
      expect(find.text('Service In Progress'), findsOneWidget);
      expect(find.text('Ready Soon'), findsOneWidget);

      // Estimated completion & CTA
      expect(find.textContaining('Today, 6:00 PM'), findsOneWidget);
      expect(find.text('Track Service'), findsOneWidget);

      // Quick Actions Section
      expect(find.text('Need a New Service?'), findsOneWidget);
      expect(find.text('Book a Service'), findsOneWidget);
      expect(find.text('Need Help?'), findsOneWidget);

      // Tap Track Service to open modal
      await tester.tap(find.text('Track Service'));
      await tester.pumpAndSettle();

      expect(find.text('Live Tracking Milestones'), findsOneWidget);
      expect(find.text('Contact Customer'), findsOneWidget);

      // Close modal
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
    });

    testWidgets('switches to Completed and Cancelled tabs cleanly',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: MechanicServicesScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Switch to Completed tab
      await tester.tap(find.text('Completed (3)'));
      await tester.pumpAndSettle();

      expect(find.text('Brake Pad Replacement'), findsOneWidget);
      expect(find.text('Periodic Maintenance & Oil Flush'), findsOneWidget);

      // Switch to Cancelled tab
      await tester.tap(find.text('Cancelled (0)'));
      await tester.pumpAndSettle();

      expect(
        find.text('No cancelled requests. Everything is running smoothly!'),
        findsOneWidget,
      );
    });
  });

  group('MechanicInventoryScreen Widget Tests', () {
    testWidgets('renders all required items, searches, selects, and submits',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: MechanicInventoryScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Title & Hero Banner
      expect(find.text('Inventory Request'), findsOneWidget);
      expect(find.text('Request Spare\nParts Instantly'), findsOneWidget);
      expect(find.text('Request New Inventory'), findsOneWidget);
      expect(find.text('Select the items you need'), findsOneWidget);

      // Parts List
      expect(find.text('Brake Pads'), findsOneWidget);
      expect(find.text('Engine Oil (5W-30)'), findsOneWidget);
      expect(find.text('Air Filter'), findsOneWidget);
      expect(find.text('Battery'), findsOneWidget);
      expect(find.text('Windshield Wiper'), findsOneWidget);

      // Search functionality
      await tester.enterText(find.byType(TextField), 'Battery');
      await tester.pumpAndSettle();

      expect(find.text('Battery'), findsOneWidget);
      expect(find.text('Brake Pads'), findsNothing);

      // Clear search
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();

      expect(find.text('Brake Pads'), findsOneWidget);

      // Select Brake Pads
      final checkboxFinder = find.byType(InkWell).at(4); // Select checkbox on Brake Pads
      await tester.tap(checkboxFinder);
      await tester.pumpAndSettle();

      // Submit button should now reflect item count
      expect(find.textContaining('Submit Request'), findsOneWidget);

      // Submit Request
      await tester.tap(find.textContaining('Submit Request'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pumpAndSettle();

      // Success Dialog appears
      expect(find.text('Inventory Request\nSubmitted!'), findsOneWidget);
      expect(find.text('Within 2 Hours'), findsOneWidget);

      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
    });
  });

  group('MechanicHistoryScreen Widget Tests', () {
    testWidgets('renders history records with category filters and opens invoice',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: MechanicHistoryScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Title & Hero
      expect(find.text('Service History'), findsOneWidget);
      expect(find.text('Your Service\nJourney'), findsOneWidget);

      // Category filter pills
      expect(find.text('All'), findsOneWidget);
      expect(find.text('Services'), findsOneWidget);
      expect(find.text('Repairs'), findsOneWidget);
      expect(find.text('Inventory'), findsOneWidget);

      // Records
      expect(find.text('Car Service & Repair'), findsOneWidget);
      expect(find.text('Invoice #INV-1024'), findsOneWidget);
      expect(find.text('₹2,450'), findsOneWidget);

      expect(find.text('General Service'), findsOneWidget);
      expect(find.text('Invoice #INV-0956'), findsOneWidget);
      expect(find.text('₹2,100'), findsOneWidget);

      expect(find.text('AC Service'), findsOneWidget);
      expect(find.text('Invoice #INV-0873'), findsOneWidget);
      expect(find.text('₹1,800'), findsOneWidget);

      // Bottom banner
      expect(find.text('View All Service History'), findsOneWidget);

      // Tap View Invoice on first item
      final viewInvoiceButtons = find.text('View Invoice');
      expect(viewInvoiceButtons, findsWidgets);

      await tester.tap(viewInvoiceButtons.first);
      await tester.pumpAndSettle();

      // Navigated to InvoiceDetailsScreen
      expect(find.byType(InvoiceDetailsScreen), findsOneWidget);
      expect(find.text('Invoice'), findsOneWidget);
      expect(find.text('Customer Details'), findsOneWidget);
    });
  });
}

