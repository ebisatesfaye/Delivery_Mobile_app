import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/location_service.dart';
import '../cart/cart_provider.dart';
import '../../core/theme.dart';
import 'payment_screens.dart';

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  final _landmarkController = TextEditingController();

  final List<String> _neighborhoods = [
    'Bake Jama',
    'Burka Jato',
    'Cheleleki',
    'Darge',
    'Keso',
    'Komto',
    'Kumsa Moroda',
  ];
  String _selectedNeighborhood = 'Bake Jama';

  @override
  void dispose() {
    _landmarkController.dispose();
    super.dispose();
  }

  void _proceedToPayment() {
    if (!_formKey.currentState!.validate()) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PaymentMethodScreen(
          neighborhood: _selectedNeighborhood,
          landmark: _landmarkController.text.trim(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider);
    final locationAsync = ref.watch(customerLocationProvider);

    if (cart.items.isEmpty) {
      return Scaffold(
        backgroundColor: SimboTheme.backgroundDark,
        appBar: AppBar(
          backgroundColor: SimboTheme.backgroundDark,
          title: const Text('Checkout'),
        ),
        body: const Center(
          child: Text(
            'Your basket is empty.',
            style: TextStyle(color: SimboTheme.textSecondary),
          ),
        ),
      );
    }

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
          'Checkout',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      body: Form(
        key: _formKey,
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 10.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'DELIVERY INFORMATION (NEKEMTE)',
                      style: TextStyle(
                        color: SimboTheme.textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Location Card
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: SimboTheme.surfaceDark,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.my_location,
                                color: SimboTheme.successGreen,
                                size: 22,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  locationAsync.when(
                                    data: (location) => location.isFallback
                                        ? 'Using Nekemte center. Enable location for accurate delivery.'
                                        : 'Current location will be sent to the courier.',
                                    loading: () => 'Getting your current location...',
                                    error: (_, __) => 'Using Nekemte center. Enable location for accurate delivery.',
                                  ),
                                  style: const TextStyle(
                                    color: SimboTheme.textSecondary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const Divider(height: 30),
                          DropdownButtonFormField<String>(
                            value: _selectedNeighborhood,
                            dropdownColor: SimboTheme.surfaceDark,
                            decoration: const InputDecoration(
                              labelText: 'Neighborhood',
                              prefixIcon: Icon(Icons.map_outlined),
                            ),
                            items: _neighborhoods.map((n) {
                              return DropdownMenuItem(
                                value: n,
                                child: Text(n),
                              );
                            }).toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setState(() {
                                  _selectedNeighborhood = val;
                                });
                              }
                            },
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _landmarkController,
                            maxLines: 2,
                            decoration: const InputDecoration(
                              labelText: 'Landmarks / Address Details',
                              hintText: 'e.g. Near Wollega University gate, blue building.',
                              prefixIcon: Icon(Icons.place_outlined),
                            ),
                            validator: (val) => val == null || val.trim().isEmpty
                                ? 'Please specify landmarks for delivery'
                                : null,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    const Text(
                      'ORDER SUMMARY',
                      style: TextStyle(
                        color: SimboTheme.textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Order items breakdown
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: SimboTheme.surfaceDark,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
                      ),
                      child: Column(
                        children: [
                          ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: cart.items.length,
                            separatorBuilder: (_, __) => const Divider(height: 24),
                            itemBuilder: (context, idx) {
                              final item = cart.items[idx];
                              return Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${item.displayName}  x${item.quantity}',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 15,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        if (item.variant != null) ...[
                                          const SizedBox(height: 2),
                                          Text(
                                            'Size: ${item.variant!.name}',
                                            style: const TextStyle(
                                              color: SimboTheme.textSecondary,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ],
                                        if (item.addons.isNotEmpty) ...[
                                          const SizedBox(height: 2),
                                          Text(
                                            'Addons: ${item.addons.map((a) => a.name).join(", ")}',
                                            style: const TextStyle(
                                              color: SimboTheme.textSecondary,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  Text(
                                    '${item.totalPrice.toInt()} ETB',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                          const Divider(height: 32),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Subtotal',
                                style: TextStyle(color: SimboTheme.textSecondary, fontSize: 13),
                              ),
                              Text(
                                '${cart.subtotal.toInt()} ETB',
                                style: const TextStyle(color: Colors.white, fontSize: 13),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Delivery Fee',
                                style: TextStyle(color: SimboTheme.textSecondary, fontSize: 13),
                              ),
                              Text(
                                '${cart.deliveryFee.toInt()} ETB',
                                style: const TextStyle(color: Colors.white, fontSize: 13),
                              ),
                            ],
                          ),
                          const Divider(height: 24),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Total',
                                style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
                              ),
                              Text(
                                '${cart.total.toInt()} ETB',
                                style: const TextStyle(
                                  color: SimboTheme.primaryOrange,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Continue Button
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: ElevatedButton(
                onPressed: _proceedToPayment,
                style: ElevatedButton.styleFrom(
                  backgroundColor: SimboTheme.primaryOrange,
                  foregroundColor: SimboTheme.backgroundDark,
                ),
                child: const Text('Continue to Payment'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
