import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../providers/profile_provider.dart';

/// Centralized, reactive user avatar widget that supports:
/// 1. Real user images from local device storage (camera/gallery file path)
/// 2. Remote network images (URLs)
/// 3. Asset images (if applicable)
/// 4. Intelligent brand fallback (monogram initials e.g. "NP" on OBCrew teal gradient)
/// 5. Optional camera edit badge
class UserAvatar extends ConsumerWidget {
  final double size;
  final String? avatarPath;
  final String? name;
  final BoxBorder? border;
  final List<BoxShadow>? boxShadow;
  final bool showEditBadge;
  final VoidCallback? onTap;

  const UserAvatar({
    super.key,
    this.size = 48,
    this.avatarPath,
    this.name,
    this.border,
    this.boxShadow,
    this.showEditBadge = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider);
    final resolvedPath = (avatarPath ?? profile.avatarUrl).trim();
    final resolvedName = (name ?? profile.fullName).trim();

    Widget avatarContent = _buildAvatarContent(
      resolvedPath,
      resolvedName,
      profile.partnerId,
    );

    Widget avatarCircle = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: border ??
            Border.all(
              color: const Color(0xFFA3B197),
              width: size > 60 ? 2.5 : 1.5,
            ),
        boxShadow: boxShadow ??
            [
              BoxShadow(
                color: const Color(0xFF2A2720).withValues(alpha: 0.08),
                blurRadius: size > 60 ? 8 : 4,
                offset: const Offset(0, 2),
              ),
            ],
      ),
      child: ClipOval(child: avatarContent),
    );

    if (showEditBadge) {
      final badgeSize = (size * 0.34).clamp(20.0, 32.0);
      avatarCircle = Stack(
        clipBehavior: Clip.none,
        children: [
          avatarCircle,
          Positioned(
            bottom: -1,
            right: -1,
            child: Container(
              width: badgeSize,
              height: badgeSize,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(
                  color: const Color(0x38839D92),
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF2A2720).withValues(alpha: 0.15),
                    blurRadius: 4,
                    offset: const Offset(0, 1.5),
                  ),
                ],
              ),
              child: Center(
                child: Icon(
                  Icons.camera_alt_rounded,
                  size: badgeSize * 0.58,
                  color: const Color(0xFF2A2720),
                ),
              ),
            ),
          ),
        ],
      );
    }

    if (onTap != null) {
      return GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: avatarCircle,
      );
    }

    return avatarCircle;
  }

  Widget _buildAvatarContent(String path, String name, String partnerId) {
    if (path.isEmpty) {
      return _buildInitialsPlaceholder(name);
    }

    // Network image with local file fallback if remote URL fails to load
    if (path.startsWith('http://') || path.startsWith('https://')) {
      return Image.network(
        path,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          if (kIsWeb) return _buildInitialsPlaceholder(name);
          return FutureBuilder<String?>(
            future: _getLocalFallbackAvatarPath(partnerId),
            builder: (context, snapshot) {
              final localPath = snapshot.data;
              if (localPath != null && localPath.isNotEmpty) {
                return Image.file(
                  File(localPath),
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => _buildInitialsPlaceholder(name),
                );
              }
              return _buildInitialsPlaceholder(name);
            },
          );
        },
      );
    }

    // Asset image
    if (path.startsWith('assets/')) {
      return Image.asset(
        path,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) =>
            _buildInitialsPlaceholder(name),
      );
    }

    // Local file image
    if (!kIsWeb) {
      try {
        final file = File(path);
        return Image.file(
          file,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) =>
              _buildInitialsPlaceholder(name),
        );
      } catch (_) {
        return _buildInitialsPlaceholder(name);
      }
    }

    return _buildInitialsPlaceholder(name);
  }

  Widget _buildInitialsPlaceholder(String name) {
    final initials = _extractInitials(name);
    final fontSize = (size * 0.36).clamp(10.0, 26.0);

    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Color(0xFF2A2720),
            Color(0xFF2A2720),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: Text(
          initials,
          style: TextStyle(
            fontFamily: 'HelveticaNeue',
            fontSize: fontSize,
            fontWeight: FontWeight.w900,
            color: Colors.white,
            letterSpacing: 0.6,
          ),
        ),
      ),
    );
  }

  static Future<String?> _getLocalFallbackAvatarPath(String partnerId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final perUser = partnerId.isNotEmpty
          ? prefs.getString(ProfileNotifier.avatarLocalFallbackForUser(partnerId))
          : null;
      final local = perUser ?? prefs.getString(ProfileNotifier.avatarLocalFallbackKey);
      if (local != null && local.isNotEmpty && await File(local).exists()) {
        return local;
      }
    } catch (_) {}
    return null;
  }

  static String _extractInitials(String fullName) {
    final trimmed = fullName.trim();
    if (trimmed.isEmpty) return 'U';
    final parts =
        trimmed.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return parts[0].substring(0, parts[0].length >= 2 ? 2 : 1).toUpperCase();
  }
}

