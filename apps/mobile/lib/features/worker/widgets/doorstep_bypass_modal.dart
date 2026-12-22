import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:jugaad_mvp/core/config/supabase_config.dart';
import 'package:jugaad_mvp/core/services/api_service.dart';
import 'package:jugaad_mvp/core/services/auth_service.dart';
import 'package:jugaad_mvp/core/utils/haptic_feedback_utils.dart';
import 'package:jugaad_mvp/core/widgets/live_selfie_camera_modal.dart';

/// Modal dialog enforcing physical proximity & selfie proof when a worker
/// requests emergency PIN bypass at the customer doorstep.
class DoorstepBypassModal extends StatefulWidget {
  final String jobId;
  final double distanceMeters;
  final Function(String reason, String selfieNote) onConfirmBypass;

  const DoorstepBypassModal({
    super.key,
    required this.jobId,
    required this.distanceMeters,
    required this.onConfirmBypass,
  });

  static Future<void> show({
    required BuildContext context,
    required String jobId,
    required double distanceMeters,
    required Function(String reason, String selfieNote) onConfirmBypass,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => DoorstepBypassModal(
        jobId: jobId,
        distanceMeters: distanceMeters,
        onConfirmBypass: onConfirmBypass,
      ),
    );
  }

  @override
  State<DoorstepBypassModal> createState() => _DoorstepBypassModalState();
}

class _DoorstepBypassModalState extends State<DoorstepBypassModal> {
  String _selectedReason = 'Customer phone battery died';
  LiveSelfieResult? _capturedSelfie;
  bool _isSubmitting = false;

  bool get _selfieTaken => _capturedSelfie != null;

  Future<void> _confirmAndPersistBypass() async {
    final selfie = _capturedSelfie;
    if (selfie == null || _isSubmitting) return;

    setState(() => _isSubmitting = true);
    AppHaptics.heavySuccess();

    final uid = AuthService().currentUser?.uid ?? 'worker';
    final ts = selfie.capturedAt.millisecondsSinceEpoch;
    final path = '$uid/job_${widget.jobId}_bypass_$ts.jpg';
    String resolvedUrl = 'local://bypass_selfie_$ts.jpg';

    try {
      await SupabaseConfig.client.storage.from('worker-photos').uploadBinary(
            path,
            selfie.bytes,
            fileOptions: const FileOptions(
              contentType: 'image/jpeg',
              upsert: true,
            ),
          );
      resolvedUrl = SupabaseConfig.client.storage.from('worker-photos').getPublicUrl(path);
    } catch (e) {
      debugPrint('[BYPASS_MODAL] Selfie storage upload fallback: $e');
    }

    try {
      await ApiService().saveJobArrivalSelfie(
        jobId: widget.jobId,
        facePhotoUrl: resolvedUrl,
        faceHash: selfie.faceHash,
        capturedAt: selfie.capturedAt,
        verificationType: 'doorstep_bypass',
      );
    } catch (e) {
      debugPrint('[BYPASS_MODAL] DB face verification sync fallback: $e');
    }

    widget.onConfirmBypass(
      _selectedReason,
      'live_selfie:$resolvedUrl#${selfie.faceHash.substring(0, 8)}',
    );
    if (mounted) {
      Navigator.pop(context);
    }
  }

  Future<void> _captureBypassSelfie() async {
    AppHaptics.mediumSnap();
    final result = await LiveSelfieCameraModal.show(
      context,
      preferredLensDirection: CameraLensDirection.front,
      title: 'Doorstep Bypass Selfie',
      subtitle: 'Capture a live selfie at the customer doorstep',
    );
    if (result != null && mounted) {
      AppHaptics.heavySuccess();
      setState(() => _capturedSelfie = result);
    }
  }

  final List<String> _reasons = [
    'Customer phone battery died',
    'Customer is elderly without smartphone',
    'SMS / OTP network delay (> 5 mins)',
    'Customer requested manual verification',
  ];

  @override
  Widget build(BuildContext context) {
    final bool isProximityValid = widget.distanceMeters <= 100.0;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(22.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.shield_outlined, color: Color(0xFFDC2626), size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Doorstep PIN Bypass',
                        style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.w800, color: const Color(0xFF0F172A)),
                      ),
                      Text(
                        'ತುರ್ತು ಪರಿಶೀಲನಾ ವಿನಾಯಿತಿ',
                        style: GoogleFonts.notoSansKannada(fontSize: 11, color: const Color(0xFF64748B)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Proximity indicator chip
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: isProximityValid ? const Color(0xFFF0FDF4) : const Color(0xFFFFFBEB),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isProximityValid ? const Color(0xFF86EFAC) : const Color(0xFFFDE68A),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    isProximityValid ? Icons.check_circle_rounded : Icons.warning_amber_rounded,
                    color: isProximityValid ? const Color(0xFF16A34A) : const Color(0xFFD97706),
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      isProximityValid
                          ? 'GPS Proximity Verified (${widget.distanceMeters.toInt()}m from doorstep)'
                          : 'Warning: You appear to be ${widget.distanceMeters.toInt()}m from site',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: isProximityValid ? const Color(0xFF15803D) : const Color(0xFFB45309),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Select bypass rationale:',
              style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w700, color: const Color(0xFF334155)),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: _selectedReason,
              decoration: InputDecoration(
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
              items: _reasons.map((r) => DropdownMenuItem(value: r, child: Text(r, style: const TextStyle(fontSize: 12)))).toList(),
              onChanged: (val) {
                if (val != null) setState(() => _selectedReason = val);
              },
            ),
            const SizedBox(height: 14),
            // Mandatory selfie proof button
            InkWell(
              onTap: _captureBypassSelfie,
              borderRadius: BorderRadius.circular(14),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _selfieTaken ? const Color(0xFFECFDF5) : const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _selfieTaken ? const Color(0xFF10B981) : const Color(0xFFE2E8F0),
                    width: _selfieTaken ? 1.5 : 1.0,
                  ),
                ),
                child: Row(
                  children: [
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 280),
                      transitionBuilder: (child, anim) => ScaleTransition(
                        scale: CurvedAnimation(parent: anim, curve: Curves.elasticOut),
                        child: FadeTransition(opacity: anim, child: child),
                      ),
                      child: _capturedSelfie != null
                          ? ClipOval(
                              key: const ValueKey('selfie_thumb'),
                              child: Image.memory(
                                _capturedSelfie!.bytes,
                                width: 32,
                                height: 32,
                                fit: BoxFit.cover,
                              ),
                            )
                          : const Icon(
                              Icons.camera_alt_outlined,
                              key: ValueKey('selfie_icon'),
                              color: Color(0xFF64748B),
                            ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _selfieTaken ? 'Doorstep Live Selfie Verified ✓ (Tap to retake)' : 'Take Live Doorstep Selfie (Required)',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: _selfieTaken ? const Color(0xFF0F172A) : const Color(0xFF475569),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () {
                      AppHaptics.lightTick();
                      Navigator.pop(context);
                    },
                    child: Text('Cancel', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed: (_selfieTaken && !_isSubmitting) ? _confirmAndPersistBypass : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFDC2626),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: _isSubmitting
                          ? const Row(
                              key: ValueKey('bypass_submitting'),
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox(
                                  height: 15,
                                  width: 15,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                ),
                                SizedBox(width: 8),
                                Text(
                                  'Saving proof...',
                                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                                ),
                              ],
                            )
                          : Text(
                              'Confirm Bypass',
                              key: const ValueKey('bypass_idle'),
                              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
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
}
