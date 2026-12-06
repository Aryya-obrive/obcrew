import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../domain/entities/booking_models.dart';

/// Persistent storage service for mechanic repair quotation estimates.
/// Ensures quotes are never lost across refreshes, app restarts, or tab switches.
class QuotePersistenceService {
  static const String _keyPrefix = 'obcrew_quote_';

  /// In-memory cache for instant synchronous lookups
  static final Map<String, RepairQuoteResult> _memoryCache = {};

  /// Saves a submitted quote both in-memory and persistently in SharedPreferences
  static Future<void> saveQuote(String bookingId, RepairQuoteResult quote) async {
    _memoryCache[bookingId] = quote;
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonStr = jsonEncode(quote.toJson());
      await prefs.setString('$_keyPrefix$bookingId', jsonStr);
    } catch (_) {}
  }

  /// Retrieves a saved quote synchronously from in-memory cache
  static RepairQuoteResult? getQuoteSync(String bookingId) {
    return _memoryCache[bookingId];
  }

  /// Retrieves a saved quote from SharedPreferences and caches in memory
  static Future<RepairQuoteResult?> getQuote(String bookingId) async {
    if (_memoryCache.containsKey(bookingId)) {
      return _memoryCache[bookingId];
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('$_keyPrefix$bookingId');
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        final quote = RepairQuoteResult.fromJson(decoded);
        _memoryCache[bookingId] = quote;
        return quote;
      }
    } catch (_) {}
    return null;
  }
}
