import 'package:flutter/material.dart';
import '../../../../domain/entities/mechanic/inventory_request_item.dart';

class InventoryPartCard extends StatelessWidget {
  final InventoryRequestItem item;
  final VoidCallback onToggleSelect;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;

  const InventoryPartCard({
    super.key,
    required this.item,
    required this.onToggleSelect,
    required this.onIncrement,
    required this.onDecrement,
  });

  @override
  Widget build(BuildContext context) {
    final isSelected = item.isSelected;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isSelected ? const Color(0xFFF6FBF9) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isSelected
              ? const Color(0xFF1A817F)
              : const Color(0xFFE2EFEA),
          width: isSelected ? 1.5 : 1.1,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1A817F).withValues(alpha: isSelected ? 0.06 : 0.03),
            blurRadius: isSelected ? 8 : 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              // Part Icon Container
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: isSelected
                      ? const Color(0xFFE6F5F1)
                      : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Icon(
                    item.iconData,
                    color: isSelected
                        ? const Color(0xFF1A817F)
                        : const Color(0xFF475569),
                    size: 22,
                  ),
                ),
              ),
              const SizedBox(width: 14),

              // Title & Subtitle
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      style: const TextStyle(
                        fontFamily: 'Microgramma',
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1A817F),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      item.subtitle,
                      style: const TextStyle(
                        fontFamily: 'Michroma',
                        fontSize: 9.5,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),

              // In Stock Badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0FDF4),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFB9F1DC)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: item.isInStock
                            ? const Color(0xFF1A817F)
                            : const Color(0xFFDC2626),
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      item.isInStock ? 'In Stock' : 'Out of Stock',
                      style: TextStyle(
                        fontFamily: 'Michroma',
                        fontSize: 8.5,
                        fontWeight: FontWeight.w700,
                        color: item.isInStock
                            ? const Color(0xFF1A817F)
                            : const Color(0xFFDC2626),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),

              // Selection Checkbox
              InkWell(
                onTap: onToggleSelect,
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? const Color(0xFF1A817F)
                        : Colors.white,
                    borderRadius: BorderRadius.circular(7),
                    border: Border.all(
                      color: isSelected
                          ? const Color(0xFF1A817F)
                          : const Color(0xFFCBD5E1),
                      width: 1.5,
                    ),
                  ),
                  child: isSelected
                      ? const Center(
                          child: Icon(
                            Icons.check_rounded,
                            size: 16,
                            color: Colors.white,
                          ),
                        )
                      : null,
                ),
              ),
            ],
          ),

          // Quantity Stepper (Visible when selected)
          if (isSelected) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFE2EFEA)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Order Quantity:',
                    style: TextStyle(
                      fontFamily: 'Michroma',
                      fontSize: 9.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1A817F),
                    ),
                  ),
                  Row(
                    children: [
                      _buildQuantityButton(
                        icon: Icons.remove_rounded,
                        onTap: onDecrement,
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                          '${item.quantity}',
                          style: const TextStyle(
                            fontFamily: 'Microgramma',
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF1A817F),
                          ),
                        ),
                      ),
                      _buildQuantityButton(
                        icon: Icons.add_rounded,
                        onTap: onIncrement,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildQuantityButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        width: 26,
        height: 26,
        decoration: BoxDecoration(
          color: const Color(0xFFE6F5F1),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Icon(
          icon,
          size: 15,
          color: const Color(0xFF1A817F),
        ),
      ),
    );
  }
}

