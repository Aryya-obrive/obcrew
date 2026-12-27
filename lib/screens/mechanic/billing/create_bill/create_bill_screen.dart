import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/utility_app_bar.dart';
import '../../../../providers/billing_provider.dart';
import 'steps/step1_customer_vehicle_view.dart';
import 'steps/step2_services_parts_view.dart';
import 'steps/step3_review_create_view.dart';
import 'widgets/create_bill_stepper.dart';

class CreateBillScreen extends ConsumerStatefulWidget {
  const CreateBillScreen({super.key});

  @override
  ConsumerState<CreateBillScreen> createState() => _CreateBillScreenState();
}

class _CreateBillScreenState extends ConsumerState<CreateBillScreen> {
  @override
  Widget build(BuildContext context) {
    final draft = ref.watch(billDraftProvider);
    final currentStep = draft.currentStep;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: UtilityAppBar(
        title: 'Create Bill',
        onBack: () {
          if (currentStep > 0) {
            ref.read(billDraftProvider.notifier).previousStep();
          } else {
            Navigator.pop(context);
          }
        },
        actions: [
          NeumorphicCircleButton(
            icon: Icons.filter_alt_outlined,
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Filter options'),
                  backgroundColor: Color(0xFF2A2720),
                ),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // ── 3-Step Stepper Progress Bar ─────────────────────────────────
            CreateBillStepper(
              currentStep: currentStep,
              onStepTapped: (step) {
                // Allow switching to previous or unlocked steps
                if (step < currentStep || (step == 1 && draft.isStep1Valid)) {
                  ref.read(billDraftProvider.notifier).setStep(step);
                }
              },
            ),

            // ── Step Content ────────────────────────────────────────────────
            Expanded(
              child: IndexedStack(
                index: currentStep,
                children: [
                  Step1CustomerVehicleView(
                    onNext: () =>
                        ref.read(billDraftProvider.notifier).setStep(1),
                  ),
                  Step2ServicesPartsView(
                    onNext: () =>
                        ref.read(billDraftProvider.notifier).setStep(2),
                  ),
                  Step3ReviewCreateView(
                    onEditStep1: () =>
                        ref.read(billDraftProvider.notifier).setStep(0),
                    onEditStep2: () =>
                        ref.read(billDraftProvider.notifier).setStep(1),
                    onCreateNewBill: () =>
                        ref.read(billDraftProvider.notifier).resetDraft(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

