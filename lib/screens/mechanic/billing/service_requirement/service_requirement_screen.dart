import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../domain/entities/billing/service_requirement.dart';
import '../../../../providers/billing_provider.dart';

class ServiceRequirementScreen extends ConsumerStatefulWidget {
  const ServiceRequirementScreen({super.key});

  @override
  ConsumerState<ServiceRequirementScreen> createState() =>
      _ServiceRequirementScreenState();
}

class _ServiceRequirementScreenState
    extends ConsumerState<ServiceRequirementScreen> {
  final Set<String> _selected = {};
  late TextEditingController _notesController;

  @override
  void initState() {
    super.initState();
    final draft = ref.read(billDraftProvider);
    if (draft.serviceRequirement != null) {
      _selected.addAll(draft.serviceRequirement!.selectedCategories);
      _notesController = TextEditingController(
        text: draft.serviceRequirement!.additionalDetails ?? '',
      );
    } else {
      _notesController = TextEditingController();
    }
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  void _onCategoryToggled(String category, bool? isChecked) {
    setState(() {
      if (isChecked == true) {
        _selected.add(category);
      } else {
        _selected.remove(category);
      }
    });
  }

  void _onSaveAndAdd() {
    final req = ServiceRequirement(
      selectedCategories: _selected,
      additionalDetails: _notesController.text.trim().isNotEmpty
          ? _notesController.text.trim()
          : null,
    );
    ref.read(billDraftProvider.notifier).setServiceRequirement(req);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _selected.isNotEmpty
              ? '${_selected.length} repair requirement(s) added to bill'
              : 'Requirements updated',
        ),
        backgroundColor: const Color(0xFF2A2720),
      ),
    );

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFD0DDD4),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          color: const Color(0xFF2A2720),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Service Requirement',
          style: TextStyle(
            fontFamily: 'HelveticaNeue',
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Color(0xFF2A2720),
            letterSpacing: 0.5,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_alt_outlined, size: 22),
            color: const Color(0xFF2A2720),
            onPressed: () {},
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Heading
              const Text(
                'What needs to be repaired?',
                style: TextStyle(
                  fontFamily: 'HelveticaNeue',
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF2A2720),
                  letterSpacing: 0.2,
                ),
              ),
              const SizedBox(height: 14),

              // Checklist of 9 categories
              ...ServiceRequirement.availableCategories.map((cat) {
                final isChecked = _selected.contains(cat);
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: InkWell(
                    onTap: () => _onCategoryToggled(cat, !isChecked),
                    borderRadius: BorderRadius.circular(8),
                    child: Row(
                      children: [
                        Checkbox(
                          value: isChecked,
                          activeColor: const Color(0xFF2A2720),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(4),
                          ),
                          side: const BorderSide(
                            color: Color(0xFF78857F),
                            width: 1.2,
                          ),
                          onChanged: (val) => _onCategoryToggled(cat, val),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          cat,
                          style: TextStyle(
                            fontFamily: 'HelveticaNeue',
                            fontSize: 12,
                            fontWeight:
                                isChecked ? FontWeight.w700 : FontWeight.w500,
                            color: isChecked
                                ? const Color(0xFF2A2720)
                                : const Color(0xFF78857F),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
              const SizedBox(height: 20),

              // Subheading
              const Text(
                'Add more details (Optional)',
                style: TextStyle(
                  fontFamily: 'HelveticaNeue',
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF2A2720),
                ),
              ),
              const SizedBox(height: 8),

              // Text Area
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFA3B197), width: 1.1),
                ),
                child: TextField(
                  controller: _notesController,
                  maxLines: 4,
                  style: const TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 12,
                    color: Color(0xFF263431),
                  ),
                  decoration: const InputDecoration(
                    hintText: 'e.g. Engine Noise, Oil Leakage, AC not working',
                    hintStyle: TextStyle(
                      fontFamily: 'HelveticaNeue',
                      fontSize: 10.5,
                      color: Color(0xFF78857F),
                    ),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.all(14),
                  ),
                ),
              ),
              const SizedBox(height: 36),

              // Bottom Button: Add To Bill
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _onSaveAndAdd,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFD5E24A),
                    foregroundColor: const Color(0xFF2A2720),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 0,
                  ),
                  child: const Text(
                    'Add To Bill',
                    style: TextStyle(
                      fontFamily: 'HelveticaNeue',
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF2A2720),
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

