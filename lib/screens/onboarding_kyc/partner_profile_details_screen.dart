import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/widgets/onboarding_kyc_header.dart';
import '../../core/widgets/partner_icons.dart';
import '../../domain/entities/partner_type.dart';
import '../../providers/auth_provider.dart';
import '../../providers/dashboard_provider.dart';
import '../../providers/profile_provider.dart';
import 'verify_documents_screen.dart';

class PartnerProfileDetailsScreen extends ConsumerStatefulWidget {
  final PartnerType partnerType;

  const PartnerProfileDetailsScreen({
    super.key,
    required this.partnerType,
  });

  @override
  ConsumerState<PartnerProfileDetailsScreen> createState() =>
      _PartnerProfileDetailsScreenState();
}

class _PartnerProfileDetailsScreenState
    extends ConsumerState<PartnerProfileDetailsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  bool _isSubmitting = false;

  String? _selectedCity;
  String? _selectedState;

  static const List<String> _indianStates = [
    'Gujarat',
    'Maharashtra',
    'Delhi NCR',
    'Karnataka',
    'Tamil Nadu',
    'Uttar Pradesh',
    'Rajasthan',
    'Punjab',
    'Haryana',
    'West Bengal',
  ];

  static const Map<String, List<String>> _stateCities = {
    'Gujarat': ['Ahmedabad', 'Surat', 'Vadodara', 'Rajkot', 'Gandhinagar'],
    'Maharashtra': ['Mumbai', 'Pune', 'Nagpur', 'Nashik', 'Thane'],
    'Delhi NCR': ['New Delhi', 'Noida', 'Gurugram', 'Faridabad', 'Ghaziabad'],
    'Karnataka': ['Bengaluru', 'Mysuru', 'Hubballi', 'Mangaluru'],
    'Tamil Nadu': ['Chennai', 'Coimbatore', 'Madurai', 'Salem'],
    'Uttar Pradesh': ['Lucknow', 'Kanpur', 'Agra', 'Varanasi'],
    'Rajasthan': ['Jaipur', 'Jodhpur', 'Udaipur', 'Kota'],
    'Punjab': ['Chandigarh', 'Ludhiana', 'Amritsar', 'Jalandhar'],
    'Haryana': ['Gurugram', 'Faridabad', 'Panipat', 'Ambala'],
    'West Bengal': ['Kolkata', 'Howrah', 'Durgapur', 'Siliguri'],
  };

  @override
  void initState() {
    super.initState();
    _loadLoggedInPhone();
    _prefillLoggedInEmail();
  }

  void _prefillLoggedInEmail() {
    final authEmail = ref.read(authNotifierProvider).user?.email?.trim();
    String? firebaseEmail;
    try {
      firebaseEmail = FirebaseAuth.instance.currentUser?.email?.trim();
    } catch (_) {}
    final email = (authEmail != null && authEmail.isNotEmpty)
        ? authEmail
        : firebaseEmail;
    if (email != null && email.isNotEmpty && _emailController.text.isEmpty) {
      _emailController.text = email;
    }
  }

  Future<void> _loadLoggedInPhone() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final currentPhone = prefs.getString('obcrew_current_login_phone') ??
          prefs.getString('obcrew_saved_phone');
      if (currentPhone != null && currentPhone.trim().isNotEmpty) {
        if (mounted) {
          setState(() {
            _phoneController.text = currentPhone.trim();
          });
        }
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_isSubmitting) return;

    final enteredName = _nameController.text.trim();
    final enteredEmail = _emailController.text.trim();
    final finalName = enteredName.isEmpty ? 'Partner' : enteredName;
    final selectedCity = _selectedCity ?? _selectedState ?? 'Ahmedabad';
    final serviceTypeStr =
        widget.partnerType == PartnerType.mechanic ? 'MECHANIC' : 'DRIVER';

    setState(() => _isSubmitting = true);

    // Push profile to cloud backend and await completion
    final errorMessage = await ref.read(authNotifierProvider.notifier).updateBasicInfo(
          fullName: finalName,
          city: selectedCity,
          email: enteredEmail,
          serviceType: serviceTypeStr,
          phoneNumber: _phoneController.text.trim(),
        );

    if (!mounted) return;

    if (errorMessage != null) {
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errorMessage),
          backgroundColor: const Color(0xFFD94B45),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final currentPhone = prefs.getString('obcrew_current_login_phone') ?? '';
      final enteredPhone = _phoneController.text.trim();
      final phoneToSave = enteredPhone.isNotEmpty ? enteredPhone : currentPhone;

      if (currentPhone.isNotEmpty) {
        await prefs.setString('obcrew_name_$currentPhone', finalName);
        if (enteredEmail.isNotEmpty) {
          await prefs.setString('obcrew_email_$currentPhone', enteredEmail);
        }
        await prefs.setString('obcrew_city_$currentPhone', selectedCity);
        await prefs.setString('obcrew_role_$currentPhone', serviceTypeStr);
        final currentKyc =
            ref.read(authNotifierProvider).user?.kycStatus.toUpperCase() ?? '';
        final isAlreadyApproved =
            currentKyc == 'APPROVED' || currentKyc == 'VERIFIED';
        if (!isAlreadyApproved) {
          await prefs.setBool('obcrew_at_verify_documents_$currentPhone', true);
        }
      }
      await prefs.setString('obcrew_saved_partner_name', finalName);
      if (phoneToSave.isNotEmpty) {
        await prefs.setString('obcrew_saved_phone', phoneToSave);
      }

      ref.read(profileProvider.notifier).setPartnerName(finalName);
      if (phoneToSave.isNotEmpty) {
        ref.read(profileProvider.notifier).setPhoneNumber(phoneToSave);
      }
      if (enteredEmail.isNotEmpty) {
        ref.read(profileProvider.notifier).setEmail(enteredEmail);
      }
      ref.read(dashboardProvider.notifier).setPartner(
            name: finalName,
            type: widget.partnerType,
          );
      // updateBasicInfo() above already saved fullName, city, email, and serviceType
      // on the backend; refreshProfile() syncs ProfileNotifier without triggering
      // a duplicate PATCH /crew/profile/basic-info with stale partnerTypeLabel.
      ref.read(profileProvider.notifier).refreshProfile();
    } catch (_) {}

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => VerifyDocumentsScreen(
          partnerType: widget.partnerType,
          partnerName: finalName,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final availableCities = _selectedState != null
        ? (_stateCities[_selectedState] ?? ['Ahmedabad', 'Surat', 'Vadodara'])
        : ['Ahmedabad', 'Surat', 'Vadodara', 'Mumbai', 'Pune', 'Delhi', 'Bengaluru'];

    return Scaffold(
      backgroundColor: const Color(0xFFD0DDD4),
      body: SafeArea(
        child: Stack(
          children: [
            // Bottom City Watermark
            const Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              height: 120,
              child: KycCityWatermark(showCarAndPin: true),
            ),

            // Scrollable Form Content
            Column(
              children: [
                const SizedBox(height: 8),

                // 4-Step Progress Indicator (Steps 1 & 2 completed, Step 3 active)
                const KycStepProgressIndicator(
                  currentStep: 3,
                  totalSteps: 4,
                  completedSteps: {1, 2},
                ),

                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 16),

                          // Header: "Let's Get to know you" + 3D Car Graphic
                          const KycHeaderSection(
                            title: "Let's Get to\nknow you",
                            subtitle:
                                'Tell us a few details to create your\npartner profile.',
                          ),

                          const SizedBox(height: 20),

                          // Selected Partner Summary Card with "Change" Link
                          _buildSelectedPartnerCard(),

                          const SizedBox(height: 18),

                          // Field 1: Enter Full Name
                          _buildPillTextField(
                            controller: _nameController,
                            hintText: 'Enter Full Name',
                            validator: (val) {
                              if (val == null || val.trim().isEmpty) {
                                return 'Please enter your full name';
                              }
                              return null;
                            },
                          ),

                          const SizedBox(height: 14),

                          // Field 2: Enter your email address
                          _buildPillTextField(
                            controller: _emailController,
                            hintText: 'Enter your email address',
                            keyboardType: TextInputType.emailAddress,
                            validator: (val) {
                              if (val != null && val.trim().isNotEmpty) {
                                if (!RegExp(r'^[^@]+@[^@]+\.[^@]+$')
                                    .hasMatch(val.trim())) {
                                  return 'Please enter a valid email address';
                                }
                              }
                              return null;
                            },
                          ),

                          const SizedBox(height: 14),

                          // Field 3: Phone Number
                          _buildPillTextField(
                            controller: _phoneController,
                            hintText: 'Phone Number',
                            keyboardType: TextInputType.phone,
                          ),

                          const SizedBox(height: 14),

                          // Field 4: City Dropdown
                          _buildDropdownField(
                            hint: 'City',
                            value: _selectedCity,
                            items: availableCities,
                            onChanged: (val) {
                              setState(() {
                                _selectedCity = val;
                              });
                            },
                          ),

                          const SizedBox(height: 14),

                          // Field 5: State Dropdown
                          _buildDropdownField(
                            hint: 'State',
                            value: _selectedState,
                            items: _indianStates,
                            onChanged: (val) {
                              setState(() {
                                _selectedState = val;
                                _selectedCity = null; // Reset city on state change
                              });
                            },
                          ),

                          const SizedBox(height: 20),

                          // Trust Banner: "Your Information is safe with OBCREW"
                          _buildTrustBanner(),

                          const SizedBox(height: 22),

                          // Primary "Continue" Button
                          _buildContinueButton(),

                          const SizedBox(height: 36),
                        ],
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

  // Selected Partner Confirmation Card with "Change" link
  Widget _buildSelectedPartnerCard() {
    final isDriver = widget.partnerType == PartnerType.driver;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFF2A2720),
          width: 1.4,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2A2720).withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          isDriver
              ? const DriverAvatarBadge(size: 54)
              : const MechanicAvatarBadge(size: 54),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  isDriver ? "I'M A DRIVER" : "I'M A MECHANIC",
                  style: const TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF2A2720),
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: 4),
                GestureDetector(
                  onTap: () {
                    Navigator.pop(context);
                  },
                  child: const Text(
                    'Change',
                    style: TextStyle(
                      fontFamily: 'HelveticaNeue',
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF23865A),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Reusable Pill Text Field
  Widget _buildPillTextField({
    required TextEditingController controller,
    required String hintText,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return FormField<String>(
      validator: validator != null ? (_) => validator(controller.text) : null,
      builder: (field) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 56,
              alignment: Alignment.centerLeft,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: field.hasError
                      ? const Color(0xFFE53935)
                      : const Color(0xFFA3B197),
                  width: 1.2,
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: TextFormField(
                controller: controller,
                keyboardType: keyboardType,
                onChanged: (val) {
                  field.didChange(val);
                },
                style: const TextStyle(
                  fontFamily: 'HelveticaNeue',
                  fontSize: 14.5,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF263431),
                ),
                decoration: InputDecoration(
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: EdgeInsets.zero,
                  hintText: hintText,
                  hintStyle: const TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                    color: Color(0xFFA5C5BE),
                  ),
                ),
              ),
            ),
            if (field.hasError) ...[
              const SizedBox(height: 4),
              Padding(
                padding: const EdgeInsets.only(left: 12),
                child: Text(
                  field.errorText ?? '',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFFE53935),
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  // Reusable Dropdown Field
  Widget _buildDropdownField({
    required String hint,
    required String? value,
    required List<String> items,
    required void Function(String?) onChanged,
  }) {
    return Container(
      height: 56,
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFA3B197),
          width: 1.2,
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          icon: const Icon(
            Icons.keyboard_arrow_down_rounded,
            color: Color(0xFF78857F),
            size: 22,
          ),
          hint: Text(
            hint,
            style: const TextStyle(
              fontFamily: 'HelveticaNeue',
              fontSize: 14,
              fontWeight: FontWeight.w400,
              color: Color(0xFFA5C5BE),
            ),
          ),
          style: const TextStyle(
            fontFamily: 'HelveticaNeue',
            fontSize: 14.5,
            fontWeight: FontWeight.w500,
            color: Color(0xFF263431),
          ),
          onChanged: onChanged,
          items: items.map((item) {
            return DropdownMenuItem<String>(
              value: item,
              child: Text(item),
            );
          }).toList(),
        ),
      ),
    );
  }

  // Trust Banner: "Your Information is safe with OBCREW"
  Widget _buildTrustBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0x38839D92),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFA3B197),
          width: 1.0,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: const BoxDecoration(
              color: Color(0xFFA3B197),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.people_outline_rounded,
              color: Color(0xFF2A2720),
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Your Information is safe with OBCREW',
                  style: TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF2A2720),
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'We only use your details to verify your identity and improve your experience.',
                  style: TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 10.5,
                    fontWeight: FontWeight.w400,
                    color: Color(0xFF78857F),
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Primary "Continue" Button
  Widget _buildContinueButton() {
    return Container(
      width: double.infinity,
      height: 54,
      decoration: BoxDecoration(
        color: const Color(0xFFD5E24A),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2A2720).withValues(alpha: 0.20),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: _isSubmitting ? null : _submit,
          child: Center(
            child: _isSubmitting
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      color: Color(0xFF2A2720),
                      strokeWidth: 2.5,
                    ),
                  )
                : const Text(
                    'Continue',
                    style: TextStyle(
                      fontFamily: 'HelveticaNeue',
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF2A2720),
                      letterSpacing: 0.6,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
