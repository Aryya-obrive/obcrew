import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obcrew_app/domain/entities/mechanic/inventory_request_item.dart';
import 'package:obcrew_app/domain/entities/mechanic/mechanic_service_item.dart';
import 'package:obcrew_app/domain/entities/mechanic/service_history_record.dart';
import 'package:obcrew_app/providers/mechanic_services_provider.dart';
import 'package:obcrew_app/screens/mechanic/billing/invoice/invoice_details_screen.dart';
import 'package:obcrew_app/screens/mechanic/history/mechanic_history_screen.dart';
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

      // Switch to Completed tab (0 live bookings in unauthenticated test scope)
      await tester.tap(find.text('Completed (0)'));
      await tester.pumpAndSettle();

      // Switch to Cancelled tab
      await tester.tap(find.text('Cancelled (0)'));
      await tester.pumpAndSettle();

      expect(
        find.text('No cancelled requests. Everything is running smoothly!'),
        findsOneWidget,
      );
    });
  });

  group('MechanicHistoryScreen Widget Tests', () {
    testWidgets('renders history records with category filters and opens invoice',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            serviceHistoryProvider.overrideWith(
              () => _TestServiceHistoryNotifier(),
            ),
          ],
          child: const MaterialApp(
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

class _TestServiceHistoryNotifier extends ServiceHistoryNotifier {
  @override
  ServiceHistoryState build() {
    return ServiceHistoryState(
      activeCategory: ServiceHistoryCategory.all,
      allRecords: ServiceHistoryRecord.mockList(),
    );
  }
}

