import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../domain/entities/booking_models.dart';
import '../../../../providers/booking_provider.dart';

/// Shows an incident reporting sheet to file a safety or payment dispute directly to admin.
Future<IncidentReportResult?> showReportIncidentBottomSheet(
  BuildContext context, {
  required String bookingId,
  required String bookingCode,
}) async {
  return await showModalBottomSheet<IncidentReportResult>(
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
              style: const TextStyle(fontFamily: 'Michroma', fontSize: 10),
            ),
            backgroundColor: const Color(0xFF1A817F),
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
            backgroundColor: const Color(0xFFEF4444),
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
            backgroundColor: const Color(0xFFEF4444),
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
                  color: const Color(0xFFD4EBE4),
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
                      fontFamily: 'Microgramma',
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFFDC2626),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded,
                      color: Color(0xFF64748B), size: 20),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 6),

            // Info note
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.shield_outlined,
                      color: Color(0xFF1A817F), size: 18),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Your report goes directly to the safety team and is reviewed within 24–48 hours.',
                      style: TextStyle(
                        fontFamily: 'Michroma',
                        fontSize: 9.5,
                        color: Color(0xFF475569),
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
                fontFamily: 'Microgramma',
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: Color(0xFF1E293B),
              ),
            ),
            const SizedBox(height: 8),

            // Type Dropdown Picker
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFD4EBE4)),
                color: const Color(0xFFF8FAFC),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<IncidentType>(
                  value: _selectedType,
                  isExpanded: true,
                  icon: const Icon(Icons.keyboard_arrow_down_rounded,
                      color: Color(0xFF1A817F)),
                  items: IncidentType.values.map((type) {
                    return DropdownMenuItem<IncidentType>(
                      value: type,
                      child: Text(
                        type.displayName,
                        style: const TextStyle(
                          fontFamily: 'Michroma',
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedType = val);
                  },
                ),
              ),
            ),
            const SizedBox(height: 14),

            const Text(
              'Description of Incident',
              style: TextStyle(
                fontFamily: 'Microgramma',
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: Color(0xFF1E293B),
              ),
            ),
            const SizedBox(height: 8),

            TextFormField(
              controller: _descController,
              maxLines: 4,
              validator: (val) {
                if (val == null || val.trim().length < 10) {
                  return 'Please provide a description (min 10 characters).';
                }
                return null;
              },
              style: const TextStyle(fontFamily: 'Michroma', fontSize: 11),
              decoration: InputDecoration(
                hintText:
                    'Provide exact details of what occurred, time, and safety or payment dispute specifics...',
                hintStyle: const TextStyle(
                  fontFamily: 'Michroma',
                  fontSize: 10,
                  color: Color(0xFF94A3B8),
                ),
                contentPadding: const EdgeInsets.all(14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFD4EBE4)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide:
                      const BorderSide(color: Color(0xFF1A817F), width: 1.5),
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
                  backgroundColor: const Color(0xFFDC2626),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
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
                          fontFamily: 'Microgramma',
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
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
