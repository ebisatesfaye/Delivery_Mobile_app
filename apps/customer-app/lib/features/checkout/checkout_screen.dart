import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/location_service.dart';
import '../../core/widgets/yeroo_components.dart';
import '../../core/yeroo_design_system.dart';
import '../cart/cart_provider.dart';
import '../home/shared_bottom_nav.dart';
import 'checkout_components.dart';
import 'payment_screens.dart';

class CheckoutScreen extends ConsumerWidget {
  const CheckoutScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(cartProvider);

    return Scaffold(
      backgroundColor: YerooColors.white,
      body: Column(
        children: [
          const CheckoutAppHeader(),
          Expanded(
            child: cart.items.isEmpty
                ? Center(
                    child: Text(
                      'Your cart is empty.',
                      style: YerooTypography.cardSubtitle.copyWith(
                        fontSize: 14,
                      ),
                    ),
                  )
                : SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Center(
                          child: Text(
                            'Checkout',
                            style: YerooTypography.sectionTitle.copyWith(
                              fontSize: 22,
                            ),
                          ),
                        ),
                        const SizedBox(height: 30),
                        Text(
                          'Order Summary',
                          style: YerooTypography.sectionTitle.copyWith(
                            fontSize: 17,
                          ),
                        ),
                        const SizedBox(height: 12),
                        _OrderItemsCard(cart: cart),
                        const SizedBox(height: 12),
                        _OrderPriceBreakdown(cart: cart),
                      ],
                    ),
                  ),
          ),
          if (cart.items.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: YerooPrimaryButton(
                label: 'Continue to Payment',
                fullWidth: true,
                showArrow: false,
                padding: const EdgeInsets.symmetric(vertical: 16),
                fontSize: 16,
                onPressed: () {
                  final location =
                      ref.read(customerLocationProvider).valueOrNull ??
                      CustomerLocation.nekemteCenter;
                  if (location.isFallback ||
                      location.trackingStatus !=
                          LocationTrackingStatus.gpsActive) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'A current GPS location is required to continue.',
                        ),
                      ),
                    );
                    return;
                  }

                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => PaymentMethodScreen(
                        amount: cart.total,
                        neighborhood: location.areaName,
                        landmark: 'GPS location',
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
      bottomNavigationBar: const YerooSharedBottomNav(activeIndex: 0),
    );
  }
}

class _OrderItemsCard extends StatelessWidget {
  final CartState cart;

  const _OrderItemsCard({required this.cart});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: YerooColors.white,
        borderRadius: BorderRadius.circular(YerooRadius.lg),
        border: Border.all(color: YerooColors.lightBorder),
      ),
      child: Column(
        children: [
          for (var index = 0; index < cart.items.length; index++) ...[
            if (index > 0) ...[const Divider(height: 18)],
            _OrderItemRow(item: cart.items[index]),
          ],
        ],
      ),
    );
  }
}

class _OrderItemRow extends StatelessWidget {
  final CartItem item;

  const _OrderItemRow({required this.item});

  @override
  Widget build(BuildContext context) {
    final optionText = [
      if (item.variant != null) item.variant!.name,
      ...item.addons.map((addon) => addon.name),
    ].join(' · ');

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(YerooRadius.md),
          child: Image.network(
            item.imageUrl,
            width: 72,
            height: 72,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => Container(
              width: 72,
              height: 72,
              color: YerooColors.lightSurfaceTint,
              alignment: Alignment.center,
              child: const Icon(
                Icons.restaurant_rounded,
                color: YerooColors.richBlack,
                size: 28,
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
                '${item.displayName}  x${item.quantity}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: YerooTypography.cardTitle.copyWith(fontSize: 14),
              ),
              const SizedBox(height: 5),
              Text(
                '${_formatEtb(item.unitPrice)} ETB',
                style: YerooTypography.cardSubtitle.copyWith(fontSize: 12),
              ),
              if (optionText.isNotEmpty) ...[
                const SizedBox(height: 3),
                Text(
                  optionText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: YerooTypography.caption,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: 8),
        Text(
          '${_formatEtb(item.totalPrice)} ETB',
          style: YerooTypography.cardTitle.copyWith(fontSize: 13),
        ),
      ],
    );
  }
}

class _OrderPriceBreakdown extends StatelessWidget {
  final CartState cart;

  const _OrderPriceBreakdown({required this.cart});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      decoration: BoxDecoration(
        color: YerooColors.white,
        borderRadius: BorderRadius.circular(YerooRadius.lg),
        border: Border.all(color: YerooColors.lightBorder),
      ),
      child: Column(
        children: [
          _PriceRow(label: 'Subtotal', amount: cart.subtotal),
          const SizedBox(height: 8),
          _PriceRow(label: 'Delivery Fee', amount: cart.deliveryFee),
          const Divider(height: 22),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total',
                style: YerooTypography.sectionTitle.copyWith(fontSize: 20),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: YerooColors.vividYellow,
                  borderRadius: BorderRadius.circular(YerooRadius.sm),
                ),
                child: Text(
                  '${_formatEtb(cart.total)} ETB',
                  style: YerooTypography.cardTitle.copyWith(fontSize: 17),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PriceRow extends StatelessWidget {
  final String label;
  final double amount;

  const _PriceRow({required this.label, required this.amount});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: YerooTypography.cardSubtitle.copyWith(fontSize: 14)),
        Text(
          '${_formatEtb(amount)} ETB',
          style: YerooTypography.cardTitle.copyWith(fontSize: 14),
        ),
      ],
    );
  }
}

String _formatEtb(double amount) => NumberFormat('#,##0.##').format(amount);
