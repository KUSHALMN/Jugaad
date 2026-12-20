import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Displays a customer-facing verification banner once the assigned technician
/// completes their live doorstep selfie check-in.
class DoorstepSelfieVerifiedBadge extends StatelessWidget {
  final String? selfieUrl;
  final String? verifiedAtIso;

  const DoorstepSelfieVerifiedBadge({
    super.key,
    this.selfieUrl,
    this.verifiedAtIso,
  });

  @override
  Widget build(BuildContext context) {
    final hasRemotePhoto = selfieUrl != null && selfieUrl!.startsWith('http');
    final parsedTime = verifiedAtIso != null ? DateTime.tryParse(verifiedAtIso!)?.toLocal() : null;
    final timeLabel = parsedTime != null
        ? '${parsedTime.hour.toString().padLeft(2, '0')}:${parsedTime.minute.toString().padLeft(2, '0')}'
        : null;

    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFECFDF5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFA7F3D0)),
      ),
      child: Row(
        children: [
          if (hasRemotePhoto)
            ClipOval(
              child: CachedNetworkImage(
                imageUrl: selfieUrl!,
                width: 34,
                height: 34,
                memCacheWidth: 96,
                memCacheHeight: 96,
                fit: BoxFit.cover,
                errorWidget: (_, _, _) => const Icon(
                  Icons.verified_user_rounded,
                  color: Color(0xFF059669),
                  size: 22,
                ),
              ),
            )
          else
            const Icon(
              Icons.verified_user_rounded,
              color: Color(0xFF059669),
              size: 22,
            ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Technician Identity Verified at Doorstep',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF065F46),
                  ),
                ),
                Text(
                  timeLabel != null
                      ? 'Live selfie captured at $timeLabel • Safe to share PIN'
                      : 'Live doorstep selfie captured • Safe to share PIN',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 10.5,
                    color: const Color(0xFF047857),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
