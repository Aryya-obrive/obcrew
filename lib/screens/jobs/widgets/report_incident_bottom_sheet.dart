import 'package:flutter/material.dart';
import 'package:obcrew_app/core/theme/app_colors.dart';
import 'package:obcrew_app/core/widgets/liquid_glass_bottom_sheet.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../domain/entities/booking_models.dart';
import '../../../../providers/booking_provider.dart';

/// Shows an incident reporting sheet to file a safety or payment dispute directly to admin.
Future<IncidentReportResult?> showReportIncidentBottomSheet(
  BuildContext context, {
  required String bookingId,
  required String bookingCode,
}) async {
  return await showLiquidGlassBottomSheet<IncidentReportResult>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => _ReportIncidentSheet(
      bookingId: bookingId,
      bookingCode: bookingCode,
    ),
  );
}

class _ReportIncidentSheet extends ConsumerStatefulWidget {
  final String bookingId;
  final String bookingCode;

  const _ReportIncidentSheet({
    required this.bookingId,
    required this.bookingCode,
  });

  @override
  ConsumerState<_ReportIncidentSheet> createState() =>
      _ReportIncidentSheetState();
}

class _ReportIncidentSheetState extends ConsumerState<_ReportIncidentSheet> {
  IncidentType _selectedType = IncidentType.safetyConcern;
  final TextEditingController _descController = TextEditingController();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final GlobalKey _typePickerKey = GlobalKey();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _descController.dispose();
    super.dispose();
  }

  Future<void> _submitReport() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSubmitting = true);
    try {
      final result =
          await ref.read(activeBookingProvider.notifier).reportIncident(
                widget.bookingId,
                type: _selectedType.apiValue,
                description: _descController.text.trim(),
              );
      if (mounted) {
        Navigator.pop(context, result);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              result?.message ??
                  'Incident report submitted. Admin will review within 24-48 hours.',
              style: const TextStyle(fontFamily: 'HelveticaNeue', fontSize: 11),
            ),
            backgroundColor: const Color(0xFF2A2720),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
      }
    } on BookingException catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message),
            backgroundColor: const Color(0xFFD94B45),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to submit incident report: $e'),
            backgroundColor: const Color(0xFFD94B45),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 16,
        bottom: bottomInset + 20,
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Drag Handle
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFA3B197),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Report Incident (${widget.bookingCode})',
                    style: const TextStyle(
                      fontFamily: 'HelveticaNeue',
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFD94B45),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded,
                      color: Color(0xFF78857F), size: 20),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 6),

            // Info note
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0x38839D92),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFA3B197)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.shield_outlined,
                      color: Color(0xFF2A2720), size: 18),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Your report goes directly to the safety team and is reviewed within 24–48 hours.',
                      style: TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 10.5,
                        color: Color(0xFF78857F),
                        height: 1.3,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            const Text(
              'Incident Category',
              style: TextStyle(
                fontFamily: 'HelveticaNeue',
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: Color(0xFF2A2720),
              ),
            ),
            const SizedBox(height: 8),

            // Type Picker (Anchored Liquid Glass Menu)
            GestureDetector(
              key: _typePickerKey,
              onTap: () async {
                final chosen = await showAnchoredGlassMenu<IncidentType>(
                  context: context,
                  anchorKey: _typePickerKey,
                  width: 280,
                  maxHeight: 240,
                  builder: (menuCtx) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: IncidentType.values.map((type) {
                        final isSel = type == _selectedType;
                        return ListTile(
                          dense: true,
                          title: Text(
                            type.displayName,
                            style: TextStyle(
                              fontFamily: 'HelveticaNeue',
                              fontSize: 13,
                              fontWeight: isSel ? FontWeight.w700 : FontWeight.w500,
                              color: const Color(0xFF263431),
                            ),
                          ),
                          trailing: isSel
                              ? const Icon(
                                  Icons.check_rounded,
                                  size: 18,
                                  color: Color(0xFF2A2720),
                                )
                              : null,
                          onTap: () => Navigator.pop(menuCtx, type),
                        );
                      }).toList(),
                    ),
                  ),
                );
                if (chosen != null && mounted) {
                  setState(() => _selectedType = chosen);
                }
              },
              child: Container(
                height: 48,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFA3B197)),
                  color: Colors.white,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _selectedType.displayName,
                      style: const TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF263431),
                      ),
                    ),
                    const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: Color(0xFF2A2720),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            const Text(
              'Description of Incident',
              style: TextStyle(
                fontFamily: 'HelveticaNeue',
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: Color(0xFF2A2720),
              ),
            ),
            const SizedBox(height: 8),

            Container(
              decoration: AppColors.formCardDecoration(radius: 10),
              child: TextFormField(
                controller: _descController,
                maxLines: 4,
                validator: (val) {
                  if (val == null || val.trim().length < 10) {
                    return 'Please provide a description (min 10 characters).';
                  }
                  return null;
                },
                style: const TextStyle(fontFamily: 'HelveticaNeue', fontSize: 12),
                decoration: const InputDecoration(
                  hintText:
                      'Provide exact details of what occurred, time, and safety or payment dispute specifics...',
                  hintStyle: TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 11,
                    color: Color(0xFF78857F),
                  ),
                  contentPadding: EdgeInsets.all(14),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  errorBorder: InputBorder.none,
                  focusedErrorBorder: InputBorder.none,
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Submit Button
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _isSubmitting ? null : _submitReport,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFD94B45),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  elevation: 0,
                ),
                child: _isSubmitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'SUBMIT INCIDENT REPORT',
                        style: TextStyle(
                          fontFamily: 'HelveticaNeue',
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
        ),
      ),
    );
  }
}
