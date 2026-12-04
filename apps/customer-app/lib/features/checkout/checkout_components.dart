import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/location_service.dart';
import '../../core/widgets/yeroo_components.dart';
import '../../core/yeroo_design_system.dart';
import '../home/home_providers.dart';
import '../home/home_widgets.dart';
import 'payment_models.dart';

class CheckoutAppHeader extends ConsumerWidget {
  final bool showBackButton;

  const CheckoutAppHeader({super.key, this.showBackButton = true});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final location = ref.watch(customerLocationProvider).valueOrNull;

    return YerooAppHeader(
      showBackButton: showBackButton,
      showLocationDetails: false,
      areaName: location?.areaName ?? 'Nekemte',
      locationStatusText: 'Current GPS delivery location',
      onLocationTap: () {
        showLocationPickerSheet(context, ref);
      },
      onProfileTap: () {
        ref.read(currentTabProvider.notifier).state = 3;
        Navigator.of(context).popUntil((route) => route.isFirst);
      },
    );
  }
}

class PaymentMethodCard extends StatelessWidget {
  final PaymentMethodOption method;
  final bool selected;
  final VoidCallback onTap;

  const PaymentMethodCard({
    super.key,
    required this.method,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          constraints: const BoxConstraints(minHeight: 82),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: YerooColors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected
                  ? YerooColors.vividYellow
                  : YerooColors.lightBorder,
              width: selected ? 1.6 : 1,
            ),
            boxShadow: selected ? YerooShadows.card : null,
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: method.iconBackground,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(method.icon, color: method.iconColor, size: 25),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(method.name, style: YerooTypography.cardTitle),
                    const SizedBox(height: 3),
                    Text(
                      method.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: YerooTypography.cardSubtitle.copyWith(
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                width: 21,
                height: 21,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected
                        ? YerooColors.vividYellow
                        : YerooColors.subtleOnLight,
                    width: selected ? 6 : 1.5,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
