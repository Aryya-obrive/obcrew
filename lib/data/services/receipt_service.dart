import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ReceiptRow {
  final String label;
  final String value;

  const ReceiptRow({required this.label, required this.value});

  Map<String, String> toMap() => {'label': label, 'value': value};
}

class ReceiptData {
  final String title;
  final String referenceId;
  final List<ReceiptRow> rows;
  final String totalLabel;
  final String totalValue;
  final String shareText;

  const ReceiptData({
    required this.title,
    required this.referenceId,
    required this.rows,
    required this.totalLabel,
    required this.totalValue,
    required this.shareText,
  });

  Map<String, dynamic> toMap() => {
        'title': title,
        'referenceId': referenceId,
        'rows': rows.map((r) => r.toMap()).toList(),
        'totalLabel': totalLabel,
        'totalValue': totalValue,
        'shareText': shareText,
      };
}

/// Generates and downloads PDF receipts to the device's Downloads folder and
/// opens the native OS share sheet (WhatsApp, social media, email, etc.).
class ReceiptService {
  static const MethodChannel _channel = MethodChannel('obcrew.app/receipt');

  static Future<void> downloadReceipt(
    BuildContext context,
    ReceiptData data,
  ) async {
    try {
      final savedLocation = await _channel.invokeMethod<String>(
        'downloadReceiptPdf',
        data.toMap(),
      );
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            savedLocation != null && savedLocation.isNotEmpty
                ? 'Receipt saved to $savedLocation'
                : 'Receipt PDF downloaded!',
          ),
          backgroundColor: const Color(0xFF1A817F),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not download receipt: $e'),
          backgroundColor: const Color(0xFFDC2626),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    }
  }

  static Future<void> shareReceipt(
    BuildContext context,
    ReceiptData data,
  ) async {
    try {
      await _channel.invokeMethod<bool>('shareReceiptPdf', data.toMap());
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not share receipt: $e'),
          backgroundColor: const Color(0xFFDC2626),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    }
  }
}
