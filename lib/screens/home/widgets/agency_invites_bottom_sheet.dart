import 'package:flutter/material.dart';
import 'package:obcrew_app/core/widgets/liquid_glass_bottom_sheet.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/entities/agency_invite.dart';
import '../../../providers/duty_provider.dart';

/// Modal bottom sheet displaying pending agency fleet invitations (GET /crew/agency-invites)
/// and allowing partners to Accept or Decline membership (POST /crew/agency-invites/:id/respond).
class AgencyInvitesBottomSheet extends ConsumerWidget {
  const AgencyInvitesBottomSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showLiquidGlassBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const AgencyInvitesBottomSheet(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final invitesState = ref.watch(agencyInvitesProvider);

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.75,
      ),
      decoration: const BoxDecoration(
        color: Colors.transparent,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Container(
            margin: const EdgeInsets.only(top: 12, bottom: 8),
            width: 44,
            height: 4,
            decoration: BoxDecoration(
              color: const Color(0xFFA3B197),
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF2A2720).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.business_center_rounded,
                        color: Color(0xFF2A2720),
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Agency Invitations',
                          style: TextStyle(
                            fontFamily: 'HelveticaNeue',
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF2A2720),
                          ),
                        ),
                        Text(
                          'Fleet & workshop team invites',
                          style: TextStyle(
                            fontFamily: 'HelveticaNeue',
                            fontSize: 11,
                            color: Color(0xFF6B7280),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Color(0xFF6B7280)),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0x38839D92)),

          // Body list
          Flexible(
            child: Builder(
              builder: (context) {
                if (invitesState.isLoading) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(40),
                      child: CircularProgressIndicator(color: Color(0xFF2A2720)),
                    ),
                  );
                }

                if (invitesState.errorMessage != null &&
                    invitesState.items.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.error_outline_rounded,
                          color: Color(0xFFD94B45),
                          size: 36,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Failed to load invites: ${invitesState.errorMessage}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontFamily: 'HelveticaNeue',
                            fontSize: 12,
                            color: Color(0xFF263431),
                          ),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () =>
                              ref.read(agencyInvitesProvider.notifier).loadInvites(),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFD5E24A),
                            foregroundColor: const Color(0xFF2A2720),
                          ),
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  );
                }

                final invites = invitesState.items;
                if (invites.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 48,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE3ECE7),
                            shape: BoxShape.circle,
                            border: Border.all(color: const Color(0xFFA3B197)),
                          ),
                          child: const Icon(
                            Icons.mail_outline_rounded,
                            size: 36,
                            color: Color(0xFF78857F),
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'No Pending Invitations',
                          style: TextStyle(
                            fontFamily: 'HelveticaNeue',
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF2A2720),
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'You are currently operating as an independent partner. When a workshop or fleet agency invites you to join their team, it will appear here.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'HelveticaNeue',
                            fontSize: 12,
                            color: Color(0xFF78857F),
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: invites.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final invite = invites[index];
                    return _AgencyInviteCard(invite: invite);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _AgencyInviteCard extends ConsumerStatefulWidget {
  final AgencyInvite invite;
  const _AgencyInviteCard({required this.invite});

  @override
  ConsumerState<_AgencyInviteCard> createState() => _AgencyInviteCardState();
}

class _AgencyInviteCardState extends ConsumerState<_AgencyInviteCard> {
  bool _isResponding = false;

  Future<void> _handleResponse(bool accept) async {
    setState(() => _isResponding = true);
    final success = await ref
        .read(agencyInvitesProvider.notifier)
        .respondToInvite(inviteId: widget.invite.id, accept: accept);

    if (mounted) {
      setState(() => _isResponding = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            success
                ? (accept
                    ? 'Joined ${widget.invite.vendorName} successfully!'
                    : 'Invitation declined.')
                : 'Failed to process response. Please try again.',
          ),
          backgroundColor: accept
              ? const Color(0xFF2A2720)
              : const Color(0xFF78857F),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final invite = widget.invite;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFA3B197)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF2A2720).withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.storefront_rounded,
                  color: Color(0xFF2A2720),
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      invite.vendorName,
                      style: const TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF2A2720),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        if (invite.vendorCity != null) ...[
                          const Icon(
                            Icons.location_on_outlined,
                            size: 13,
                            color: Color(0xFF78857F),
                          ),
                          const SizedBox(width: 3),
                          Text(
                            invite.vendorCity!,
                            style: const TextStyle(
                              fontFamily: 'HelveticaNeue',
                              fontSize: 11,
                              color: Color(0xFF78857F),
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEFF6FF),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            invite.role,
                            style: const TextStyle(
                              fontFamily: 'HelveticaNeue',
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF2563EB),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Text(
            'This agency invites you to join their operational partner fleet with shared dispatches and settlements.',
            style: TextStyle(
              fontFamily: 'HelveticaNeue',
              fontSize: 11.5,
              color: Color(0xFF78857F),
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),

          // Actions
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _isResponding ? null : () => _handleResponse(false),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF78857F),
                    side: const BorderSide(color: Color(0xFFA3B197)),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text(
                    'Decline',
                    style: TextStyle(
                      fontFamily: 'HelveticaNeue',
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  onPressed: _isResponding ? null : () => _handleResponse(true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFD5E24A),
                    foregroundColor: const Color(0xFF2A2720),
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: _isResponding
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Color(0xFF2A2720),
                          ),
                        )
                      : const Text(
                          'Accept & Join',
                          style: TextStyle(
                            fontFamily: 'HelveticaNeue',
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
