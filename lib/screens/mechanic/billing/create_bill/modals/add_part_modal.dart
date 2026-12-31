import 'package:flutter/material.dart';
import 'package:obcrew_app/core/theme/app_colors.dart';
import 'package:obcrew_app/core/widgets/liquid_glass_bottom_sheet.dart';
import '../../../../../domain/entities/billing/billed_item.dart';
import '../../../../../domain/entities/billing/catalog_item.dart';
import '../widgets/quantity_stepper.dart';

class AddPartModal extends StatefulWidget {
  final CatalogItem item;
  final ValueChanged<BilledItem> onAdd;
  final VoidCallback? onAddMore;

  const AddPartModal({
    super.key,
    required this.item,
    required this.onAdd,
    this.onAddMore,
  });

  static Future<void> show({
    required BuildContext context,
    required CatalogItem item,
    required ValueChanged<BilledItem> onAdd,
    VoidCallback? onAddMore,
  }) {
    return showLiquidGlassBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => AddPartModal(
        item: item,
        onAdd: onAdd,
        onAddMore: onAddMore,
      ),
    );
  }

  @override
  State<AddPartModal> createState() => _AddPartModalState();
}

class _AddPartModalState extends State<AddPartModal> {
  late TextEditingController _nameController;
  late TextEditingController _priceController;
  late String _selectedBrand;
  int _quantity = 1;
  double _discountPercent = 5.0;

  final List<String> _brands = const [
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
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.item.name);
    _priceController = TextEditingController(
      text: widget.item.suggestedPrice.toInt().toString(),
    );
    _selectedBrand = widget.item.suggestedBrand != null &&
            _brands.contains(widget.item.suggestedBrand)
        ? widget.item.suggestedBrand!
        : 'Castrol';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  double get _currentPrice {
    final parsed = double.tryParse(_priceController.text.trim());
    return parsed ?? widget.item.suggestedPrice;
  }

  double get _computedTotal {
    final gross = _currentPrice * _quantity;
    final discount = gross * (_discountPercent / 100.0);
    final total = gross - discount;
    return total > 0 ? total : 0.0;
  }

  BilledItem _buildBilledItem() {
    return BilledItem(
      id: 'prt_item_${DateTime.now().millisecondsSinceEpoch}',
      catalogItemId: widget.item.id,
      name: _nameController.text.trim().isNotEmpty
          ? _nameController.text.trim()
          : widget.item.name,
      type: CatalogItemType.part,
      brand: _selectedBrand,
      description: widget.item.description,
      unitPrice: _currentPrice,
      quantity: _quantity,
      discountPercent: _discountPercent,
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 18,
        bottom: bottomInset + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Bar
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Add Parts Item',
                  style: TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF2A2720),
                  ),
                ),
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: const Color(0xFFD94B45), width: 1.5),
                    ),
                    child: const Icon(
                      Icons.close,
                      size: 14,
                      color: Color(0xFFD94B45),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Mint Banner with Shield
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFFF0FDF4),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFDCFCE7), width: 1.2),
              ),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: const BoxDecoration(
                      color: Color(0xFFDCFCE7),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.verified_rounded,
                      color: Color(0xFF2A2720),
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      widget.item.name,
                      style: const TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF2A2720),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Part Name
            _buildFieldLabel('Part Name'),
            const SizedBox(height: 6),
            TextField(
              controller: _nameController,
              style: const TextStyle(
                fontFamily: 'HelveticaNeue',
                fontSize: 12,
                color: Color(0xFF263431),
              ),
              decoration: _inputDecoration(),
            ),
            const SizedBox(height: 14),

            // Brand Selector (Anchored Liquid Glass)
            _buildFieldLabel('Brand'),
            const SizedBox(height: 6),
            AnchoredGlassSelect<String>(
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              value: _selectedBrand,
              hint: 'Select brand',
              items: _brands,
              labelBuilder: (b) => b,
              onChanged: (val) {
                setState(() {
                  _selectedBrand = val;
                });
              },
              textStyle: const TextStyle(fontFamily: 'HelveticaNeue', fontSize: 12),
            ),
            const SizedBox(height: 14),

            // Row: Price & Quantity
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildFieldLabel('Price'),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _priceController,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setState(() {}),
                        style: const TextStyle(
                          fontFamily: 'HelveticaNeue',
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF2A2720),
                        ),
                        decoration: _inputDecoration(),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildFieldLabel('Quantity'),
                      const SizedBox(height: 6),
                      QuantityStepper(
                        value: _quantity,
                        onChanged: (val) {
                          setState(() {
                            _quantity = val;
                          });
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Discount
            _buildFieldLabel('Discount'),
            const SizedBox(height: 6),
            AnchoredGlassSelect<double>(
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              value: _discountPercent,
              hint: '0%',
              items: const [0.0, 5.0, 10.0, 15.0, 20.0],
              labelBuilder: (d) => '${d.toInt()}%',
              onChanged: (val) {
                setState(() {
                  _discountPercent = val;
                });
              },
              textStyle: const TextStyle(fontFamily: 'HelveticaNeue', fontSize: 12),
            ),
            const SizedBox(height: 22),

            // Action Buttons Row: [Add Part] & [Total - X Rs]
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      final billed = _buildBilledItem();
                      widget.onAdd(billed);
                      if (widget.onAddMore != null) {
                        widget.onAddMore!();
                      }
                      Navigator.pop(context);
                    },
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      side: const BorderSide(color: Color(0xFF2A2720), width: 1.2),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'Add Part',
                      style: TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF2A2720),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      final billed = _buildBilledItem();
                      widget.onAdd(billed);
                      Navigator.pop(context);
                    },
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      backgroundColor: const Color(0xFFD5E24A),
                      foregroundColor: const Color(0xFF2A2720),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      'Total - ${_computedTotal.round()} Rs',
                      style: const TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF2A2720),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFieldLabel(String label) {
    return Text(
      label,
      style: const TextStyle(
        fontFamily: 'HelveticaNeue',
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: Color(0xFF263431),
      ),
    );
  }

  InputDecoration _inputDecoration() {
    return InputDecoration(
      filled: true,
      fillColor: AppColors.formCard,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.formBorder, width: 1.0),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.formBorder, width: 1.0),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.brandContrast, width: 1.4),
      ),
    );
  }
}

