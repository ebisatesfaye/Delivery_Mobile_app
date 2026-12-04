import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/yeroo_design_system.dart';

class PaymentMethodOption {
  final String id;
  final String name;
  final String description;
  final IconData icon;
  final Color iconColor;
  final Color iconBackground;

  const PaymentMethodOption({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
    required this.iconColor,
    required this.iconBackground,
  });
}

const paymentMethodOptions = <PaymentMethodOption>[
  PaymentMethodOption(
    id: 'TELEBIRR',
    name: 'TeleBirr',
    description: 'Pay with Ethio Telecom TeleBirr',
    icon: Icons.phone_android_rounded,
    iconColor: Color(0xFF4C35E8),
    iconBackground: Color(0xFFF0EDFF),
  ),
  PaymentMethodOption(
    id: 'CBE_BIRR',
    name: 'CBE Birr',
    description: 'Commercial Bank of Ethiopia',
    icon: Icons.account_balance_rounded,
    iconColor: Color(0xFF8E24AA),
    iconBackground: Color(0xFFF7EAFE),
  ),
  PaymentMethodOption(
    id: 'CHAPA',
    name: 'Chapa',
    description: 'Secure online payment gateway',
    icon: Icons.credit_card_rounded,
    iconColor: Color(0xFFF36B32),
    iconBackground: Color(0xFFFFF0E9),
  ),
  PaymentMethodOption(
    id: 'AMOLE',
    name: 'Amole',
    description: 'Dashen Bank digital wallet',
    icon: Icons.account_balance_wallet_rounded,
    iconColor: YerooColors.richBlack,
    iconBackground: YerooColors.vividYellow,
  ),
  PaymentMethodOption(
    id: 'CASH_ON_DELIVERY',
    name: 'Cash on Delivery',
    description: 'Pay the courier when your order arrives',
    icon: Icons.delivery_dining_rounded,
    iconColor: YerooColors.richBlack,
    iconBackground: YerooColors.lightSurfaceTint,
  ),
];

PaymentMethodOption paymentMethodById(String id) =>
    paymentMethodOptions.firstWhere(
      (method) => method.id == id,
      orElse: () => paymentMethodOptions.first,
    );

final selectedPaymentMethodProvider = StateProvider<String>(
  (ref) => 'TELEBIRR',
);

final paymentPhoneNumberProvider = StateProvider<String>((ref) => '');
