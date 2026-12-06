import 'package:flutter_test/flutter_test.dart';
import 'package:obcrew_app/data/services/crew_socket_service.dart';
import 'package:obcrew_app/domain/entities/booking_models.dart';

void main() {
  group('Module 6: Mechanic Repair Quotation Tests', () {
    test('MechanicCustomerContact parses backend response correctly', () {
      final json = {
        'success': true,
        'data': {
          'bookingCode': 'OB-240422',
          'status': 'ACCEPTED',
          'customer': {
            'name': 'Rahul Sharma',
            'phone': '+919876543210',
          },
          'mechanic': {
            'name': 'Mechanic Rajesh',
            'phone': '+916666622222',
          },
        },
      };

      final contact = MechanicCustomerContact.fromJson(json);
      expect(contact.bookingCode, 'OB-240422');
      expect(contact.status, 'ACCEPTED');
      expect(contact.customerName, 'Rahul Sharma');
      expect(contact.customerPhone, '+919876543210');
      expect(contact.mechanicName, 'Mechanic Rajesh');
      expect(contact.mechanicPhone, '+916666622222');
    });

    test('QuoteItem calculates total price properly', () {
      const part = QuoteItem(
        title: 'Brake Pad (Bosch)',
        isSparePart: true,
        quantity: 2,
        unitPrice: 600.0,
      );
      expect(part.totalPrice, 1200.0);

      const labor = QuoteItem(
        title: 'Brake Installation & Fluid Flush',
        isSparePart: false,
        quantity: 1,
        unitPrice: 500.0,
      );
      expect(labor.totalPrice, 500.0);
    });

    test('RepairQuoteSubmission computes totals and matches backend DTO schema', () {
      const submission = RepairQuoteSubmission(
        items: [
          QuoteItem(
            title: 'Brake Pad (Bosch)',
            isSparePart: true,
            quantity: 2,
            unitPrice: 600.0,
          ),
          QuoteItem(
            title: 'Labor Service',
            isSparePart: false,
            quantity: 1,
            unitPrice: 500.0,
          ),
        ],
        notes: 'Front axle pads replaced.',
      );

      expect(submission.totalPartsCost, 1200.0);
      expect(submission.totalLaborCost, 500.0);
      expect(submission.totalQuoteAmount, 1700.0);

      final json = submission.toJson();
      expect(json['items'], isA<List>());
      expect((json['items'] as List).length, 2);
      expect(json['laborCost'], 500.0);
      expect(json['partsCost'], 1200.0);
      expect(json['notes'], 'Front axle pads replaced.');
      expect(json['partsDescription'], contains('Brake Pad (Bosch) (x2)'));
    });

    test('RepairQuoteResult parses backend response correctly', () {
      final json = {
        'success': true,
        'quoteId': '090798bf-754e-425d-a376-8c633ace13a5',
        'totalPartsCost': 1200.0,
        'totalLaborCost': 500.0,
        'totalQuoteAmount': 1700.0,
        'status': 'PENDING_APPROVAL',
        'itemCount': 2,
        'otpExpiresAt': '2026-11-27T05:20:53.608Z',
      };

      final result = RepairQuoteResult.fromJson(json);
      expect(result.success, isTrue);
      expect(result.quoteId, '090798bf-754e-425d-a376-8c633ace13a5');
      expect(result.totalPartsCost, 1200.0);
      expect(result.totalLaborCost, 500.0);
      expect(result.totalQuoteAmount, 1700.0);
      expect(result.status, 'PENDING_APPROVAL');
      expect(result.itemCount, 2);
      expect(result.otpExpiresAt, isNotNull);
    });

    test('BookingItem quotation gates enforce state restrictions', () {
      const baseBooking = BookingItem(
        id: 'test-booking',
        status: BookingStatus.accepted,
        serviceType: BookingServiceType.mechanic,
        fare: BookingFare(estimatedFare: 500.0),
      );

      // ACCEPTED state: cannot quote
      expect(baseBooking.canQuote, isFalse);
      expect(baseBooking.hasSubmittedQuote, isFalse);

      // IN_PROGRESS state without quote: can quote
      final inProgressBooking = baseBooking.copyWith(status: BookingStatus.inProgress);
      expect(inProgressBooking.canQuote, isTrue);
      expect(inProgressBooking.hasSubmittedQuote, isFalse);

      // IN_PROGRESS state with quote: cannot re-quote, hasSubmittedQuote is true
      const quote = RepairQuoteResult(
        success: true,
        quoteId: 'quote-123',
        totalPartsCost: 1200.0,
        totalLaborCost: 500.0,
        totalQuoteAmount: 1700.0,
        status: 'PENDING_APPROVAL',
        itemCount: 2,
      );
      final quotedBooking = inProgressBooking.copyWith(activeQuote: quote);
      expect(quotedBooking.canQuote, isFalse);
      expect(quotedBooking.hasSubmittedQuote, isTrue);
      expect(quotedBooking.activeQuote?.totalQuoteAmount, 1700.0);
    });

    test('RepairQuoteResult toJson and fromJson are symmetric for persistence', () {
      const original = RepairQuoteResult(
        success: true,
        quoteId: 'quote-persistence-test',
        totalPartsCost: 1500.0,
        totalLaborCost: 600.0,
        totalQuoteAmount: 2100.0,
        status: 'PENDING_APPROVAL',
        itemCount: 3,
        message: 'Saved to local cache',
      );

      final json = original.toJson();
      final revived = RepairQuoteResult.fromJson(json);

      expect(revived.success, original.success);
      expect(revived.quoteId, original.quoteId);
      expect(revived.totalPartsCost, original.totalPartsCost);
      expect(revived.totalLaborCost, original.totalLaborCost);
      expect(revived.totalQuoteAmount, original.totalQuoteAmount);
      expect(revived.status, original.status);
      expect(revived.itemCount, original.itemCount);
      expect(revived.message, original.message);
    });

    test('BookingFare ignores REJECTED quote and falls back to estimatedFare', () {
      final rejectedFare = BookingFare.fromJson({
        'estimatedFare': 250.0,
        'finalFare': null,
        'quote': {
          'status': 'REJECTED',
          'totalAmount': 1800.0,
          'rejectionReason': 'Too expensive',
        },
      });
      expect(rejectedFare.finalFare, isNull);
      expect(rejectedFare.effectiveFare, 250.0);

      final approvedFare = BookingFare.fromJson({
        'estimatedFare': 250.0,
        'finalFare': null,
        'quote': {
          'status': 'APPROVED',
          'totalAmount': 1800.0,
        },
      });
      expect(approvedFare.finalFare, 1800.0);
      expect(approvedFare.effectiveFare, 1800.0);
    });

    test('Rejected quote allows revised quote submission and parses rejection alert', () {
      const rejectedQuote = RepairQuoteResult(
        success: true,
        quoteId: 'q-1',
        totalPartsCost: 1000.0,
        totalLaborCost: 500.0,
        totalQuoteAmount: 1500.0,
        status: 'REJECTED',
        itemCount: 2,
        rejectionReason: 'Too expensive',
      );
      const booking = BookingItem(
        id: 'bk-1',
        status: BookingStatus.inProgress,
        serviceType: BookingServiceType.mechanic,
        fare: BookingFare(estimatedFare: 250.0),
        activeQuote: rejectedQuote,
      );
      expect(booking.canQuote, isTrue);
      expect(rejectedQuote.isRejected, isTrue);

      final alert = parseQuoteStatusNotification({
        'type': 'QUOTE_REJECTED',
        'data': {
          'bookingId': 'bk-1',
          'status': 'REJECTED',
          'rejectionReason': 'Customer declined parts cost',
        },
      });
      expect(alert, isNotNull);
      expect(alert!.bookingId, 'bk-1');
      expect(alert.status, 'REJECTED');
      expect(alert.rejectionReason, 'Customer declined parts cost');
    });
  });
}
