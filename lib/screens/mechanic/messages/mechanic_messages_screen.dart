import 'package:flutter/material.dart';

class MechanicMessagesScreen extends StatelessWidget {
  const MechanicMessagesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFBFDFB),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text(
          'Messages',
          style: TextStyle(
            fontFamily: 'Microgramma',
            fontSize: 18,
            fontWeight: FontWeight.w900,
            color: Color(0xFF1A817F),
            letterSpacing: 0.5,
          ),
        ),
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        children: [
          _buildMessageThreadCard(
            context,
            senderName: 'Rajesh Patel',
            previewText: 'Is the brake rotor inspection completed?',
            time: '10m ago',
            unreadCount: 1,
            isOnline: true,
          ),
          _buildMessageThreadCard(
            context,
            senderName: 'OBCrew Partner Support',
            previewText: 'Your tool kit calibration report has been approved.',
            time: '1h ago',
            unreadCount: 0,
            isOnline: true,
            isSupport: true,
          ),
          _buildMessageThreadCard(
            context,
            senderName: 'Ananya Sharma',
            previewText: 'I am waiting near the cafe, please let me know when you arrive.',
            time: 'Yesterday',
            unreadCount: 0,
            isOnline: false,
          ),
          _buildMessageThreadCard(
            context,
            senderName: 'Sanjay Nair',
            previewText: 'Thank you for replacing the flat tyre so quickly!',
            time: '28 Oct',
            unreadCount: 0,
            isOnline: false,
          ),
        ],
      ),
    );
  }

  Widget _buildMessageThreadCard(
    BuildContext context, {
    required String senderName,
    required String previewText,
    required String time,
    required int unreadCount,
    required bool isOnline,
    bool isSupport = false,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFE2EFEA),
          width: 1.1,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1A817F).withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: ListTile(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          leading: Stack(
          children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: isSupport
                  ? const Color(0xFF1A817F)
                  : const Color(0xFFCBD5E1),
              child: Icon(
                isSupport ? Icons.headset_mic_rounded : Icons.person_rounded,
                color: Colors.white,
                size: 22,
              ),
            ),
            if (isOnline)
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  width: 11,
                  height: 11,
                  decoration: BoxDecoration(
                    color: const Color(0xFF10B981),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                ),
              ),
          ],
        ),
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                senderName,
                style: const TextStyle(
                  fontFamily: 'Microgramma',
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF1A817F),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              time,
              style: const TextStyle(
                fontFamily: 'Michroma',
                fontSize: 8.5,
                color: Color(0xFF94A3B8),
              ),
            ),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 3),
          child: Text(
            previewText,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'Michroma',
              fontSize: 9.5,
              color: unreadCount > 0
                  ? const Color(0xFF1A817F)
                  : const Color(0xFF64748B),
              fontWeight: unreadCount > 0 ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
        ),
        trailing: unreadCount > 0
            ? Container(
                padding: const EdgeInsets.all(6),
                decoration: const BoxDecoration(
                  color: Color(0xFF1A817F),
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '$unreadCount',
                  style: const TextStyle(
                    fontFamily: 'Michroma',
                    fontSize: 8.5,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              )
            : null,
        onTap: () {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Opening chat with $senderName...'),
              backgroundColor: const Color(0xFF1A817F),
            ),
          );
        },
      ),
    ),
  );
  }
}
