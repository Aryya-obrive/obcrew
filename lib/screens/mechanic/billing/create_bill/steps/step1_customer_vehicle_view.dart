import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../domain/entities/billing/customer_details.dart';
import '../../../../../domain/entities/billing/vehicle_details.dart';
import '../../../../../providers/billing_provider.dart';

class Step1CustomerVehicleView extends ConsumerStatefulWidget {
  final VoidCallback onNext;

  const Step1CustomerVehicleView({
    super.key,
    required this.onNext,
  });

  @override
  ConsumerState<Step1CustomerVehicleView> createState() =>
      _Step1CustomerVehicleViewState();
}

class _Step1CustomerVehicleViewState
    extends ConsumerState<Step1CustomerVehicleView> {
  late TextEditingController _searchController;
  late TextEditingController _vehicleNumberController;
  late TextEditingController _kmController;

  List<String> _brands = [];
  List<String> _models = [];
  List<String> _fuelTypes = [];
  List<String> _years = [];

  bool _isLoadingDropdowns = true;

  @override
  void initState() {
    super.initState();
    final draft = ref.read(billDraftProvider);
    _searchController = TextEditingController();
    _vehicleNumberController =
        TextEditingController(text: draft.vehicle.vehicleNumber);
    _kmController =
        TextEditingController(text: draft.vehicle.currentKm ?? '');

    _loadDropdownData(draft.vehicle.category, draft.vehicle.brand);
  }

  Future<void> _loadDropdownData(
    VehicleCategory category,
    String? currentBrand,
  ) async {
    final repo = ref.read(billingRepositoryProvider);
    final brands = await repo.getVehicleBrands(category);
    final fuelTypes = await repo.getFuelTypes();
    final years = await repo.getVehicleYears();

    final brandToUse = currentBrand != null && brands.contains(currentBrand)
        ? currentBrand
        : brands.first;

    final models = await repo.getVehicleModels(category, brandToUse);

    if (mounted) {
      setState(() {
        _brands = brands;
        _models = models;
        _fuelTypes = fuelTypes;
        _years = years;
        _isLoadingDropdowns = false;
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _vehicleNumberController.dispose();
    _kmController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final draft = ref.watch(billDraftProvider);
    final selectedCustomer = draft.customer ?? CustomerDetails.mock();
    final vehicle = draft.vehicle;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Section 1: Customer Details ──────────────────────────────────
          const Text(
            'Customer Details',
            style: TextStyle(
              fontFamily: 'HelveticaNeue',
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: Color(0xFF2A2720),
              letterSpacing: 0.2,
            ),
          ),
          const SizedBox(height: 10),

          // Search Row: Input + Scanner Icon
          Row(
            children: [
              Expanded(
                child: Container(
                  height: 48,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFA3B197), width: 1.1),
                  ),
                  child: TextField(
                    controller: _searchController,
                    style: const TextStyle(
                      fontFamily: 'HelveticaNeue',
                      fontSize: 11.5,
                      color: Color(0xFF263431),
                    ),
                    decoration: const InputDecoration(
                      hintText: 'Search customer by name or number',
                      hintStyle: TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 11,
                        color: Color(0xFF78857F),
                      ),
                      prefixIcon: Icon(
                        Icons.search_rounded,
                        color: Color(0xFF78857F),
                        size: 20,
                      ),
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFA3B197), width: 1.1),
                ),
                child: IconButton(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Vehicle / Number Plate scanner opened'),
                        backgroundColor: Color(0xFF2A2720),
                      ),
                    );
                  },
                  icon: const Icon(
                    Icons.qr_code_scanner_rounded,
                    color: Color(0xFF2A2720),
                    size: 22,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Selected Customer Card
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: const Color(0xFF2A2720).withValues(alpha: 0.35),
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF2A2720).withValues(alpha: 0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: const BoxDecoration(
                    color: Color(0xFF2A2720),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.emoji_events_rounded,
                    color: Color(0xFFE99A35),
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        selectedCustomer.name,
                        style: const TextStyle(
                          fontFamily: 'HelveticaNeue',
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF2A2720),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        selectedCustomer.phoneNumber,
                        style: const TextStyle(
                          fontFamily: 'HelveticaNeue',
                          fontSize: 10.5,
                          color: Color(0xFF78857F),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF2A2720),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'Select',
                    style: TextStyle(
                      fontFamily: 'HelveticaNeue',
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),

          // ── Section 2: Vehicle Details ───────────────────────────────────
          const Text(
            'Vehicle Details',
            style: TextStyle(
              fontFamily: 'HelveticaNeue',
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: Color(0xFF2A2720),
              letterSpacing: 0.2,
            ),
          ),
          const SizedBox(height: 12),

          // Vehicle Type Segmented Control (Car / Bike)
          Row(
            children: [
              Expanded(
                child: _buildCategoryPill(
                  label: 'Car',
                  isSelected: vehicle.category == VehicleCategory.car,
                  onTap: () async {
                    ref
                        .read(billDraftProvider.notifier)
                        .updateVehicleCategory(VehicleCategory.car);
                    await _loadDropdownData(VehicleCategory.car, null);
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildCategoryPill(
                  label: 'Bike',
                  isSelected: vehicle.category == VehicleCategory.bike,
                  onTap: () async {
                    ref
                        .read(billDraftProvider.notifier)
                        .updateVehicleCategory(VehicleCategory.bike);
                    await _loadDropdownData(VehicleCategory.bike, null);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Vehicle Number
          _buildTextField(
            controller: _vehicleNumberController,
            hint: 'Vehicle Number',
            textCapitalization: TextCapitalization.characters,
            onChanged: (val) => ref
                .read(billDraftProvider.notifier)
                .updateVehicleNumber(val.toUpperCase()),
          ),
          const SizedBox(height: 12),

          // Brand Dropdown
          if (_isLoadingDropdowns)
            const Center(child: CircularProgressIndicator(color: Color(0xFF2A2720)))
          else ...[
            _buildDropdown(
              value: _brands.contains(vehicle.brand) ? vehicle.brand : _brands.firstOrNull,
              hint: 'Brand',
              items: _brands,
              onChanged: (val) async {
                if (val != null) {
                  ref.read(billDraftProvider.notifier).updateBrand(val);
                  final models = await ref
                      .read(billingRepositoryProvider)
                      .getVehicleModels(vehicle.category, val);
                  setState(() {
                    _models = models;
                  });
                }
              },
            ),
            const SizedBox(height: 12),

            // Model Dropdown
            _buildDropdown(
              value: _models.contains(vehicle.model) ? vehicle.model : _models.firstOrNull,
              hint: 'Model',
              items: _models,
              onChanged: (val) {
                if (val != null) {
                  ref.read(billDraftProvider.notifier).updateModel(val);
                }
              },
            ),
            const SizedBox(height: 12),

            // Split Row: Fuel Type & Year
            Row(
              children: [
                Expanded(
                  child: _buildDropdown(
                    value: _fuelTypes.contains(vehicle.fuelType)
                        ? vehicle.fuelType
                        : _fuelTypes.firstOrNull,
                    hint: 'Fuel Type',
                    items: _fuelTypes,
                    onChanged: (val) {
                      if (val != null) {
                        ref.read(billDraftProvider.notifier).updateFuelType(val);
                      }
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildDropdown(
                    value: _years.contains(vehicle.year)
                        ? vehicle.year
                        : _years.firstOrNull,
                    hint: 'Year',
                    items: _years,
                    onChanged: (val) {
                      if (val != null) {
                        ref.read(billDraftProvider.notifier).updateYear(val);
                      }
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Current km (Optional)
            _buildTextField(
              controller: _kmController,
              hint: 'Current km (Optional)',
              keyboardType: TextInputType.number,
              onChanged: (val) =>
                  ref.read(billDraftProvider.notifier).updateCurrentKm(val),
            ),
          ],
          const SizedBox(height: 32),

          // Next CTA
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: () {
                if (_vehicleNumberController.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Please enter a vehicle number'),
                      backgroundColor: Color(0xFFD94B45),
                    ),
                  );
                  return;
                }
                widget.onNext();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFD5E24A),
                foregroundColor: const Color(0xFF2A2720),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 0,
              ),
              child: const Text(
                'Next',
                style: TextStyle(
                  fontFamily: 'HelveticaNeue',
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF2A2720),
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildCategoryPill({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 44,
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF2A2720) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: const Color(0xFF2A2720),
            width: 1.2,
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'HelveticaNeue',
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: isSelected ? Colors.white : const Color(0xFF2A2720),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    TextInputType keyboardType = TextInputType.text,
    TextCapitalization textCapitalization = TextCapitalization.none,
    required ValueChanged<String> onChanged,
  }) {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFA3B197), width: 1.1),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      alignment: Alignment.center,
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        textCapitalization: textCapitalization,
        onChanged: onChanged,
        style: const TextStyle(
          fontFamily: 'HelveticaNeue',
          fontSize: 12,
          color: Color(0xFF263431),
        ),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(
            fontFamily: 'HelveticaNeue',
            fontSize: 11,
            color: Color(0xFF78857F),
          ),
          border: InputBorder.none,
          isDense: true,
        ),
      ),
    );
  }

  Widget _buildDropdown({
    required String? value,
    required String hint,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFA3B197), width: 1.1),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      alignment: Alignment.center,
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          hint: Text(
            hint,
            style: const TextStyle(
              fontFamily: 'HelveticaNeue',
              fontSize: 11,
              color: Color(0xFF78857F),
            ),
          ),
          isExpanded: true,
          icon: const Icon(Icons.keyboard_arrow_down, color: Color(0xFF78857F)),
          items: items.map((it) {
            return DropdownMenuItem(
              value: it,
              child: Text(
                it,
                style: const TextStyle(
                  fontFamily: 'HelveticaNeue',
                  fontSize: 12,
                  color: Color(0xFF263431),
                ),
              ),
            );
          }).toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }
}

