import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/api_client.dart';
import '../../core/location_service.dart';
import '../../core/widgets/yeroo_components.dart';
import '../../core/yeroo_design_system.dart';
import '../restaurant/restaurant_details_screen.dart';
import '../restaurant/restaurant_model.dart';
import 'home_models.dart';

/// Paints the Rich Black top header curve and Vivid Yellow diagonal sweep
/// transitioning smoothly into the White content canvas, matching the mockup.
class YerooHeaderBackdropPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // White base below
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      Paint()..color = YerooColors.white,
    );

    // Vivid Yellow diagonal curved sweep behind the right side of the search bar
    final yellowPath = Path()
      ..moveTo(w * 0.40, h * 0.83)
      ..quadraticBezierTo(w * 0.74, h * 0.72, w, h * 0.48)
      ..lineTo(w, h)
      ..quadraticBezierTo(w * 0.85, h * 0.92, w * 0.58, h * 0.92)
      ..close();

    canvas.drawPath(
      yellowPath,
      Paint()
        ..color = YerooColors.vividYellow
        ..style = PaintingStyle.fill
        ..isAntiAlias = true,
    );

    // Rich Black curved header body straddling the middle of the search bar
    final darkPath = Path()
      ..moveTo(0, 0)
      ..lineTo(w, 0)
      ..lineTo(w, h * 0.56)
      ..quadraticBezierTo(w * 0.72, h * 0.84, w * 0.28, h * 0.84)
      ..quadraticBezierTo(w * 0.10, h * 0.84, 0, h * 0.79)
      ..close();

    canvas.drawPath(
      darkPath,
      Paint()
        ..color = YerooColors.richBlack
        ..style = PaintingStyle.fill
        ..isAntiAlias = true,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Restaurant card matching the reference horizontal card layout.
class YerooRestaurantCard extends StatelessWidget {
  final Restaurant restaurant;
  final double? distanceKm;
  final VoidCallback onTap;

  const YerooRestaurantCard({
    super.key,
    required this.restaurant,
    required this.distanceKm,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final distanceLabel = distanceKm != null
        ? '${distanceKm!.toStringAsFixed(1)} km'
        : restaurant.neighborhood;

    return SizedBox(
      width: 174,
      child: YerooSurfaceCard(
        borderRadius: YerooRadius.lg,
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(YerooRadius.lg - 1),
              ),
              child: Stack(
                children: [
                  Image.network(
                    restaurant.coverImage,
                    height: 112,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      height: 112,
                      color: YerooColors.richBlack,
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.restaurant_rounded,
                        color: YerooColors.vividYellow,
                        size: 34,
                      ),
                    ),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3.5,
                      ),
                      decoration: BoxDecoration(
                        color: YerooColors.vividYellow,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.star_rounded,
                            color: YerooColors.richBlack,
                            size: 13,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            restaurant.rating.toStringAsFixed(1),
                            style: YerooTypography.caption.copyWith(
                              color: YerooColors.richBlack,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(11, 10, 11, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      restaurant.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: YerooTypography.cardTitle.copyWith(fontSize: 14),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Restaurant • $distanceLabel',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: YerooTypography.cardSubtitle.copyWith(fontSize: 11.5),
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        Icon(
                          Icons.access_time_rounded,
                          size: 13.5,
                          color: YerooColors.mutedOnLight,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            restaurant.deliveryTimeRange,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: YerooTypography.caption.copyWith(
                              fontSize: 11,
                              color: YerooColors.mutedOnLight,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        YerooPrimaryButton(
                          label: 'Order',
                          padding: const EdgeInsets.symmetric(
                            horizontal: 13,
                            vertical: 6,
                          ),
                          fontSize: 11.5,
                          onPressed: onTap,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Multi-service card for Shopping, Package, Laundry, and Others categories.
class YerooServiceCard extends StatelessWidget {
  final DeliveryServiceModel service;
  final double? distanceKm;
  final VoidCallback onRequestTap;

  const YerooServiceCard({
    super.key,
    required this.service,
    required this.distanceKm,
    required this.onRequestTap,
  });

  @override
  Widget build(BuildContext context) {
    final distanceLabel = distanceKm != null
        ? '${distanceKm!.toStringAsFixed(1)} km'
        : service.neighborhood;

    return SizedBox(
      width: 196,
      child: YerooSurfaceCard(
        borderRadius: YerooRadius.lg,
        onTap: onRequestTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(YerooRadius.lg - 1),
              ),
              child: Stack(
                children: [
                  Image.network(
                    service.coverImage,
                    height: 110,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      height: 110,
                      color: YerooColors.richBlack,
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.local_shipping_rounded,
                        color: YerooColors.vividYellow,
                        size: 32,
                      ),
                    ),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3.5,
                      ),
                      decoration: BoxDecoration(
                        color: YerooColors.vividYellow,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.star_rounded,
                            color: YerooColors.richBlack,
                            size: 13,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            service.rating.toStringAsFixed(1),
                            style: YerooTypography.caption.copyWith(
                              color: YerooColors.richBlack,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(11, 10, 11, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      service.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: YerooTypography.cardTitle.copyWith(fontSize: 13.5),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${service.providerName} • $distanceLabel',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: YerooTypography.cardSubtitle.copyWith(fontSize: 11.5),
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        Icon(
                          Icons.access_time_rounded,
                          size: 13,
                          color: YerooColors.mutedOnLight,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            service.estimatedTime,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: YerooTypography.caption.copyWith(fontSize: 11),
                          ),
                        ),
                        const SizedBox(width: 4),
                        YerooPrimaryButton(
                          label: 'Request',
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 6,
                          ),
                          fontSize: 11.5,
                          onPressed: onRequestTap,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Modal sheet for manual Nekemte area selection or retrying GPS tracking.
Future<void> showLocationPickerSheet(
  BuildContext context,
  WidgetRef ref,
  CustomerLocation? current,
) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: YerooColors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(YerooRadius.xxl)),
    ),
    builder: (ctx) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: YerooColors.lightBorder,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Delivery Location (Nekemte)',
                style: YerooTypography.sectionTitle,
              ),
              const SizedBox(height: 4),
              Text(
                current?.trackingStatus == LocationTrackingStatus.gpsActive
                    ? 'GPS is tracking your live location, or choose an area manually.'
                    : 'Location permission is unavailable. Select your delivery neighborhood manually or retry GPS.',
                style: YerooTypography.cardSubtitle,
              ),
              const SizedBox(height: 14),
              YerooSurfaceCard(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                onTap: () {
                  ref.read(manualLocationProvider.notifier).state = null;
                  ref.invalidate(customerLocationProvider);
                  Navigator.pop(ctx);
                },
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: const BoxDecoration(
                        color: YerooColors.vividYellow,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.my_location_rounded,
                        color: YerooColors.richBlack,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Use Live GPS Location',
                            style: YerooTypography.cardTitle.copyWith(fontSize: 14),
                          ),
                          Text(
                            'Automatically track my current coordinates',
                            style: YerooTypography.caption,
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.refresh_rounded,
                      color: YerooColors.richBlack,
                      size: 20,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: nekemteAreas.map((area) {
                  final selected = current?.areaName == area.name &&
                      current?.trackingStatus ==
                          LocationTrackingStatus.manualSelection;
                  return ChoiceChip(
                    label: Text(area.name),
                    selected: selected,
                    backgroundColor: YerooColors.lightSurfaceTint,
                    selectedColor: YerooColors.vividYellow,
                    labelStyle: YerooTypography.caption.copyWith(
                      color: YerooColors.richBlack,
                      fontWeight:
                          selected ? FontWeight.w800 : FontWeight.w600,
                      fontSize: 12.5,
                    ),
                    side: BorderSide(
                      color: selected
                          ? YerooColors.vividYellow
                          : YerooColors.lightBorder,
                    ),
                    onSelected: (_) {
                      ref.read(manualLocationProvider.notifier).state =
                          CustomerLocation(
                        latitude: area.latitude,
                        longitude: area.longitude,
                        isFallback: true,
                        areaName: area.name,
                        trackingStatus: LocationTrackingStatus.manualSelection,
                      );
                      Navigator.pop(ctx);
                    },
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// Modal sheet showing all nearby restaurants ("See All ->").
Future<void> showAllRestaurantsSheet(
  BuildContext context,
  List<Restaurant> restaurants,
  CustomerLocation? location,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: YerooColors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(YerooRadius.xxl)),
    ),
    builder: (ctx) {
      return DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.78,
        maxChildSize: 0.92,
        minChildSize: 0.45,
        builder: (_, scrollController) {
          return Column(
            children: [
              const SizedBox(height: 12),
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: YerooColors.lightBorder,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
                child: YerooSectionHeader(
                  title: 'All Nearest Restaurants (${restaurants.length})',
                ),
              ),
              Expanded(
                child: ListView.separated(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                  itemCount: restaurants.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (_, idx) {
                    final r = restaurants[idx];
                    final dist = location == null
                        ? null
                        : LocationService.distanceInKm(
                            location.latitude,
                            location.longitude,
                            r.latitude,
                            r.longitude,
                          );
                    return YerooSurfaceCard(
                      padding: const EdgeInsets.all(10),
                      onTap: () {
                        Navigator.pop(ctx);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                RestaurantDetailsScreen(restaurantId: r.id),
                          ),
                        );
                      },
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(YerooRadius.md),
                            child: Image.network(
                              r.coverImage,
                              width: 74,
                              height: 74,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(
                                width: 74,
                                height: 74,
                                color: YerooColors.richBlack,
                                child: const Icon(
                                  Icons.restaurant_rounded,
                                  color: YerooColors.vividYellow,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  r.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: YerooTypography.cardTitle,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${r.neighborhood} • ${dist != null ? '${dist.toStringAsFixed(1)} km' : r.deliveryTimeRange}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: YerooTypography.cardSubtitle,
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: YerooColors.vividYellow,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.star_rounded,
                                            size: 12,
                                            color: YerooColors.richBlack,
                                          ),
                                          const SizedBox(width: 2),
                                          Text(
                                            r.rating.toStringAsFixed(1),
                                            style: YerooTypography.caption.copyWith(
                                              color: YerooColors.richBlack,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      r.deliveryTimeRange,
                                      style: YerooTypography.caption,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          YerooPrimaryButton(
                            label: 'Order',
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            fontSize: 12,
                            onPressed: () {
                              Navigator.pop(ctx);
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => RestaurantDetailsScreen(
                                      restaurantId: r.id),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      );
    },
  );
}

/// Modal sheet to submit a non-food delivery request (Shopping, Package, Laundry, Others).
Future<void> showServiceRequestSheet(
  BuildContext context,
  WidgetRef ref, {
  required ServiceCategory category,
  DeliveryServiceModel? preselectedService,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: YerooColors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(YerooRadius.xxl)),
    ),
    builder: (ctx) => _ServiceRequestForm(
      category: category,
      preselectedService: preselectedService,
    ),
  );
}

class _ServiceRequestForm extends ConsumerStatefulWidget {
  final ServiceCategory category;
  final DeliveryServiceModel? preselectedService;

  const _ServiceRequestForm({
    required this.category,
    this.preselectedService,
  });

  @override
  ConsumerState<_ServiceRequestForm> createState() =>
      _ServiceRequestFormState();
}

class _ServiceRequestFormState extends ConsumerState<_ServiceRequestForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  final _detailsController = TextEditingController();
  late final TextEditingController _pickupController;
  final _dropoffController = TextEditingController();
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(
      text: widget.preselectedService?.name ?? '${widget.category.label} Delivery',
    );
    _pickupController = TextEditingController(
      text: widget.preselectedService?.landmark ?? '',
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _detailsController.dispose();
    _pickupController.dispose();
    _dropoffController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);

    final location = ref.read(customerLocationProvider).valueOrNull ??
        CustomerLocation.nekemteCenter;

    try {
      final response = await ApiClient().post('/api/services/requests', {
        'category': widget.category.apiValue,
        'title': _titleController.text.trim(),
        'details': _detailsController.text.trim(),
        'pickupPoint': _pickupController.text.trim(),
        'dropoffPoint': _dropoffController.text.trim(),
        'neighborhood': location.areaName,
        'latitude': location.latitude,
        'longitude': location.longitude,
      });

      if (!mounted) return;
      setState(() => _submitting = false);

      if (response.statusCode == 201) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: YerooColors.richBlack,
            content: Text(
              '${widget.category.label} request submitted! A Yeroo courier will confirm shortly.',
              style: const TextStyle(
                color: YerooColors.vividYellow,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        );
      } else {
        final msg = jsonDecode(response.body)['error'] ?? 'Request failed';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: YerooColors.richBlack,
            content: Text(
              msg.toString(),
              style: const TextStyle(color: YerooColors.white),
            ),
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: YerooColors.richBlack,
          content: Text(
            'Could not reach server. Please try again.',
            style: TextStyle(color: YerooColors.white),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottomInset),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: YerooColors.lightBorder,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              YerooSectionHeader(
                title: 'Request ${widget.category.label} Delivery',
              ),
              const SizedBox(height: 14),
              _lightField(
                controller: _titleController,
                label: 'Service / Item Title',
                hint: 'e.g. Grocery pickup or document courier',
              ),
              const SizedBox(height: 10),
              _lightField(
                controller: _detailsController,
                label: 'Items or Package Details',
                hint: 'Describe what needs to be picked up and delivered',
                maxLines: 2,
              ),
              const SizedBox(height: 10),
              _lightField(
                controller: _pickupController,
                label: 'Pickup Location / Landmark',
                hint: 'e.g. Bake Jama Main Square',
              ),
              const SizedBox(height: 10),
              _lightField(
                controller: _dropoffController,
                label: 'Drop-off Location / Landmark',
                hint: 'e.g. Near Wollega University gate',
              ),
              const SizedBox(height: 16),
              _submitting
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: YerooColors.richBlack,
                      ),
                    )
                  : YerooPrimaryButton(
                      label: 'Submit Delivery Request',
                      showArrow: true,
                      fullWidth: true,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      fontSize: 15,
                      onPressed: _submit,
                    ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _lightField({
    required TextEditingController controller,
    required String label,
    required String hint,
    int maxLines = 1,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      style: YerooTypography.cardTitle.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w500,
      ),
      validator: (v) =>
          (v == null || v.trim().isEmpty) ? '$label is required' : null,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        filled: true,
        fillColor: YerooColors.lightSurfaceTint,
        labelStyle: YerooTypography.cardSubtitle,
        hintStyle: YerooTypography.caption,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(YerooRadius.md),
          borderSide: const BorderSide(color: YerooColors.lightBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(YerooRadius.md),
          borderSide: const BorderSide(color: YerooColors.lightBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(YerooRadius.md),
          borderSide: const BorderSide(
            color: YerooColors.richBlack,
            width: 1.5,
          ),
        ),
      ),
    );
  }
}
