import 'package:flutter/material.dart';
import 'package:obcrew_app/core/theme/app_colors.dart';
import 'package:obcrew_app/core/widgets/liquid_glass_bottom_sheet.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/entities/bank_details.dart';
import '../../../domain/services/image_picker_service.dart';
import '../../../providers/kyc_provider.dart';

/// Modal bottom sheet allowing partners to enter settlement bank details and upload passbook/cheque.
class BankDetailsBottomSheet extends ConsumerStatefulWidget {
  final String defaultAccountName;

  const BankDetailsBottomSheet({
    super.key,
    required this.defaultAccountName,
  });

  @override
  ConsumerState<BankDetailsBottomSheet> createState() =>
      _BankDetailsBottomSheetState();
}

class _BankDetailsBottomSheetState
    extends ConsumerState<BankDetailsBottomSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _accountNameController;
  final TextEditingController _accountNumberController = TextEditingController();
  final TextEditingController _confirmNumberController = TextEditingController();
  final TextEditingController _ifscController = TextEditingController();

  String? _chequeFilePath;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _accountNameController =
        TextEditingController(text: widget.defaultAccountName);
  }

  @override
  void dispose() {
    _accountNameController.dispose();
    _accountNumberController.dispose();
    _confirmNumberController.dispose();
    _ifscController.dispose();
    super.dispose();
  }

  Future<void> _pickChequeImage(bool fromCamera) async {
    final picker = ref.read(imagePickerServiceProvider);
    final path = fromCamera
        ? await picker.pickFromCamera()
        : await picker.pickFromGallery();

    if (path != null && path.isNotEmpty) {
      setState(() {
        _chequeFilePath = path;
      });
    }
  }

  void _showChequePickerModal() {
    showLiquidGlassBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFA3B197),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Upload Passbook or Cheque',
                style: TextStyle(
                  fontFamily: 'HelveticaNeue',
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2A2720),
                ),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined, color: Color(0xFF2A2720)),
                title: const Text('Take Photo', style: TextStyle(fontFamily: 'HelveticaNeue', fontSize: 14)),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickChequeImage(true);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined, color: Color(0xFF2A2720)),
                title: const Text('Choose from Gallery', style: TextStyle(fontFamily: 'HelveticaNeue', fontSize: 14)),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickChequeImage(false);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final accNum = _accountNumberController.text.trim();
    final confirmNum = _confirmNumberController.text.trim();

    if (accNum != confirmNum) {
      setState(() {
        _errorMessage = 'Account numbers do not match.';
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    final bankDetails = BankDetails(
      bankAccountNumber: accNum,
      bankIfscCode: _ifscController.text.trim().toUpperCase(),
      bankAccountName: _accountNameController.text.trim(),
      chequeOrPassbookPath: _chequeFilePath,
    );

    final success = await ref
        .read(kycNotifierProvider.notifier)
        .submitBankDetails(bankDetails, chequeFilePath: _chequeFilePath);

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (success) {
      Navigator.pop(context, true);
    } else {
      final kycState = ref.read(kycNotifierProvider);
      setState(() {
        _errorMessage = kycState.errorMessage ?? 'Failed to save bank details.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 16,
        bottom: bottomInset > 0 ? bottomInset + 16 : 28,
      ),
      decoration: const BoxDecoration(
        color: Colors.transparent,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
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
              const SizedBox(height: 20),

              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: const Color(0xFF2A2720).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.account_balance_rounded,
                      color: Color(0xFF2A2720),
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Bank Account Details',
                          style: TextStyle(
                            fontFamily: 'HelveticaNeue',
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF2A2720),
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'For earnings payouts and trip settlements',
                          style: TextStyle(
                            fontFamily: 'HelveticaNeue',
                            fontSize: 11.5,
                            color: Color(0xFF78857F),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Account Holder Name
              _buildFieldLabel('Account Holder Name'),
              const SizedBox(height: 6),
              TextFormField(
                controller: _accountNameController,
                style: const TextStyle(fontFamily: 'HelveticaNeue', fontSize: 15),
                decoration: _inputDecoration('e.g. Rajesh Kumar'),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) return 'Enter account holder name';
                  return null;
                },
              ),
              const SizedBox(height: 14),

              // Account Number
              _buildFieldLabel('Bank Account Number'),
              const SizedBox(height: 6),
              TextFormField(
                controller: _accountNumberController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                style: const TextStyle(fontFamily: 'HelveticaNeue', fontSize: 15),
                decoration: _inputDecoration('8 to 18 digits'),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) return 'Enter account number';
                  if (val.trim().length < 8 || val.trim().length > 18) {
                    return 'Account number must be 8-18 digits';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),

              // Confirm Account Number
              _buildFieldLabel('Confirm Bank Account Number'),
              const SizedBox(height: 6),
              TextFormField(
                controller: _confirmNumberController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                style: const TextStyle(fontFamily: 'HelveticaNeue', fontSize: 15),
                decoration: _inputDecoration('Re-enter account number'),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) return 'Re-enter account number';
                  return null;
                },
              ),
              const SizedBox(height: 14),

              // IFSC Code
              _buildFieldLabel('IFSC Code'),
              const SizedBox(height: 6),
              TextFormField(
                controller: _ifscController,
                textCapitalization: TextCapitalization.characters,
                style: const TextStyle(fontFamily: 'HelveticaNeue', fontSize: 15),
                decoration: _inputDecoration('e.g. HDFC0001234'),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) return 'Enter IFSC code';
                  final regex = RegExp(r'^[A-Z]{4}0[A-Z0-9]{6}$');
                  if (!regex.hasMatch(val.trim().toUpperCase())) {
                    return 'Invalid IFSC format (e.g. SBIN0001234)';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 18),

              // Passbook / Cheque attachment button
              _buildFieldLabel('Cancelled Cheque / Passbook Copy (Optional)'),
              const SizedBox(height: 8),
              InkWell(
                onTap: _showChequePickerModal,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: const Color(0x38839D92),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFF2A2720).withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _chequeFilePath != null ? Icons.check_circle_rounded : Icons.attach_file_rounded,
                        color: const Color(0xFF2A2720),
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _chequeFilePath != null
                              ? 'File selected: ${_chequeFilePath!.split(RegExp(r'[\\/]')).last}'
                              : 'Tap to attach passbook or cheque photo',
                          style: TextStyle(
                            fontFamily: 'HelveticaNeue',
                            fontSize: 12,
                            color: _chequeFilePath != null
                                ? const Color(0xFF2A2720)
                                : const Color(0xFF78857F),
                            fontWeight: _chequeFilePath != null
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              if (_errorMessage != null) ...[
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFFCA5A5)),
                  ),
                  child: Text(
                    _errorMessage!,
                    style: const TextStyle(
                      fontFamily: 'HelveticaNeue',
                      fontSize: 12,
                      color: Color(0xFFD94B45),
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 24),

              // Submit Button
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFD5E24A),
                    foregroundColor: const Color(0xFF2A2720),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    elevation: 0,
                  ),
                  child: _isSubmitting
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            color: Color(0xFF2A2720),
                            strokeWidth: 2,
                          ),
                        )
                      : const Text(
                          'Save Bank Details',
                          style: TextStyle(
                            fontFamily: 'HelveticaNeue',
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF2A2720),
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFieldLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontFamily: 'HelveticaNeue',
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: Color(0xFF2C3E3B),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        fontFamily: 'HelveticaNeue',
        fontSize: 12.5,
        color: AppColors.textSecondary,
      ),
      filled: true,
      fillColor: AppColors.formCard,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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
        borderSide: const BorderSide(color: AppColors.brandContrast, width: 1.5),
      ),
    );
  }
}
