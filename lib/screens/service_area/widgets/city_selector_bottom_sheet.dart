import 'package:flutter/material.dart';
import '../../../domain/entities/service_area_models.dart';

class CitySelectorBottomSheet extends StatelessWidget {
  final List<ServiceCity> cities;
  final ServiceCity? currentCity;
  final ValueChanged<ServiceCity> onSelectCity;

  const CitySelectorBottomSheet({
    super.key,
    required this.cities,
    required this.currentCity,
    required this.onSelectCity,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFA3B197),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 18),

          const Text(
            'Select Operational Region',
            style: TextStyle(
              fontFamily: 'HelveticaNeue',
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: Color(0xFF2A2720),
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Choose your active service hub to view coverage & dispatch zones.',
            style: TextStyle(
              fontFamily: 'HelveticaNeue',
              fontSize: 10.5,
              color: Color(0xFF78857F),
            ),
          ),
          const SizedBox(height: 16),

          ...cities.map((city) {
            final isSelected = city.id == currentCity?.id;
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: isSelected ? const Color(0x38839D92) : const Color(0xFFD0DDD4),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isSelected
                      ? const Color(0xFF2A2720)
                      : const Color(0xFFA3B197),
                  width: isSelected ? 1.4 : 1.0,
                ),
              ),
              child: ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                leading: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? const Color(0xFF2A2720)
                        : const Color(0x38839D92),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.location_on_rounded,
                    size: 18,
                    color: isSelected ? Colors.white : const Color(0xFF2A2720),
                  ),
                ),
                title: Text(
                  city.displayName,
                  style: TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 15,
                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                    color: isSelected
                        ? const Color(0xFF2A2720)
                        : const Color(0xFF263431),
                  ),
                ),
                trailing: isSelected
                    ? const Icon(
                        Icons.check_circle_rounded,
                        color: Color(0xFF2A2720),
                        size: 20,
                      )
                    : null,
                onTap: () {
                  onSelectCity(city);
                  Navigator.pop(context);
                },
              ),
            );
          }),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

