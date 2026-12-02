import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/api_client.dart';
import '../../core/location_service.dart';
import '../../core/theme.dart';
import '../cart/cart_provider.dart';
import '../orders/order_tracking_screen.dart';

class PaymentMethodScreen extends ConsumerStatefulWidget {
  final String neighborhood;
  final String landmark;

  const PaymentMethodScreen({
    super.key,
    required this.neighborhood,
    required this.landmark,
  });

  @override
  ConsumerState<PaymentMethodScreen> createState() => _PaymentMethodScreenState();
}

class _PaymentMethodScreenState extends ConsumerState<PaymentMethodScreen> {
  String _selectedMethod = 'TELEBIRR'; // TELEBIRR, CBE_BIRR, CHAPA, AMOLE, CASH_ON_DELIVERY

  final List<Map<String, dynamic>> _methods = [
    {
      'id': 'TELEBIRR',
      'name': 'TeleBirr',
      'subtitle': 'Pay with Ethio Telecom TeleBirr',
      'icon': Icons.phone_android,
      'color': Color(0xFF007DFE),
    },
    {
      'id': 'CBE_BIRR',
      'name': 'CBE Birr',
      'subtitle': 'Commercial Bank of Ethiopia',
      'icon': Icons.account_balance,
      'color': Color(0xFF8E24AA),
    },
    {
      'id': 'CHAPA',
      'name': 'Chapa',
      'subtitle': 'Secure online payment gateway',
      'icon': Icons.credit_card,
      'color': Color(0xFFEC6023),
    },
    {
      'id': 'AMOLE',
      'name': 'Amole',
      'subtitle': 'Dashen Bank digital wallet',
      'icon': Icons.wallet,
      'color': Color(0xFFFFB300),
    },
    {
      'id': 'CASH_ON_DELIVERY',
      'name': 'Cash on Delivery',
      'subtitle': 'Pay the courier at your gate',
      'icon': Icons.local_shipping,
      'color': Color(0xFF1DB954),
    },
  ];

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider);

    return Scaffold(
      backgroundColor: SimboTheme.backgroundDark,
      appBar: AppBar(
        backgroundColor: SimboTheme.backgroundDark,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Choose Payment Method',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 10.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Total Amount Box
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: SimboTheme.surfaceDark,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: SimboTheme.primaryOrange.withValues(alpha: 0.15),
                        width: 1,
                      ),
                    ),
                    child: Column(
                      children: [
                        Text(
                          '${cart.total.toInt()} ETB',
                          style: const TextStyle(
                            color: SimboTheme.primaryOrange,
                            fontSize: 32,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Total amount to pay',
                          style: TextStyle(
                            color: SimboTheme.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'SELECT PAYMENT METHOD',
                    style: TextStyle(
                      color: SimboTheme.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.0,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Payment method rows
                  ..._methods.map((method) {
                    final isSelected = _selectedMethod == method['id'];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12.0),
                      child: InkWell(
                        onTap: () {
                          setState(() {
                            _selectedMethod = method['id'];
                          });
                        },
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: SimboTheme.surfaceDark,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isSelected
                                  ? SimboTheme.primaryOrange
                                  : Colors.white.withValues(alpha: 0.06),
                              width: isSelected ? 1.5 : 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: (method['color'] as Color).withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  method['icon'] as IconData,
                                  color: method['color'] as Color,
                                  size: 22,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      method['name'] as String,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      method['subtitle'] as String,
                                      style: const TextStyle(
                                        color: SimboTheme.textSecondary,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                width: 20,
                                height: 20,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: isSelected
                                        ? SimboTheme.primaryOrange
                                        : Colors.white24,
                                    width: isSelected ? 6 : 2,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),

          // Bottom Button
          Padding(
            padding: const EdgeInsets.all(20.0),
            child: ElevatedButton(
              onPressed: () {
                if (_selectedMethod == 'CASH_ON_DELIVERY') {
                  _createOrderDirectly('CASH_ON_DELIVERY');
                } else {
                  // Navigate to confirmation page for digital methods
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ConfirmPaymentScreen(
                        methodId: _selectedMethod,
                        methodData: _methods.firstWhere((m) => m['id'] == _selectedMethod),
                        neighborhood: widget.neighborhood,
                        landmark: widget.landmark,
                      ),
                    ),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: SimboTheme.primaryOrange,
                foregroundColor: SimboTheme.backgroundDark,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: const BoxDecoration(
                      color: Colors.black12,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: const Text(
                      'N',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  const Spacer(),
                  const Text(
                    'Continue to Pay',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  const SizedBox(width: 28),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _createOrderDirectly(String method) async {
    final cart = ref.read(cartProvider);
    final location = ref.read(customerLocationProvider).valueOrNull ??
        CustomerLocation.nekemteCenter;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(
        child: CircularProgressIndicator(color: SimboTheme.primaryOrange),
      ),
    );

    try {
      final orderPayload = {
        if (cart.restaurantId != null) 'restaurantId': cart.restaurantId,
        'paymentMethod': method,
        'neighborhood': widget.neighborhood,
        'landmark': widget.landmark,
        'latitude': location.latitude,
        'longitude': location.longitude,
        'items': cart.items.map((item) => item.toOrderItemPayload()).toList(),
      };

      final response = await ApiClient().post('/api/orders', orderPayload);
      
      if (!mounted) return;
      Navigator.pop(context); // Close loading dialog

      if (response.statusCode == 201) {
        final body = jsonDecode(response.body);
        final orderData = body['order'];
        final orderId = orderData['id'];

        ref.read(cartProvider.notifier).clearCart();

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => PaymentSuccessfulScreen(
              orderId: orderId,
              paymentMethod: 'Cash on Delivery',
              amount: cart.total,
            ),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to place order.'), backgroundColor: SimboTheme.errorRed),
        );
      }
    } catch (_) {
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Connection error.'), backgroundColor: SimboTheme.errorRed),
      );
    }
  }
}

class ConfirmPaymentScreen extends ConsumerStatefulWidget {
  final String methodId;
  final Map<String, dynamic> methodData;
  final String neighborhood;
  final String landmark;

  const ConfirmPaymentScreen({
    super.key,
    required this.methodId,
    required this.methodData,
    required this.neighborhood,
    required this.landmark,
  });

  @override
  ConsumerState<ConfirmPaymentScreen> createState() => _ConfirmPaymentScreenState();
}

class _ConfirmPaymentScreenState extends ConsumerState<ConfirmPaymentScreen> {
  final _phoneController = TextEditingController();
  bool _isPaying = false;

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider);

    return Scaffold(
      backgroundColor: SimboTheme.backgroundDark,
      appBar: AppBar(
        backgroundColor: SimboTheme.backgroundDark,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Confirm Payment',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Selected payment details box
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: SimboTheme.surfaceDark,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: (widget.methodData['color'] as Color).withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            widget.methodData['icon'] as IconData,
                            color: widget.methodData['color'] as Color,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.methodData['name'] as String,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                widget.methodData['subtitle'] as String,
                                style: const TextStyle(
                                  color: SimboTheme.textSecondary,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  const Text(
                    'Mobile Phone Number',
                    style: TextStyle(
                      color: SimboTheme.textSecondary,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Phone Input with Country Code prefix box
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                        decoration: BoxDecoration(
                          color: SimboTheme.surfaceDark,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
                        ),
                        child: const Text(
                          '+251',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _phoneController,
                          keyboardType: TextInputType.phone,
                          style: const TextStyle(color: Colors.white, fontSize: 16),
                          decoration: const InputDecoration(
                            hintText: '985858585',
                            contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'You will receive a push notification to approve the payment.',
                    style: TextStyle(
                      color: SimboTheme.textSecondary,
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: 32),

                  // Order Total card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: SimboTheme.surfaceDark,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'ORDER TOTAL',
                          style: TextStyle(
                            color: SimboTheme.textSecondary,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${cart.total.toInt()} ETB',
                          style: const TextStyle(
                            color: SimboTheme.primaryOrange,
                            fontSize: 30,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Taxes and service charges included',
                          style: TextStyle(
                            color: SimboTheme.textSecondary,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Bottom Pay Button
          Padding(
            padding: const EdgeInsets.all(20.0),
            child: _isPaying
                ? const Center(child: CircularProgressIndicator(color: SimboTheme.primaryOrange))
                : ElevatedButton(
                    onPressed: _performMockPayment,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF007DFE), // blue payment button
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 28,
                          height: 28,
                          decoration: const BoxDecoration(
                            color: Colors.white12,
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: const Text(
                            'N',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Text(
                          'Pay ${widget.methodData['name']} · ${cart.total.toInt()} ETB',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Spacer(),
                        const SizedBox(width: 28),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  void _performMockPayment() async {
    final phone = _phoneController.text.trim();
    if (phone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter phone number.')),
      );
      return;
    }

    setState(() {
      _isPaying = true;
    });

    final cart = ref.read(cartProvider);
    final location = ref.read(customerLocationProvider).valueOrNull ??
        CustomerLocation.nekemteCenter;

    try {
      final orderPayload = {
        if (cart.restaurantId != null) 'restaurantId': cart.restaurantId,
        'paymentMethod': widget.methodId == 'CBE_BIRR' ? 'CHAPA' : widget.methodId, // backend supports TELEBIRR, CHAPA, CASH_ON_DELIVERY
        'neighborhood': widget.neighborhood,
        'landmark': widget.landmark,
        'latitude': location.latitude,
        'longitude': location.longitude,
        'items': cart.items.map((item) => item.toOrderItemPayload()).toList(),
      };

      final response = await ApiClient().post('/api/orders', orderPayload);

      if (response.statusCode == 201) {
        final body = jsonDecode(response.body);
        final orderData = body['order'];
        final orderId = orderData['id'];

        ref.read(cartProvider.notifier).clearCart();

        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => PaymentSuccessfulScreen(
              orderId: orderId,
              paymentMethod: widget.methodData['name'] as String,
              amount: cart.total,
            ),
          ),
        );
      } else {
        setState(() {
          _isPaying = false;
        });
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Order failed.')),
        );
      }
    } catch (_) {
      setState(() {
        _isPaying = false;
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Connection error.')),
      );
    }
  }
}

class PaymentSuccessfulScreen extends StatelessWidget {
  final String orderId;
  final String paymentMethod;
  final double amount;

  const PaymentSuccessfulScreen({
    super.key,
    required this.orderId,
    required this.paymentMethod,
    required this.amount,
  });

  @override
  Widget build(BuildContext context) {
    // Generate mock transaction ID
    final random = Random();
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final txId = 'TXN' + List.generate(8, (index) => chars[random.nextInt(chars.length)]).join();

    return Scaffold(
      backgroundColor: SimboTheme.backgroundDark,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
          child: Column(
            children: [
              const Spacer(),

              // Animated scale/glow green check icon
              Container(
                width: 90,
                height: 90,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: SimboTheme.successGreen.withValues(alpha: 0.12),
                  border: Border.all(color: SimboTheme.successGreen, width: 2),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.check,
                  color: SimboTheme.successGreen,
                  size: 46,
                ),
              ),
              const SizedBox(height: 30),

              const Text(
                'Payment Successful!',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Your order has been placed and the kitchen has been notified.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: SimboTheme.textSecondary,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 40),

              // Detail box
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: SimboTheme.surfaceDark,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
                ),
                child: Column(
                  children: [
                    _buildDetailRow('Order ID', '#${orderId.substring(0, min(orderId.length, 8)).toUpperCase()}', isOrange: true),
                    const Divider(height: 24),
                    _buildDetailRow('Payment Method', paymentMethod),
                    const Divider(height: 24),
                    _buildDetailRow('Transaction ID', txId),
                    const Divider(height: 24),
                    _buildDetailRow('Amount Paid', '${amount.toInt()} ETB', isGreen: true),
                  ],
                ),
              ),

              const Spacer(),

              // Track Order button
              ElevatedButton(
                onPressed: () {
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(
                      builder: (_) => OrderTrackingScreen(orderId: orderId),
                    ),
                    (route) => route.isFirst,
                  );
                },
                child: const Text('Track My Order →'),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, {bool isOrange = false, bool isGreen = false}) {
    Color valueColor = Colors.white;
    if (isOrange) valueColor = SimboTheme.primaryOrange;
    if (isGreen) valueColor = SimboTheme.successGreen;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: SimboTheme.textSecondary,
            fontSize: 13,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: valueColor,
            fontSize: 13,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}
