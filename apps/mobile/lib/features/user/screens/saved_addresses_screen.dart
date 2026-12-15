import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:jugaad_mvp/core/config/supabase_config.dart';
import 'package:shimmer/shimmer.dart';
import 'package:jugaad_mvp/core/theme/app_colors.dart';
import 'package:jugaad_mvp/core/theme/app_text_styles.dart';
import 'package:jugaad_mvp/core/utils/haptic_feedback_utils.dart';

class SavedAddressesScreen extends StatefulWidget {
  const SavedAddressesScreen({super.key});

  @override
  State<SavedAddressesScreen> createState() => _SavedAddressesScreenState();
}

class _SavedAddressesScreenState extends State<SavedAddressesScreen> {
  bool _isProcessing = false;

  Widget _buildSkeleton() {
    return Shimmer.fromColors(
      baseColor: const Color(0xFFF1F5F9),
      highlightColor: Colors.white,
      child: Column(
        children: List.generate(
          3,
          (_) => Padding(
            padding: const EdgeInsets.only(bottom: 12.0),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16.0),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFF1F5F9)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: const BoxDecoration(
                      color: Color(0xFFE2E8F0),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 100,
                          height: 14,
                          decoration: BoxDecoration(
                            color: const Color(0xFFE2E8F0),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          width: double.infinity,
                          height: 10,
                          decoration: BoxDecoration(
                            color: const Color(0xFFE2E8F0),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _addAddress(String label, String houseNo, String area, String city, String pincode) async {
    setState(() => _isProcessing = true);
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
      final newAddr = {
        'label': label,
        'houseNo': houseNo,
        'area': area,
        'city': city,
        'pincode': pincode,
        'createdAt': DateTime.now().toIso8601String(),
      };

      final userDoc = await SupabaseConfig.client.from('users').select('saved_addresses').eq('id', uid).maybeSingle();
      final currentList = List<dynamic>.from(userDoc?['saved_addresses'] as List? ?? []);
      currentList.add(newAddr);

      await SupabaseConfig.client.from('users').upsert({
        'id': uid,
        'saved_addresses': currentList,
        'role': 'employer',
        'updated_at': DateTime.now().toIso8601String(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Address added successfully'), backgroundColor: AppColors.success),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error adding address: $e'), backgroundColor: AppColors.danger),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _deleteAddress(Map<String, dynamic> addr) async {
    setState(() => _isProcessing = true);
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
      final userDoc = await SupabaseConfig.client.from('users').select('saved_addresses').eq('id', uid).maybeSingle();
      final currentList = List<dynamic>.from(userDoc?['saved_addresses'] as List? ?? []);
      
      currentList.removeWhere((item) {
        final map = Map<String, dynamic>.from(item as Map);
        return map['label'] == addr['label'] &&
            map['houseNo'] == addr['houseNo'] &&
            map['area'] == addr['area'];
      });

      await SupabaseConfig.client.from('users').upsert({
        'id': uid,
        'saved_addresses': currentList,
        'role': 'employer',
        'updated_at': DateTime.now().toIso8601String(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Address deleted successfully'), backgroundColor: AppColors.success),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error deleting address: $e'), backgroundColor: AppColors.danger),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _setDefaultAddress(int index) async {
    setState(() => _isProcessing = true);
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
      await SupabaseConfig.client.from('users').update({
        'default_address_index': index,
      }).eq('id', uid);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Default address updated'), backgroundColor: AppColors.success),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error setting default: $e'), backgroundColor: AppColors.danger),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  void _showAddAddressDialog() {
    final labelCtrl = TextEditingController();
    final houseNoCtrl = TextEditingController();
    final areaCtrl = TextEditingController();
    final cityCtrl = TextEditingController(text: 'Mysuru');
    final pincodeCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text('Add New Address', style: AppTextStyles.heading3(color: AppColors.textPrimary)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: labelCtrl,
                  decoration: const InputDecoration(labelText: 'Label (e.g. Home, Work)'),
                ),
                TextField(
                  controller: houseNoCtrl,
                  decoration: const InputDecoration(labelText: 'Flat / House No / Block'),
                ),
                TextField(
                  controller: areaCtrl,
                  decoration: const InputDecoration(labelText: 'Area / Locality'),
                ),
                TextField(
                  controller: cityCtrl,
                  decoration: const InputDecoration(labelText: 'City'),
                ),
                TextField(
                  controller: pincodeCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Pincode'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                AppHaptics.lightTick();
                Navigator.pop(context);
              },
              child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary)),
            ),
            ElevatedButton(
              onPressed: () {
                AppHaptics.mediumSnap();
                final label = labelCtrl.text.trim();
                final house = houseNoCtrl.text.trim();
                final area = areaCtrl.text.trim();
                final city = cityCtrl.text.trim();
                final pin = pincodeCtrl.text.trim();

                if (label.isEmpty || house.isEmpty || area.isEmpty || pin.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Please fill all fields'), backgroundColor: AppColors.danger),
                  );
                  return;
                }
                Navigator.pop(context);
                _addAddress(label, house, area, city, pin);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.kUserPrimary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('Add Address', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.textPrimary),
          onPressed: () {
            AppHaptics.lightTick();
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            } else if (context.canPop()) {
              context.pop();
            } else {
              context.go('/user/home');
            }
          },
        ),
        title: Text(
          'Saved Addresses',
          style: AppTextStyles.heading3(color: AppColors.textPrimary),
        ),
        actions: [
          if (_isProcessing)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.0),
              child: Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(color: AppColors.kUserPrimary, strokeWidth: 2),
                ),
              ),
            ),
        ],
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: SupabaseConfig.client.from('users').stream(primaryKey: ['id']).eq('id', uid),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            // BUG FIX
            return Padding(
              padding: const EdgeInsets.all(16.0),
              child: _buildSkeleton(),
            );
          }

          final listData = snapshot.data ?? [];
          final data = listData.isNotEmpty ? listData.first : <String, dynamic>{};
          final list = data['saved_addresses'] as List? ?? data['savedAddresses'] as List? ?? [];
          final defaultIndex = data['default_address_index'] as int? ?? data['defaultAddressIndex'] as int? ?? 0;

          if (list.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.location_off_rounded, color: AppColors.textSecondary.withValues(alpha: 0.3), size: 64),
                  const SizedBox(height: 16),
                  Text('No saved addresses yet', style: AppTextStyles.bodyLarge(color: AppColors.textSecondary, weight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text('Add your frequent addresses for a seamless booking experience.', style: AppTextStyles.bodySmall(color: AppColors.textSecondary)),
                ],
              ),
            );
          }

          return ListView.builder(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.all(16.0),
            itemCount: list.length,
            itemBuilder: (context, index) {
              final addr = Map<String, dynamic>.from(list[index] as Map);
              final isDefault = defaultIndex == index;

              final label = addr['label'] as String? ?? 'Address';
              final houseNo = addr['houseNo'] as String? ?? '';
              final area = addr['area'] as String? ?? '';
              final city = addr['city'] as String? ?? 'Mysuru';
              final pincode = addr['pincode'] as String? ?? '';

              final lowerLabel = label.toLowerCase();
              final IconData typeIcon = lowerLabel.contains('home')
                  ? Icons.home_rounded
                  : (lowerLabel.contains('work') || lowerLabel.contains('office')
                      ? Icons.work_rounded
                      : Icons.location_on_rounded);
              final Color typeColor = lowerLabel.contains('home')
                  ? const Color(0xFF059669)
                  : (lowerLabel.contains('work') || lowerLabel.contains('office')
                      ? const Color(0xFF2563EB)
                      : const Color(0xFFD97706));
              final Color typeBg = lowerLabel.contains('home')
                  ? const Color(0xFFECFDF5)
                  : (lowerLabel.contains('work') || lowerLabel.contains('office')
                      ? const Color(0xFFEFF6FF)
                      : const Color(0xFFFFFBEB));

              bool isHovered = false;
              return StatefulBuilder(
                builder: (context, setHover) {
                  return MouseRegion(
                    onEnter: (_) => setHover(() => isHovered = true),
                    onExit: (_) => setHover(() => isHovered = false),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      margin: const EdgeInsets.only(bottom: 12.0),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16.0),
                        border: Border.all(
                          color: isDefault
                              ? const Color(0xFF10B981)
                              : (isHovered ? const Color(0xFFCBD5E1) : const Color(0xFFE2E8F0)),
                          width: isDefault ? 1.5 : 1.0,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF0F172A).withValues(alpha: isHovered ? 0.06 : 0.025),
                            blurRadius: isHovered ? 14 : 8,
                            offset: Offset(0, isHovered ? 4 : 2),
                          ),
                        ],
                      ),
                      padding: const EdgeInsets.all(16.0),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: typeBg,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(typeIcon, color: typeColor, size: 20),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      label,
                                      style: AppTextStyles.bodyLarge(color: AppColors.textPrimary, weight: FontWeight.bold),
                                    ),
                                    if (isDefault) ...[
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: AppColors.success.withValues(alpha: 0.14),
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          'DEFAULT',
                                          style: AppTextStyles.bodySmall(color: AppColors.success, weight: FontWeight.bold).copyWith(fontSize: 9),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  '$houseNo, $area',
                                  style: AppTextStyles.bodyMedium(color: AppColors.textPrimary),
                                ),
                                Text(
                                  '$city - $pincode',
                                  style: AppTextStyles.bodySmall(color: AppColors.textSecondary),
                                ),
                                if (!isDefault) ...[
                                  const SizedBox(height: 10),
                                  MouseRegion(
                                    cursor: SystemMouseCursors.click,
                                    child: InkWell(
                                      onTap: () {
                                        AppHaptics.selectionChange();
                                        _setDefaultAddress(index);
                                      },
                                      borderRadius: BorderRadius.circular(8),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFECFDF5),
                                          borderRadius: BorderRadius.circular(8),
                                          border: Border.all(color: const Color(0xFFA7F3D0)),
                                        ),
                                        child: Text(
                                          'Set as Default',
                                          style: AppTextStyles.bodySmall(color: AppColors.kUserPrimary, weight: FontWeight.bold),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            icon: const Icon(Icons.delete_outline_rounded, color: AppColors.danger, size: 20),
                            onPressed: () {
                              AppHaptics.heavySuccess();
                              _deleteAddress(addr);
                            },
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          AppHaptics.mediumSnap();
          _showAddAddressDialog();
        },
        backgroundColor: AppColors.kUserPrimary,
        label: const Text('Add Address', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        icon: const Icon(Icons.add_rounded, color: Colors.white),
      ),
    );
  }
}
