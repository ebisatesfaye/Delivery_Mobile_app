import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/api_client.dart';
import '../../core/location_service.dart';
import '../../core/widgets/yeroo_components.dart';
import '../../core/yeroo_design_system.dart';
import '../auth/auth_provider.dart';

class ProfileTab extends ConsumerStatefulWidget {
  const ProfileTab({super.key});

  @override
  ConsumerState<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends ConsumerState<ProfileTab> {
  List<dynamic> _addresses = [];
  List<dynamic> _serviceRequests = [];
  bool _loadingDetails = false;

  @override
  void initState() {
    super.initState();
    _loadAccountData();
  }

  Future<void> _loadAccountData() async {
    setState(() => _loadingDetails = true);
    try {
      final results = await Future.wait([
        ApiClient().get('/api/addresses'),
        ApiClient().get('/api/services/requests'),
      ]);
      if (!mounted) return;
      setState(() {
        if (results[0].statusCode == 200) {
          _addresses = jsonDecode(results[0].body) as List<dynamic>;
        }
        if (results[1].statusCode == 200) {
          _serviceRequests = jsonDecode(results[1].body) as List<dynamic>;
        }
        _loadingDetails = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingDetails = false);
    }
  }

  Future<void> _editNameDialog(String currentName) async {
    final controller = TextEditingController(text: currentName);
    final saved = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: YerooColors.white,
        title: Text('Update Name', style: YerooTypography.sectionTitle),
        content: TextField(
          controller: controller,
          style: YerooTypography.cardTitle,
          decoration: InputDecoration(
            labelText: 'Full Name',
            filled: true,
            fillColor: YerooColors.lightSurfaceTint,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(YerooRadius.md),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Cancel',
              style: TextStyle(color: YerooColors.mutedOnLight),
            ),
          ),
          YerooPrimaryButton(
            label: 'Save',
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
          ),
        ],
      ),
    );
    controller.dispose();

    if (saved == null || saved.length < 2) return;
    final ok = await ref.read(authProvider.notifier).completeRegistration(saved);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: YerooColors.richBlack,
        content: Text(
          ok ? 'Profile updated successfully.' : 'Failed to update profile.',
          style: const TextStyle(color: YerooColors.vividYellow),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final location = ref.watch(customerLocationProvider).valueOrNull;
    final user = authState.user ?? {};
    final fullName = (user['name'] as String? ?? 'Yeroo Customer').trim();
    final phone = (user['phone'] as String? ?? '').trim();

    return Scaffold(
      backgroundColor: YerooColors.white,
      appBar: AppBar(
        backgroundColor: YerooColors.richBlack,
        title: Text(
          'Profile',
          style: YerooTypography.brandPrimary.copyWith(fontSize: 18),
        ),
        actions: [
          IconButton(
            onPressed: _loadAccountData,
            icon: const Icon(Icons.refresh_rounded, color: YerooColors.vividYellow),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: YerooColors.richBlack,
        backgroundColor: YerooColors.vividYellow,
        onRefresh: _loadAccountData,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // User Summary Card
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: YerooColors.richBlack,
                borderRadius: BorderRadius.circular(YerooRadius.xl),
                boxShadow: YerooShadows.card,
              ),
              child: Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: YerooColors.vividYellow,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.person_rounded,
                      color: YerooColors.richBlack,
                      size: 32,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          fullName,
                          style: YerooTypography.brandPrimary.copyWith(fontSize: 17),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          phone.isNotEmpty ? phone : 'No phone set',
                          style: YerooTypography.caption.copyWith(
                            color: YerooColors.vividYellow,
                            fontSize: 12.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Area: ${location?.areaName ?? 'Nekemte'}',
                          style: YerooTypography.caption.copyWith(
                            color: YerooColors.mutedOnDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => _editNameDialog(fullName),
                    icon: const Icon(
                      Icons.edit_outlined,
                      color: YerooColors.vividYellow,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 22),
            YerooSectionHeader(title: 'Saved Delivery Locations (${_addresses.length})'),
            const SizedBox(height: 10),
            if (_loadingDetails)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(
                  child: CircularProgressIndicator(color: YerooColors.richBlack),
                ),
              )
            else if (_addresses.isEmpty)
              YerooSurfaceCard(
                padding: const EdgeInsets.all(14),
                child: Text(
                  'No saved addresses yet. Addresses added during checkout appear here.',
                  style: YerooTypography.cardSubtitle,
                ),
              )
            else
              ..._addresses.map((addr) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: YerooSurfaceCard(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.location_on_rounded,
                            color: YerooColors.richBlack,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  addr['neighborhood'] as String? ?? 'Nekemte',
                                  style: YerooTypography.cardTitle,
                                ),
                                Text(
                                  addr['landmark'] as String? ?? '',
                                  style: YerooTypography.cardSubtitle,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  )),

            const SizedBox(height: 20),
            YerooSectionHeader(
              title: 'Service Requests (${_serviceRequests.length})',
            ),
            const SizedBox(height: 10),
            if (_serviceRequests.isEmpty)
              YerooSurfaceCard(
                padding: const EdgeInsets.all(14),
                child: Text(
                  'Shopping, Package, Laundry, or Custom errand requests will appear here.',
                  style: YerooTypography.cardSubtitle,
                ),
              )
            else
              ..._serviceRequests.map((reqItem) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: YerooSurfaceCard(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: YerooColors.vividYellow,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              reqItem['category'] as String? ?? 'SERVICE',
                              style: YerooTypography.caption.copyWith(
                                color: YerooColors.richBlack,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  reqItem['title'] as String? ?? 'Delivery Request',
                                  style: YerooTypography.cardTitle,
                                ),
                                Text(
                                  '${reqItem['pickupPoint']} → ${reqItem['dropoffPoint']}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: YerooTypography.cardSubtitle,
                                ),
                              ],
                            ),
                          ),
                          Text(
                            reqItem['status'] as String? ?? 'PENDING',
                            style: YerooTypography.caption.copyWith(
                              color: YerooColors.richBlack,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )),

            const SizedBox(height: 24),
            YerooPrimaryButton(
              label: 'Logout',
              fullWidth: true,
              padding: const EdgeInsets.symmetric(vertical: 14),
              fontSize: 15,
              onPressed: () => ref.read(authProvider.notifier).logout(),
            ),
          ],
        ),
      ),
    );
  }
}
