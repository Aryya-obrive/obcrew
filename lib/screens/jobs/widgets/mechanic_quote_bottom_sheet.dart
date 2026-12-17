import 'package:flutter/material.dart';
import 'package:obcrew_app/core/widgets/liquid_glass_bottom_sheet.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../domain/entities/booking_models.dart';
import '../../../../providers/booking_provider.dart';

/// Shows an interactive bottom sheet for creating and submitting a repair quote
/// (POST /mechanic/quote/:bookingId/submit).
Future<RepairQuoteResult?> showMechanicQuoteBottomSheet(
  BuildContext context, {
  required String bookingId,
  required String bookingCode,
}) async {
  return showLiquidGlassBottomSheet<RepairQuoteResult>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => _MechanicQuoteSheet(
      bookingId: bookingId,
      bookingCode: bookingCode,
    ),
  );
}

class _QuoteItemEntry {
  final TextEditingController titleController;
  final TextEditingController priceController;
  bool isSparePart;
  int quantity;

  _QuoteItemEntry({
    required String title,
    this.isSparePart = true,
    required double price,
    this.quantity = 1,
  })  : titleController = TextEditingController(text: title),
        priceController = TextEditingController(
          text: price > 0 ? price.toStringAsFixed(0) : '',
        );

  void dispose() {
    titleController.dispose();
    priceController.dispose();
  }

  double get unitPrice => double.tryParse(priceController.text.trim()) ?? 0.0;
  double get totalPrice => unitPrice * quantity;
}

class _MechanicQuoteSheet extends ConsumerStatefulWidget {
  final String bookingId;
  final String bookingCode;

  const _MechanicQuoteSheet({
    required this.bookingId,
    required this.bookingCode,
  });

  @override
  ConsumerState<_MechanicQuoteSheet> createState() =>
      _MechanicQuoteSheetState();
}

class _MechanicQuoteSheetState extends ConsumerState<_MechanicQuoteSheet> {
  final List<_QuoteItemEntry> _items = [];
  final TextEditingController _notesController = TextEditingController();
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    // Default initial items for mechanic breakdown intake
    _items.add(
      _QuoteItemEntry(
        title: 'Brake Pad Replacement',
        isSparePart: true,
        price: 600,
        quantity: 2,
      ),
    );
    _items.add(
      _QuoteItemEntry(
        title: 'Service & Labor Charge',
        isSparePart: false,
        price: 500,
        quantity: 1,
      ),
    );
  }

  @override
  void dispose() {
    for (final item in _items) {
      item.dispose();
    }
    _notesController.dispose();
    super.dispose();
  }

  double get _totalPartsCost => _items
      .where((i) => i.isSparePart)
      .fold(0.0, (sum, i) => sum + i.totalPrice);

  double get _totalLaborCost => _items
      .where((i) => !i.isSparePart)
      .fold(0.0, (sum, i) => sum + i.totalPrice);

  double get _totalAmount => _totalPartsCost + _totalLaborCost;

  void _addNewItem({bool isSparePart = true, double defaultPrice = 0, String? title}) {
    setState(() {
      _errorMessage = null;
      _items.add(
        _QuoteItemEntry(
          title: title ?? (isSparePart ? 'New Spare Part' : 'Labor Charge'),
          isSparePart: isSparePart,
          price: defaultPrice,
          quantity: 1,
        ),
      );
    });
  }

  void _removeItem(int index) {
    if (_items.length <= 1) {
      setState(() {
        _errorMessage = 'At least one quote item is required.';
      });
      return;
    }
    setState(() {
      _errorMessage = null;
      final removed = _items.removeAt(index);
      removed.dispose();
    });
  }

  Future<void> _handleSubmit() async {
    FocusScope.of(context).unfocus();
    setState(() => _errorMessage = null);

    // Validation
    final validItems = <QuoteItem>[];
    for (final entry in _items) {
      final title = entry.titleController.text.trim();
      final price = entry.unitPrice;
      if (title.isEmpty) {
        setState(() {
          _errorMessage = 'Please enter a description for all items.';
        });
        return;
      }
      if (price <= 0) {
        setState(() {
          _errorMessage = 'Please enter a valid price for "$title".';
        });
        return;
      }
      validItems.add(
        QuoteItem(
          title: title,
          isSparePart: entry.isSparePart,
          quantity: entry.quantity,
          unitPrice: price,
        ),
      );
    }

    if (validItems.isEmpty) return;

    setState(() => _isSubmitting = true);

    final submission = RepairQuoteSubmission(
      items: validItems,
      notes: _notesController.text.trim().isNotEmpty
          ? _notesController.text.trim()
          : null,
    );

    final result = await ref
        .read(activeBookingProvider.notifier)
        .submitQuote(widget.bookingId, submission);

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (result != null && result.success) {
      Navigator.pop(context, result);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Repair quote of ₹${result.totalQuoteAmount.toStringAsFixed(0)} submitted for customer approval.',
          ),
          backgroundColor: const Color(0xFF2A2720),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    } else {
      final err = ref.read(activeBookingProvider).errorMessage ??
          'Failed to submit repair quotation.';
      setState(() {
        _errorMessage = err;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.90,
      ),
      padding: EdgeInsets.fromLTRB(
        18,
        14,
        18,
        MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFA3B197),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Submit Repair Quote',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 18.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF2A2720),
                        letterSpacing: 0.3,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Itemize parts & labor for customer approval',
                      style: TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 10,
                        color: Color(0xFF78857F),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                flex: 2,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0x38839D92),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFB4E3DA)),
                  ),
                  child: Text(
                    widget.bookingCode.isNotEmpty ? widget.bookingCode : 'BOOKING',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'HelveticaNeue',
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF263431),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Quick Presets
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildQuickPresetChip('+ Brake Pad', true, 600),
                const SizedBox(width: 6),
                _buildQuickPresetChip('+ Engine Oil (3.5L)', true, 1400),
                const SizedBox(width: 6),
                _buildQuickPresetChip('+ Battery Jumpstart', false, 350),
                const SizedBox(width: 6),
                _buildQuickPresetChip('+ Puncture Fix', false, 250),
                const SizedBox(width: 6),
                _buildQuickPresetChip('+ General Labor', false, 500),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Scrollable item list and notes area
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Items
                  ...List.generate(_items.length, (i) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _buildItemRow(i),
                    );
                  }),

                  // Add Buttons Row
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _addNewItem(isSparePart: true),
                          icon: const Icon(Icons.add_shopping_cart_rounded, size: 15),
                          label: const Text(
                            'ADD PART',
                            style: TextStyle(
                              fontFamily: 'HelveticaNeue',
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF2A2720),
                            side: const BorderSide(color: Color(0xFF2A2720)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _addNewItem(isSparePart: false),
                          icon: const Icon(Icons.handyman_outlined, size: 15),
                          label: const Text(
                            'ADD LABOR',
                            style: TextStyle(
                              fontFamily: 'HelveticaNeue',
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF0284C7),
                            side: const BorderSide(color: Color(0xFF0284C7)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Notes TextField
                  TextField(
                    controller: _notesController,
                    style: const TextStyle(fontFamily: 'HelveticaNeue', fontSize: 11.5),
                    decoration: InputDecoration(
                      hintText: 'Notes for customer (e.g. OEM parts with 6-month warranty)...',
                      hintStyle: const TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 10.5,
                        color: Color(0xFF78857F),
                      ),
                      filled: true,
                      fillColor: const Color(0xFFD0DDD4),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFA3B197)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFA3B197)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFF2A2720), width: 1.2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),

          // Pinned Bottom Section: Cost Breakdown Card
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F9F6),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFCCEADE)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Parts: ₹${_totalPartsCost.toStringAsFixed(0)}  •  Labor: ₹${_totalLaborCost.toStringAsFixed(0)}',
                      style: const TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 10.5,
                        color: Color(0xFF78857F),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    const Text(
                      'ESTIMATED TOTAL',
                      style: TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 10,
                        color: Color(0xFF263431),
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                Text(
                  '₹ ${_totalAmount.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF2A2720),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),

          // Inline Error Banner
          if (_errorMessage != null) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFFCA5A5)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.error_outline_rounded, size: 16, color: Color(0xFFD94B45)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _errorMessage!,
                      style: const TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 10.5,
                        color: Color(0xFFD94B45),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],

          // Submit Button
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: _isSubmitting ? null : _handleSubmit,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFD5E24A),
                foregroundColor: const Color(0xFF2A2720),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
                elevation: 2,
              ),
              child: _isSubmitting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Color(0xFF2A2720),
                      ),
                    )
                  : const Text(
                      'SEND ESTIMATE TO CUSTOMER',
                      style: TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.4,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickPresetChip(String label, bool isSparePart, double price) {
    return InkWell(
      onTap: () {
        _addNewItem(
          title: label.replaceFirst('+ ', ''),
          isSparePart: isSparePart,
          defaultPrice: price,
        );
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: isSparePart ? const Color(0xFFECFDF5) : const Color(0xFFF0F9FF),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSparePart ? const Color(0xFFA7F3D0) : const Color(0xFFBAE6FD),
          ),
        ),
        child: Text(
          '$label (₹${price.toInt()})',
          style: TextStyle(
            fontFamily: 'HelveticaNeue',
            fontSize: 9.5,
            fontWeight: FontWeight.w600,
            color: isSparePart ? const Color(0xFF23865A) : const Color(0xFF0369A1),
          ),
        ),
      ),
    );
  }

  Widget _buildItemRow(int index) {
    final item = _items[index];
    final hasPriceError = item.priceController.text.trim().isNotEmpty && item.unitPrice <= 0;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: item.isSparePart ? const Color(0xFFD1FAE5) : const Color(0xFFE0F2FE),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Row: Type Indicator Chip + Title + Delete
          Row(
            children: [
              GestureDetector(
                onTap: () {
                  setState(() {
                    item.isSparePart = !item.isSparePart;
                    _errorMessage = null;
                  });
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3.5),
                  decoration: BoxDecoration(
                    color: item.isSparePart ? const Color(0xFF23865A) : const Color(0xFF0EA5E9),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    item.isSparePart ? 'PART' : 'LABOR',
                    style: const TextStyle(
                      fontFamily: 'HelveticaNeue',
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),

              // Title input
              Expanded(
                child: TextField(
                  controller: item.titleController,
                  style: const TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF2A2720),
                  ),
                  onChanged: (_) => setState(() => _errorMessage = null),
                  decoration: const InputDecoration(
                    hintText: 'Item / Service description',
                    hintStyle: TextStyle(
                      fontFamily: 'HelveticaNeue',
                      fontSize: 11,
                      color: Color(0xFF78857F),
                    ),
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(vertical: 4),
                    border: InputBorder.none,
                  ),
                ),
              ),

              // Delete button
              InkWell(
                onTap: () => _removeItem(index),
                borderRadius: BorderRadius.circular(14),
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(Icons.delete_outline_rounded, size: 18, color: Color(0xFF78857F)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Divider(height: 1, color: Color(0x38839D92)),
          const SizedBox(height: 6),

          // Bottom Row: Stepper (if part) + Price Input
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (item.isSparePart)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Qty: ',
                      style: TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 10,
                        color: Color(0xFF78857F),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    InkWell(
                      onTap: () {
                        if (item.quantity > 1) {
                          setState(() {
                            item.quantity--;
                            _errorMessage = null;
                          });
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: const Color(0x38839D92),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Icon(Icons.remove, size: 13, color: Color(0xFF78857F)),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 7),
                      child: Text(
                        '${item.quantity}',
                        style: const TextStyle(
                          fontFamily: 'HelveticaNeue',
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: () => setState(() {
                        item.quantity++;
                        _errorMessage = null;
                      }),
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: const Color(0x38839D92),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Icon(Icons.add, size: 13, color: Color(0xFF78857F)),
                      ),
                    ),
                  ],
                )
              else
                const Text(
                  'Service / Labor Charge',
                  style: TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 10,
                    color: Color(0xFF78857F),
                  ),
                ),

              // Unit price input
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Unit ₹',
                    style: TextStyle(
                      fontFamily: 'HelveticaNeue',
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF263431),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Container(
                    width: 78,
                    height: 28,
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFD0DDD4),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: hasPriceError
                            ? const Color(0xFFD94B45)
                            : (item.unitPrice > 0 ? const Color(0xFFB4E3DA) : const Color(0xFFA3B197)),
                      ),
                    ),
                    child: TextField(
                      controller: item.priceController,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setState(() => _errorMessage = null),
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF2A2720),
                      ),
                      decoration: const InputDecoration(
                        hintText: '0',
                        hintStyle: TextStyle(
                          fontFamily: 'HelveticaNeue',
                          fontSize: 11.5,
                          color: Color(0xFF78857F),
                        ),
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(vertical: 5),
                        border: InputBorder.none,
                      ),
                    ),
                  ),
                  if (item.isSparePart && item.quantity > 1) ...[
                    const SizedBox(width: 6),
                    Text(
                      '= ₹${item.totalPrice.toStringAsFixed(0)}',
                      style: const TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF78857F),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
