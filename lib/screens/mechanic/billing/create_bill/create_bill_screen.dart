import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
      backgroundColor: const Color(0xFFFBFDFB),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          color: const Color(0xFF1A817F),
          onPressed: () {
            if (currentStep > 0) {
              ref.read(billDraftProvider.notifier).previousStep();
            } else {
              Navigator.pop(context);
            }
          },
        ),
        title: const Text(
          'Create Bill',
          style: TextStyle(
            fontFamily: 'Microgramma',
            fontSize: 18,
            fontWeight: FontWeight.w900,
            color: Color(0xFF1A817F),
            letterSpacing: 0.5,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_alt_outlined, size: 22),
            color: const Color(0xFF1A817F),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Filter options'),
                  backgroundColor: Color(0xFF1A817F),
                ),
              );
            },
          ),
          const SizedBox(width: 4),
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

