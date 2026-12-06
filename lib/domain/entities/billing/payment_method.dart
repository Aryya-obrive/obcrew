import 'package:flutter/material.dart';

enum PaymentMethod {
  cash,
  upi,
  card;

  String get label {
    switch (this) {
      case PaymentMethod.cash:
        return 'Cash';
      case PaymentMethod.upi:
        return 'UPI';
      case PaymentMethod.card:
        return 'Card';
    }
  }

  IconData get icon {
    switch (this) {
      case PaymentMethod.cash:
        return Icons.payments_rounded;
      case PaymentMethod.upi:
        return Icons.account_balance_rounded;
      case PaymentMethod.card:
        return Icons.credit_card_rounded;
    }
  }
}

