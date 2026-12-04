import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/location_service.dart';
import '../../core/widgets/yeroo_components.dart';
import '../../core/yeroo_design_system.dart';
import '../cart/cart_provider.dart';
import '../home/home_providers.dart';
import '../home/shared_bottom_nav.dart';
import 'checkout_components.dart';
import 'payment_models.dart';
import 'payment_service.dart';

class PaymentMethodScreen extends ConsumerStatefulWidget {
  final double amount;
  final String neighborhood;
  final String landmark;

  const PaymentMethodScreen({
    super.key,
    required this.amount,
    required this.neighborhood,
    required this.landmark,
  });

  @override
  ConsumerState<PaymentMethodScreen> createState() =>
      _PaymentMethodScreenState();
}

class _PaymentMethodScreenState extends ConsumerState<PaymentMethodScreen> {
  bool _submittingCashOrder = false;

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider);
    final selectedId = ref.watch(selectedPaymentMethodProvider);
    final selectedMethod = paymentMethodById(selectedId);

    return Scaffold(
      backgroundColor: YerooColors.white,
      body: Column(
        children: [
          const CheckoutAppHeader(),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Choose Payment Method',
                style: YerooTypography.sectionTitle.copyWith(fontSize: 22),
              ),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _PaymentAmountCard(amount: widget.amount),
                  const SizedBox(height: 22),
                  Text(
                    'SELECT PAYMENT METHOD',
                    style: YerooTypography.caption.copyWith(
                      color: YerooColors.richBlack,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                    ),
                  ),
                  const SizedBox(height: 12),
                  for (final method in paymentMethodOptions) ...[
                    PaymentMethodCard(
                      method: method,
                      selected: method.id == selectedId,
                      onTap: () {
                        ref.read(selectedPaymentMethodProvider.notifier).state =
                            method.id;
                      },
                    ),
                    const SizedBox(height: 10),
                  ],
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: _PaymentActionButton(
              label: selectedMethod.id == 'CASH_ON_DELIVERY'
                  ? 'Place Order'
                  : 'Continue to Pay',
              isLoading: _submittingCashOrder,
              onPressed: cart.items.isEmpty || _submittingCashOrder
                  ? null
                  : () => _continueWithMethod(selectedMethod),
            ),
          ),
        ],
      ),
      bottomNavigationBar: const YerooSharedBottomNav(activeIndex: 0),
    );
  }

  void _continueWithMethod(PaymentMethodOption method) {
    if (method.id == 'CASH_ON_DELIVERY') {
      _submitCashOrder();
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ConfirmPaymentScreen(
          methodId: method.id,
          amount: widget.amount,
          neighborhood: widget.neighborhood,
          landmark: widget.landmark,
        ),
      ),
    );
  }

  Future<void> _submitCashOrder() async {
    if (_submittingCashOrder) return;
    final location = ref.read(customerLocationProvider).valueOrNull;
    if (location == null ||
        location.isFallback ||
        location.trackingStatus != LocationTrackingStatus.gpsActive) {
      _showError('A current GPS location is required to place your order.');
      return;
    }

    setState(() => _submittingCashOrder = true);
    try {
      final result = await ref
          .read(paymentServiceProvider)
          .submitOrder(
            cart: ref.read(cartProvider),
            location: location,
            neighborhood: widget.neighborhood,
            landmark: widget.landmark,
            paymentMethod: 'CASH_ON_DELIVERY',
            amount: widget.amount,
          );
      if (!mounted) return;
      ref.read(cartProvider.notifier).clearCart();
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => PaymentResultScreen(result: result)),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _submittingCashOrder = false);
      _showError(_paymentErrorMessage(error));
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}

class ConfirmPaymentScreen extends ConsumerStatefulWidget {
  final String methodId;
  final double amount;
  final String neighborhood;
  final String landmark;

  const ConfirmPaymentScreen({
    super.key,
    required this.methodId,
    required this.amount,
    required this.neighborhood,
    required this.landmark,
  });

  @override
  ConsumerState<ConfirmPaymentScreen> createState() =>
      _ConfirmPaymentScreenState();
}

class _ConfirmPaymentScreenState extends ConsumerState<ConfirmPaymentScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _phoneController;
  bool _isSubmitting = false;

  PaymentMethodOption get _method => paymentMethodById(widget.methodId);

  @override
  void initState() {
    super.initState();
    _phoneController = TextEditingController(
      text: ref.read(paymentPhoneNumberProvider),
    );
  }

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: YerooColors.white,
      body: Column(
        children: [
          const CheckoutAppHeader(),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Confirm Payment',
                style: YerooTypography.sectionTitle.copyWith(fontSize: 22),
              ),
            ),
          ),
          Expanded(
            child: Form(
              key: _formKey,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 4, 18, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _ProviderSummaryCard(method: _method),
                    const SizedBox(height: 18),
                    Text(
                      'Mobile Phone Number',
                      style: YerooTypography.cardTitle.copyWith(fontSize: 14),
                    ),
                    const SizedBox(height: 9),
                    PhoneNumberInput(
                      controller: _phoneController,
                      onChanged: (value) =>
                          ref.read(paymentPhoneNumberProvider.notifier).state =
                              value,
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: YerooColors.yellowTint,
                        borderRadius: BorderRadius.circular(YerooRadius.md),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.info_outline_rounded,
                            color: YerooColors.richBlack,
                            size: 20,
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Text(
                              'Payment approval notifications will be available when this provider is connected.',
                              style: YerooTypography.cardSubtitle.copyWith(
                                color: YerooColors.richBlack,
                                fontSize: 11.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    _OrderTotalCard(amount: widget.amount),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: _PaymentActionButton(
              label:
                  'Pay with ${_method.name} · ${_formatEtb(widget.amount)} ETB',
              isLoading: _isSubmitting,
              onPressed: _isSubmitting ? null : _submitPayment,
            ),
          ),
        ],
      ),
      bottomNavigationBar: AbsorbPointer(
        absorbing: _isSubmitting,
        child: const YerooSharedBottomNav(activeIndex: 0),
      ),
    );
  }

  Future<void> _submitPayment() async {
    if (_isSubmitting || !_formKey.currentState!.validate()) return;

    final location = ref.read(customerLocationProvider).valueOrNull;
    if (location == null ||
        location.isFallback ||
        location.trackingStatus != LocationTrackingStatus.gpsActive) {
      _showError('A current GPS location is required to place your order.');
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final result = await ref
          .read(paymentServiceProvider)
          .submitOrder(
            cart: ref.read(cartProvider),
            location: location,
            neighborhood: widget.neighborhood,
            landmark: widget.landmark,
            paymentMethod: widget.methodId,
            amount: widget.amount,
            phoneNumber: '+251${_phoneController.text.trim()}',
          );
      if (!mounted) return;
      ref.read(cartProvider.notifier).clearCart();
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => PaymentResultScreen(result: result)),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      _showError(_paymentErrorMessage(error));
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}

class PhoneNumberInput extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  const PhoneNumberInput({
    super.key,
    required this.controller,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: YerooColors.white,
            borderRadius: BorderRadius.circular(YerooRadius.md),
            border: Border.all(color: YerooColors.lightBorder),
          ),
          child: const Row(
            children: [
              Text(
                '+251',
                style: TextStyle(
                  color: YerooColors.richBlack,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(width: 3),
              Icon(
                Icons.keyboard_arrow_down_rounded,
                color: YerooColors.mutedOnLight,
                size: 18,
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: TextFormField(
            controller: controller,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.done,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(9),
            ],
            onChanged: onChanged,
            style: YerooTypography.cardTitle.copyWith(
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
            decoration: InputDecoration(
              hintText: '985858585',
              hintStyle: YerooTypography.cardSubtitle.copyWith(fontSize: 14),
              filled: true,
              fillColor: YerooColors.white,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 13,
                vertical: 14,
              ),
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
                  color: YerooColors.vividYellow,
                  width: 1.6,
                ),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(YerooRadius.md),
                borderSide: const BorderSide(color: YerooColors.richBlack),
              ),
              focusedErrorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(YerooRadius.md),
                borderSide: const BorderSide(
                  color: YerooColors.richBlack,
                  width: 1.4,
                ),
              ),
            ),
            validator: _validateEthiopianPhone,
          ),
        ),
      ],
    );
  }
}

class PaymentResultScreen extends ConsumerWidget {
  final PaymentFlowResult result;

  const PaymentResultScreen({super.key, required this.result});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isCashOnDelivery = result.status == PaymentFlowStatus.cashOnDelivery;
    final shortOrderId = result.orderId.length > 8
        ? result.orderId.substring(0, 8)
        : result.orderId;

    return Scaffold(
      backgroundColor: YerooColors.white,
      body: Column(
        children: [
          const CheckoutAppHeader(showBackButton: false),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 30, 20, 20),
              child: Column(
                children: [
                  Container(
                    width: 76,
                    height: 76,
                    decoration: BoxDecoration(
                      color: YerooColors.yellowTint,
                      shape: BoxShape.circle,
                      border: Border.all(color: YerooColors.vividYellow),
                    ),
                    child: Icon(
                      isCashOnDelivery
                          ? Icons.local_shipping_rounded
                          : Icons.hourglass_top_rounded,
                      color: YerooColors.richBlack,
                      size: 36,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    isCashOnDelivery ? 'Order Placed' : 'Payment Pending',
                    textAlign: TextAlign.center,
                    style: YerooTypography.sectionTitle.copyWith(fontSize: 23),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    result.message,
                    textAlign: TextAlign.center,
                    style: YerooTypography.cardSubtitle.copyWith(fontSize: 13),
                  ),
                  const SizedBox(height: 24),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: YerooColors.lightSurfaceTint,
                      borderRadius: BorderRadius.circular(YerooRadius.lg),
                      border: Border.all(color: YerooColors.lightBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'ORDER REFERENCE',
                          style: TextStyle(
                            color: YerooColors.mutedOnLight,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.6,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          '#${shortOrderId.toUpperCase()}',
                          style: YerooTypography.cardTitle.copyWith(
                            fontSize: 17,
                          ),
                        ),
                        const Divider(height: 24),
                        _ResultRow(
                          label: 'Payment Method',
                          value: result.paymentMethod,
                        ),
                        const SizedBox(height: 10),
                        _ResultRow(
                          label: 'Order Total',
                          value: '${_formatEtb(result.amount)} ETB',
                        ),
                        const SizedBox(height: 10),
                        _ResultRow(
                          label: 'Status',
                          value: isCashOnDelivery
                              ? 'Pay on delivery'
                              : 'Awaiting provider setup',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 26),
                  YerooPrimaryButton(
                    label: 'View Orders',
                    fullWidth: true,
                    showArrow: true,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    fontSize: 15,
                    onPressed: () {
                      ref.read(currentTabProvider.notifier).state = 2;
                      Navigator.of(context).popUntil((route) => route.isFirst);
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: const YerooSharedBottomNav(activeIndex: 2),
    );
  }
}

class _PaymentAmountCard extends StatelessWidget {
  final double amount;

  const _PaymentAmountCard({required this.amount});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: YerooColors.lightSurfaceTint,
        borderRadius: BorderRadius.circular(YerooRadius.lg),
        border: Border.all(color: YerooColors.lightBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: YerooColors.vividYellow,
              borderRadius: BorderRadius.circular(YerooRadius.md),
            ),
            child: const Icon(
              Icons.receipt_long_rounded,
              color: YerooColors.richBlack,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Total amount to pay',
                  style: YerooTypography.cardSubtitle.copyWith(fontSize: 12),
                ),
                const SizedBox(height: 2),
                Text(
                  '${_formatEtb(amount)} ETB',
                  style: YerooTypography.sectionTitle.copyWith(fontSize: 22),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProviderSummaryCard extends StatelessWidget {
  final PaymentMethodOption method;

  const _ProviderSummaryCard({required this.method});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: YerooColors.lightSurfaceTint,
        borderRadius: BorderRadius.circular(YerooRadius.lg),
        border: Border.all(color: YerooColors.lightBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: method.iconBackground,
              borderRadius: BorderRadius.circular(YerooRadius.md),
            ),
            child: Icon(method.icon, color: method.iconColor, size: 25),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(method.name, style: YerooTypography.cardTitle),
                const SizedBox(height: 3),
                Text(method.description, style: YerooTypography.cardSubtitle),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OrderTotalCard extends StatelessWidget {
  final double amount;

  const _OrderTotalCard({required this.amount});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: YerooColors.lightSurfaceTint,
        borderRadius: BorderRadius.circular(YerooRadius.lg),
        border: Border.all(color: YerooColors.lightBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'ORDER TOTAL',
            style: YerooTypography.caption.copyWith(
              color: YerooColors.subtleOnLight,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${_formatEtb(amount)} ETB',
            style: YerooTypography.sectionTitle.copyWith(fontSize: 28),
          ),
          const SizedBox(height: 3),
          Text(
            'Taxes and service charges included',
            style: YerooTypography.cardSubtitle.copyWith(fontSize: 11.5),
          ),
        ],
      ),
    );
  }
}

class _PaymentActionButton extends StatelessWidget {
  final String label;
  final bool isLoading;
  final VoidCallback? onPressed;

  const _PaymentActionButton({
    required this.label,
    required this.isLoading,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Container(
        height: 54,
        width: double.infinity,
        decoration: BoxDecoration(
          color: YerooColors.vividYellow,
          borderRadius: BorderRadius.circular(YerooRadius.pill),
        ),
        alignment: Alignment.center,
        child: const SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(
            strokeWidth: 2.4,
            color: YerooColors.richBlack,
          ),
        ),
      );
    }

    return YerooPrimaryButton(
      label: label,
      onPressed: onPressed,
      fullWidth: true,
      padding: const EdgeInsets.symmetric(vertical: 16),
      fontSize: 15,
    );
  }
}

class _ResultRow extends StatelessWidget {
  final String label;
  final String value;

  const _ResultRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: YerooTypography.cardSubtitle),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: YerooTypography.cardTitle.copyWith(fontSize: 13),
          ),
        ),
      ],
    );
  }
}

String? _validateEthiopianPhone(String? value) {
  final digits = (value ?? '').trim();
  if (!RegExp(r'^[79]\d{8}$').hasMatch(digits)) {
    return 'Enter a valid 9-digit Ethiopian mobile number.';
  }
  return null;
}

String _formatEtb(double amount) => NumberFormat('#,##0.##').format(amount);

String _paymentErrorMessage(Object error) => error is PaymentServiceException
    ? error.message
    : 'Could not submit the order. Please try again.';
