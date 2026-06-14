import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../cart/cart_provider.dart';
import '../orders/order_tracking_screen.dart';
import '../../core/api_client.dart';
import '../../core/theme.dart';

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  final _landmarkController = TextEditingController();
  
  final List<String> _neighborhoods = ['Bole', 'Kazanchis', 'Piassa', 'Saris', 'Megenagna', 'CMC'];
  String _selectedNeighborhood = 'Bole';
  String _paymentMethod = 'CASH_ON_DELIVERY'; // CASH_ON_DELIVERY, TELEBIRR, CHAPA
  bool _isPlacingOrder = false;

  @override
  void initState() {
    super.initState();
    _prefillLandmark();
  }

  void _prefillLandmark() async {
    // Prefill with defaults if available, otherwise blank
    _landmarkController.text = 'Behind Edna Mall, next to church';
  }

  @override
  void dispose() {
    _landmarkController.dispose();
    super.dispose();
  }

  void _placeOrder() async {
    if (!_formKey.currentState!.validate()) return;

    final cart = ref.read(cartProvider);
    if (cart.items.isEmpty) return;

    setState(() {
      _isPlacingOrder = true;
    });

    try {
      final orderPayload = {
        'restaurantId': cart.restaurantId,
        'paymentMethod': _paymentMethod,
        'neighborhood': _selectedNeighborhood,
        'landmark': _landmarkController.text.trim(),
        'latitude': 9.0122,
        'longitude': 38.7569,
        'items': cart.items.map((item) {
          return {
            'menuItemId': item.menuItem.id,
            'quantity': item.quantity,
            if (item.variant != null) 'variantId': item.variant!.id,
            'addonIds': item.addons.map((a) => a.id).toList()
          };
        }).toList()
      };

      final response = await ApiClient().post('/api/orders', orderPayload);

      if (!mounted) return;

      if (response.statusCode == 201) {
        final body = jsonDecode(response.body);
        final orderData = body['order'];
        final checkoutUrl = body['checkoutUrl'];
        final orderId = orderData['id'];

        // Clear cart
        ref.read(cartProvider.notifier).clearCart();

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Order Placed Successfully!'),
            backgroundColor: SimboTheme.accentGreen,
            behavior: SnackBarBehavior.floating,
          ),
        );

        if (checkoutUrl != null) {
          final uri = Uri.parse(checkoutUrl);
          if (await canLaunchUrl(uri)) {
            // Launch payment gateway simulation
            await launchUrl(uri, mode: LaunchMode.externalApplication);
          }
        }

        // Navigate to Order Status Tracking
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => OrderTrackingScreen(orderId: orderId),
          ),
        );
      } else {
        final err = jsonDecode(response.body)['error'] ?? 'Failed to place order';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(err), backgroundColor: SimboTheme.errorRed),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Connection error. Could not place order.'), backgroundColor: SimboTheme.errorRed),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isPlacingOrder = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider);

    if (cart.items.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Checkout')),
        body: const Center(
          child: Text('Your basket is empty.'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Checkout'),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Delivery Location Details (Addis specific landmarks)
              const Text(
                'Delivery Information (Addis Ababa)',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: SimboTheme.secondaryCharcoal),
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.map_outlined, color: SimboTheme.primaryGold),
                          const SizedBox(width: 10),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              value: _selectedNeighborhood,
                              decoration: const InputDecoration(
                                labelText: 'Select Neighborhood',
                                border: InputBorder.none,
                                filled: false,
                                contentPadding: EdgeInsets.zero,
                              ),
                              items: _neighborhoods.map((n) {
                                return DropdownMenuItem(value: n, child: Text(n));
                              }).toList(),
                              onChanged: (val) {
                                if (val != null) {
                                  setState(() {
                                    _selectedNeighborhood = val;
                                  });
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 20),
                      TextFormField(
                        controller: _landmarkController,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Landmarks / Address Details',
                          hintText: 'e.g. Behind Edna Mall, next to CBE, blue gate.',
                          border: InputBorder.none,
                          filled: false,
                          contentPadding: EdgeInsets.zero,
                          prefixIcon: Icon(Icons.place_outlined, color: SimboTheme.primaryGold),
                        ),
                        validator: (val) => val == null || val.trim().isEmpty ? 'Please specify landmarks for delivery' : null,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Payment Methods
              const Text(
                'Select Payment Method',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: SimboTheme.secondaryCharcoal),
              ),
              const SizedBox(height: 12),
              Card(
                child: Column(
                  children: [
                    RadioListTile<String>(
                      title: const Text('Cash on Delivery'),
                      subtitle: const Text('Pay the courier at your gate'),
                      secondary: const Icon(Icons.payments, color: Colors.green),
                      value: 'CASH_ON_DELIVERY',
                      groupValue: _paymentMethod,
                      activeColor: SimboTheme.primaryGold,
                      onChanged: (val) => setState(() => _paymentMethod = val!),
                    ),
                    const Divider(height: 1),
                    RadioListTile<String>(
                      title: const Text('telebirr'),
                      subtitle: const Text('Simulate ethio telecom digital checkout'),
                      secondary: const Icon(Icons.phone_iphone, color: Color(0xFF007DFE)),
                      value: 'TELEBIRR',
                      groupValue: _paymentMethod,
                      activeColor: SimboTheme.primaryGold,
                      onChanged: (val) => setState(() => _paymentMethod = val!),
                    ),
                    const Divider(height: 1),
                    RadioListTile<String>(
                      title: const Text('Chapa'),
                      subtitle: const Text('Simulate local bank/card checkout'),
                      secondary: const Icon(Icons.credit_card, color: Color(0xFFEC6023)),
                      value: 'CHAPA',
                      groupValue: _paymentMethod,
                      activeColor: SimboTheme.primaryGold,
                      onChanged: (val) => setState(() => _paymentMethod = val!),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Order Items Summary
              const Text(
                'Order Summary',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: SimboTheme.secondaryCharcoal),
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: cart.items.length,
                        separatorBuilder: (_, __) => const Divider(height: 20),
                        itemBuilder: (context, idx) {
                          final item = cart.items[idx];
                          return Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${item.menuItem.name} x${item.quantity}',
                                      style: const TextStyle(fontWeight: FontWeight.bold),
                                    ),
                                    if (item.variant != null)
                                      Text(
                                        'Size: ${item.variant!.name}',
                                        style: const TextStyle(fontSize: 11, color: SimboTheme.textMuted),
                                      ),
                                    if (item.addons.isNotEmpty)
                                      Text(
                                        'Addons: ${item.addons.map((a) => a.name).join(", ")}',
                                        style: const TextStyle(fontSize: 11, color: SimboTheme.textMuted),
                                      ),
                                  ],
                                ),
                              ),
                              Text(
                                '${item.totalPrice.toInt()} ETB',
                                style: const TextStyle(fontWeight: FontWeight.w600),
                              ),
                            ],
                          );
                        },
                      ),
                      const Divider(height: 30),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Subtotal', style: TextStyle(color: SimboTheme.textMuted)),
                          Text('${cart.subtotal.toInt()} ETB'),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Delivery Fee', style: TextStyle(color: SimboTheme.textMuted)),
                          Text('${cart.deliveryFee.toInt()} ETB'),
                        ],
                      ),
                      const Divider(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Total Price', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                          Text(
                            '${cart.total.toInt()} ETB',
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: SimboTheme.accentGreen),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 30),

              // Place Order Button
              _isPlacingOrder
                  ? const Center(child: CircularProgressIndicator(color: SimboTheme.primaryGold))
                  : ElevatedButton(
                      onPressed: _placeOrder,
                      child: Text('Place Order - ${cart.total.toInt()} ETB'),
                    ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}
