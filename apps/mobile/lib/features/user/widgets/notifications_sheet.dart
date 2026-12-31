import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/config/supabase_config.dart';
import '../../../core/services/supabase_service.dart';
import '../../../core/theme/user_app_theme.dart';
import '../../../shared/widgets/shimmer_card.dart';
import '../../../core/utils/haptic_feedback_utils.dart';

/// Draggable bottom sheet displaying live Supabase notifications with
/// a realistic static fallback feed when empty or signed out.
class NotificationsSheet extends StatelessWidget {
  final String? uid;
  final VoidCallback onOpenSettings;

  const NotificationsSheet({
    super.key,
    required this.uid,
    required this.onOpenSettings,
  });

  static Future<void> show(
    BuildContext context, {
    required String? uid,
    required VoidCallback onOpenSettings,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => NotificationsSheet(
        uid: uid,
        onOpenSettings: onOpenSettings,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.55,
      minChildSize: 0.4,
      maxChildSize: 0.85,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: UserAppTheme.background,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              const SizedBox(height: 12),
              Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: UserAppTheme.divider,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Notifications',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: UserAppTheme.obsidian,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Row(
                      children: [
                        TextButton(
                          onPressed: () async {
                            AppHaptics.lightTick();
                            Navigator.pop(context);
                            if (uid != null) {
                              try {
                                await SupabaseConfig.client
                                    .from('notifications')
                                    .delete()
                                    .eq('user_id', uid!);
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Notifications cleared'),
                                      behavior: SnackBarBehavior.floating,
                                    ),
                                  );
                                }
                              } catch (e) {
                                debugPrint('[NotificationsSheet] Clear error: $e');
                              }
                            }
                          },
                          child: Text(
                            'Clear all',
                            style: GoogleFonts.plusJakartaSans(
                              color: UserAppTheme.forestGreen,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        IconButton(
                          onPressed: () {
                            AppHaptics.lightTick();
                            Navigator.pop(context);
                            onOpenSettings();
                          },
                          icon: const Icon(
                            Icons.settings_outlined,
                            color: UserAppTheme.textSecondary,
                            size: 22,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              const Divider(height: 1, color: UserAppTheme.divider),
              Expanded(
                child: uid == null
                    ? _buildStaticDemoNotifications(scrollController)
                    : StreamBuilder<List<Map<String, dynamic>>>(
                        stream: SupabaseService().notificationsStream(uid!),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState == ConnectionState.waiting) {
                            return SingleChildScrollView(
                              controller: scrollController,
                              padding: const EdgeInsets.all(16),
                              child: const ShimmerList(itemCount: 3),
                            );
                          }
                          final list = snapshot.data ?? [];
                          if (list.isEmpty) {
                            return _buildStaticDemoNotifications(scrollController);
                          }

                          return ListView.separated(
                            controller: scrollController,
                            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                            itemCount: list.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              final item = list[index];
                              final type = item['type'] as String? ?? 'general';
                              return _NotificationCard(
                                icon: _getIcon(type),
                                iconColor: _getColor(type),
                                iconBgColor: _getBgColor(type),
                                title: item['title'] as String? ?? 'Notification',
                                body: item['body'] as String? ?? '',
                                time: _formatTime(item['created_at'] as String?),
                                isNew: !(item['sent'] as bool? ?? false),
                              )
                                  .animate()
                                  .fadeIn(delay: (index.clamp(0, 6) * 45).ms, duration: 240.ms, curve: Curves.easeOutCubic)
                                  .slideX(begin: 0.06, end: 0, delay: (index.clamp(0, 6) * 45).ms, duration: 240.ms, curve: Curves.easeOutCubic);
                            },
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStaticDemoNotifications(ScrollController scrollController) {
    final demoItems = [
      {
        'icon': Icons.bolt_rounded,
        'iconColor': UserAppTheme.forestGreen,
        'iconBg': UserAppTheme.mintWash,
        'title': 'Electrician Confirmed • ~12m ETA',
        'body': 'Ramesh K. accepted your MCB repair request in Mysuru and is en route.',
        'time': '5m ago',
        'isNew': true,
      },
      {
        'icon': Icons.verified_user_rounded,
        'iconColor': UserAppTheme.forestGreen,
        'iconBg': UserAppTheme.mintWash,
        'title': 'Gate ID Pass & Start PIN Ready',
        'body': 'Share Start PIN 4829 with Ramesh K. upon arrival to begin service.',
        'time': '24m ago',
        'isNew': true,
      },
      {
        'icon': Icons.local_offer_rounded,
        'iconColor': UserAppTheme.offerOrange,
        'iconBg': const Color(0xFFFFF7ED),
        'title': "Today's Offer: ₹0 First Service Visit",
        'body': 'Inspection fee waived on your first AC, Plumbing, or Electrical booking.',
        'time': '2h ago',
        'isNew': false,
      },
      {
        'icon': Icons.receipt_long_rounded,
        'iconColor': UserAppTheme.forestGreen,
        'iconBg': UserAppTheme.mintWash,
        'title': '30-Day Workmanship Warranty Active',
        'body': 'Your digital receipt & warranty coverage for Tap Valve Replacement are saved.',
        'time': 'Yesterday',
        'isNew': false,
      },
    ];

    return ListView.separated(
      controller: scrollController,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      itemCount: demoItems.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final item = demoItems[index];
        return _NotificationCard(
          icon: item['icon'] as IconData,
          iconColor: item['iconColor'] as Color,
          iconBgColor: item['iconBg'] as Color,
          title: item['title'] as String,
          body: item['body'] as String,
          time: item['time'] as String,
          isNew: item['isNew'] as bool,
        );
      },
    );
  }

  static IconData _getIcon(String type) {
    switch (type.toLowerCase()) {
      case 'booking_completed':
      case 'job_completed':
        return Icons.check_circle_rounded;
      case 'booking_cancelled':
      case 'job_cancelled':
        return Icons.cancel_rounded;
      case 'special_offer':
        return Icons.local_offer_rounded;
      default:
        return Icons.bolt_rounded;
    }
  }

  static Color _getColor(String type) {
    switch (type.toLowerCase()) {
      case 'booking_completed':
      case 'job_completed':
        return UserAppTheme.forestGreen;
      case 'booking_cancelled':
      case 'job_cancelled':
        return UserAppTheme.urgentRed;
      case 'special_offer':
        return UserAppTheme.offerOrange;
      default:
        return UserAppTheme.forestGreen;
    }
  }

  static Color _getBgColor(String type) {
    switch (type.toLowerCase()) {
      case 'booking_completed':
      case 'job_completed':
        return UserAppTheme.mintSoft;
      case 'booking_cancelled':
      case 'job_cancelled':
        return const Color(0xFFFEE2E2);
      case 'special_offer':
        return const Color(0xFFFFF7ED);
      default:
        return UserAppTheme.mintWash;
    }
  }

  static String _formatTime(String? createdAtStr) {
    if (createdAtStr == null) return '';
    try {
      final dateTime = DateTime.parse(createdAtStr).toLocal();
      final diff = DateTime.now().difference(dateTime);
      if (diff.inMinutes < 1) return 'Just now';
      if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
      if (diff.inHours < 24) return '${diff.inHours}h ago';
      return '${diff.inDays}d ago';
    } catch (_) {
      return '';
    }
  }
}

class _NotificationCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBgColor;
  final String title;
  final String body;
  final String time;
  final bool isNew;

  const _NotificationCard({
    required this.icon,
    required this.iconColor,
    required this.iconBgColor,
    required this.title,
    required this.body,
    required this.time,
    required this.isNew,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: UserAppTheme.surface,
        borderRadius: UserAppTheme.cardBorderRadius,
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
        border: Border.all(
          color: isNew ? UserAppTheme.mintBorder : UserAppTheme.divider,
          width: isNew ? 1.5 : 1.0,
        ),
      ),
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: iconBgColor,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: GoogleFonts.plusJakartaSans(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: UserAppTheme.obsidian,
                        ),
                      ),
                    ),
                    if (isNew)
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: UserAppTheme.forestGreen,
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  body,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    color: UserAppTheme.textSecondary,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  time,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF94A3B8),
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
