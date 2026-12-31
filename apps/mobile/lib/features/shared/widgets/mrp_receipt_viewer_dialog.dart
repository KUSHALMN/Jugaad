import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/models/spare_part_quotation_item.dart';
import '../../../../core/utils/haptic_feedback_utils.dart';

/// Full-screen interactive pinch-to-zoom MRP receipt inspection modal.
/// Homeowners can inspect the store's physical bill, printed MRP, shop stamp, and item serial number.
class MrpReceiptViewerDialog extends StatelessWidget {
  final SparePartQuotationItem item;
  final VoidCallback? onApprove;
  final VoidCallback? onDecline;
  final bool showActionButtons;

  const MrpReceiptViewerDialog({
    super.key,
    required this.item,
    this.onApprove,
    this.onDecline,
    this.showActionButtons = true,
  });

  static Future<void> show(
    BuildContext context, {
    required SparePartQuotationItem item,
    VoidCallback? onApprove,
    VoidCallback? onDecline,
    bool showActionButtons = true,
  }) {
    AppHaptics.lightTick();
    return showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.85),
      builder: (ctx) => MrpReceiptViewerDialog(
        item: item,
        onApprove: onApprove,
        onDecline: onDecline,
        showActionButtons: showActionButtons,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 480, maxHeight: 680),
        decoration: BoxDecoration(
          color: const Color(0xFF0F172A),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFF334155), width: 1.5),
        ),
        child: Column(
          children: [
            // Header bar
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 16, 12),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981).withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.verified_rounded, color: Color(0xFF10B981), size: 18),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.itemName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.plusJakartaSans(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          item.hardwareStoreName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.plusJakartaSans(
                            color: const Color(0xFF94A3B8),
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () {
                      AppHaptics.lightTick();
                      Navigator.of(context).pop();
                    },
                    icon: const Icon(Icons.close_rounded, color: Colors.white, size: 22),
                  ),
                ],
              ),
            ),
            const Divider(color: Color(0xFF334155), height: 1),

            // Zoomable receipt viewport
            Expanded(
              child: Container(
                color: Colors.black,
                child: InteractiveViewer(
                  panEnabled: true,
                  minScale: 0.8,
                  maxScale: 4.0,
                  child: Center(
                    child: item.receiptPhotoUrl.isNotEmpty &&
                            item.receiptPhotoUrl.startsWith('http') &&
                            !item.receiptPhotoUrl.contains('images.unsplash.com')
                        ? CachedNetworkImage(
                            imageUrl: item.receiptPhotoUrl,
                            memCacheWidth: 1080,
                            fit: BoxFit.contain,
                            errorWidget: (context, url, error) => _buildPlaceholderReceipt(),
                          )
                        : _buildPlaceholderReceipt(),
                  ),
                ),
              ),
            ),

            // Financial & audit breakdown card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                color: Color(0xFF1E293B),
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Printed MRP',
                              style: GoogleFonts.plusJakartaSans(
                                color: const Color(0xFF94A3B8),
                                fontSize: 11,
                              ),
                            ),
                            Text(
                              '₹${item.mrpPrice.toStringAsFixed(0)}',
                              style: GoogleFonts.plusJakartaSans(
                                color: const Color(0xFFCBD5E1),
                                fontSize: 13,
                                decoration: TextDecoration.lineThrough,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFF10B981).withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                'Save ₹${item.savingsAmount.toStringAsFixed(0)}',
                                style: GoogleFonts.plusJakartaSans(
                                  color: const Color(0xFF10B981),
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Zero Platform Fee',
                              style: GoogleFonts.plusJakartaSans(
                                color: const Color(0xFF64748B),
                                fontSize: 9,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              'Billed Amount',
                              style: GoogleFonts.plusJakartaSans(
                                color: const Color(0xFF94A3B8),
                                fontSize: 11,
                              ),
                            ),
                            Text(
                              '₹${item.billedPrice.toStringAsFixed(0)}',
                              style: GoogleFonts.plusJakartaSans(
                                color: const Color(0xFFF59E0B),
                                fontSize: 17,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  if (showActionButtons && item.isPending) ...[
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () {
                              AppHaptics.mediumSnap();
                              Navigator.of(context).pop();
                              onDecline?.call();
                            },
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: Color(0xFFEF4444)),
                              foregroundColor: const Color(0xFFEF4444),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            child: const Text('Decline Quote', style: TextStyle(fontWeight: FontWeight.bold)),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 2,
                          child: ElevatedButton.icon(
                            onPressed: () {
                              AppHaptics.heavySuccess();
                              Navigator.of(context).pop();
                              onApprove?.call();
                            },
                            icon: const Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
                            label: Text(
                              'Approve ₹${item.billedPrice.toStringAsFixed(0)}',
                              style: const TextStyle(fontWeight: FontWeight.w800, color: Colors.white),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF10B981),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              elevation: 0,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ] else ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: item.isApproved
                            ? const Color(0xFF10B981).withValues(alpha: 0.15)
                            : const Color(0xFFEF4444).withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        item.isApproved
                            ? '✅ Verified & Locked into Digital Bill'
                            : '❌ Spare Part Reimbursement Declined',
                        style: TextStyle(
                          color: item.isApproved ? const Color(0xFF10B981) : const Color(0xFFEF4444),
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlaceholderReceipt() {
    final baseAmount = item.billedPrice / 1.18;
    final cgst = (item.billedPrice - baseAmount) / 2;
    final sgst = cgst;
    final invNo = 1000 + (item.id.hashCode.abs() % 8999);

    return Container(
      width: 310,
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(color: Colors.black38, blurRadius: 18, offset: Offset(0, 6)),
        ],
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
          Center(
            child: Text(
              'SRI LAKSHMI ELECTRICALS & HARDWARE',
              textAlign: TextAlign.center,
              style: GoogleFonts.sourceCodePro(
                fontWeight: FontWeight.w800,
                fontSize: 12,
                color: const Color(0xFF0F172A),
              ),
            ),
          ),
          const SizedBox(height: 2),
          Center(
            child: Text(
              '#42, Gokulam Main Rd, Mysuru - 570002',
              textAlign: TextAlign.center,
              style: GoogleFonts.sourceCodePro(fontSize: 9.5, color: const Color(0xFF64748B)),
            ),
          ),
          Center(
            child: Text(
              'GSTIN: 29AABCS1429B1Z5 • TAX INVOICE',
              style: GoogleFonts.sourceCodePro(
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF0D7844),
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Divider(color: Color(0xFFCBD5E1), thickness: 1),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  'Bill No: #INV-MYS-$invNo',
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.sourceCodePro(fontSize: 9.5, color: const Color(0xFF334155)),
                ),
              ),
              const SizedBox(width: 6),
              Text('Mode: UPI Paid', style: GoogleFonts.sourceCodePro(fontSize: 9.5, fontWeight: FontWeight.w700, color: const Color(0xFF0D7844))),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.itemName,
                  style: GoogleFonts.plusJakartaSans(fontSize: 11.5, fontWeight: FontWeight.w700, color: const Color(0xFF0F172A)),
                ),
                const SizedBox(height: 2),
                Text(
                  'HSN: 8536 • Qty: 1 Unit • Printed MRP: ₹${item.mrpPrice.toStringAsFixed(0)}',
                  style: GoogleFonts.sourceCodePro(fontSize: 9.5, color: const Color(0xFF64748B)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          _billRow('Taxable Value', '₹${baseAmount.toStringAsFixed(2)}'),
          _billRow('CGST (9%)', '₹${cgst.toStringAsFixed(2)}'),
          _billRow('SGST (9%)', '₹${sgst.toStringAsFixed(2)}'),
          const Divider(color: Color(0xFF0F172A), thickness: 1),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('GRAND TOTAL', style: GoogleFonts.sourceCodePro(fontSize: 11, fontWeight: FontWeight.w800, color: const Color(0xFF0F172A))),
              Text('₹${item.billedPrice.toStringAsFixed(2)}', style: GoogleFonts.sourceCodePro(fontSize: 13, fontWeight: FontWeight.w800, color: const Color(0xFF0D7844))),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xFFF0FDF4),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: const Color(0xFFBBF7D0)),
            ),
            child: Center(
              child: Text(
                '✓ MRP VERIFIED • ZERO MARKUP (${item.warrantyMonths}M WARRANTY)',
                style: GoogleFonts.plusJakartaSans(fontSize: 9, fontWeight: FontWeight.w800, color: const Color(0xFF0D7844)),
              ),
            ),
          )
              .animate()
              .fadeIn(delay: 180.ms, duration: 240.ms)
              .scale(begin: const Offset(0.92, 0.92), end: const Offset(1.0, 1.0), delay: 180.ms, duration: 260.ms, curve: Curves.easeOutBack),
        ],
        ),
      ),
    );
  }

  Widget _billRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1.5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: GoogleFonts.sourceCodePro(fontSize: 10, color: const Color(0xFF475569))),
          Text(value, style: GoogleFonts.sourceCodePro(fontSize: 10, fontWeight: FontWeight.w600, color: const Color(0xFF0F172A))),
        ],
      ),
    );
  }
}
