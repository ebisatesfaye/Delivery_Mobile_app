// ignore_for_file: use_null_aware_elements

import 'dart:convert';
import 'package:flutter/material.dart';
import 'order_model.dart';
import '../../core/api_client.dart';
import '../../core/socket_client.dart';
import '../../core/theme.dart';

class OrderTrackingScreen extends StatefulWidget {
  final String orderId;
  const OrderTrackingScreen({super.key, required this.orderId});

  @override
  State<OrderTrackingScreen> createState() => _OrderTrackingScreenState();
}

class _OrderTrackingScreenState extends State<OrderTrackingScreen> {
  OrderModel? _order;
  bool _isLoading = true;
  String? _error;
  final SocketClient _socketClient = SocketClient();

  @override
  void initState() {
    super.initState();
    _fetchOrder();
    _setupWebSocket();
  }

  void _fetchOrder() async {
    try {
      final response = await ApiClient().get('/api/orders/${widget.orderId}');
      if (response.statusCode == 200) {
        setState(() {
          _order = OrderModel.fromJson(jsonDecode(response.body));
          _isLoading = false;
        });
      } else {
        setState(() {
          _error = 'Failed to load order tracking details';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _error = 'Connection error';
        _isLoading = false;
      });
    }
  }

  void _setupWebSocket() {
    _socketClient.connect();
    _socketClient.joinOrderRoom(widget.orderId);
    _socketClient.listenToOrderUpdates((payload) {
      final orderData = payload['data'];
      if (orderData != null && mounted) {
        setState(() {
          _order = OrderModel.fromJson(orderData);
        });
      }
    });
  }

  @override
  void dispose() {
    _socketClient.stopListeningToOrderUpdates();
    super.dispose();
  }

  // Simulate order status changes directly from mock admin actions
  Future<void> _simulateStatusUpdate(
    String status, {
    String? paymentStatus,
  }) async {
    try {
      await ApiClient().patch('/api/orders/${widget.orderId}/status', {
        'status': status,
        if (paymentStatus != null) 'paymentStatus': paymentStatus,
      }, authenticated: false);
    } catch (e) {
      // Handle error quietly in simulator
    }
  }

  int _getStatusStep(String status) {
    switch (status) {
      case 'PENDING':
        return 0;
      case 'CONFIRMED':
        return 1;
      case 'PREPARING':
        return 2;
      case 'OUT_FOR_DELIVERY':
        return 3;
      case 'DELIVERED':
        return 4;
      default:
        return 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: SimboTheme.primaryGold),
        ),
      );
    }

    if (_error != null || _order == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Order Tracking')),
        body: Center(child: Text(_error ?? 'Order not found')),
      );
    }

    final activeStep = _getStatusStep(_order!.status);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Track Order'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _fetchOrder),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Map Visual Abstraction (Vector representation of delivery progress)
            Container(
              height: 220,
              width: double.infinity,
              color: Colors.grey[100],
              child: Stack(
                children: [
                  // Vector Grid / Path Lines
                  Positioned.fill(child: CustomPaint(painter: GridPainter())),
                  // Restaurant Pin
                  const Positioned(
                    left: 50,
                    top: 80,
                    child: Column(
                      children: [
                        Icon(
                          Icons.restaurant,
                          color: SimboTheme.secondaryCharcoal,
                          size: 28,
                        ),
                        Text(
                          'Kitchen',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Customer GPS Pin
                  Positioned(
                    right: 50,
                    bottom: 40,
                    child: Column(
                      children: [
                        const Icon(
                          Icons.home,
                          color: SimboTheme.accentGreen,
                          size: 30,
                        ),
                        Text(
                          _order!.neighborhood,
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Moving Courier (If OUT_FOR_DELIVERY)
                  if (activeStep >= 3)
                    AnimatedPositioned(
                      duration: const Duration(seconds: 2),
                      left: activeStep == 4 ? 310 : 180,
                      top: activeStep == 4 ? 120 : 90,
                      child: const Column(
                        children: [
                          Icon(
                            Icons.delivery_dining,
                            color: SimboTheme.primaryGold,
                            size: 36,
                          ),
                          Text(
                            'Courier',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: SimboTheme.primaryGold,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),

            // Step Progress Track
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _order!.restaurantName,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'Order ID: ${_order!.id.substring(0, 8)}... | Status: ${_order!.status}',
                    style: const TextStyle(
                      color: SimboTheme.textMuted,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Visual Steps
                  _buildTrackStep(
                    0,
                    'Order Placed',
                    'Sent to restaurant',
                    activeStep,
                  ),
                  _buildTrackStep(
                    1,
                    'Order Confirmed',
                    'Accepted by kitchen',
                    activeStep,
                  ),
                  _buildTrackStep(
                    2,
                    'Preparing Food',
                    'Chef is cooking your meal',
                    activeStep,
                  ),
                  _buildTrackStep(
                    3,
                    'Out for Delivery',
                    'Courier is on the way to your GPS location',
                    activeStep,
                  ),
                  _buildTrackStep(
                    4,
                    'Delivered',
                    'Enjoy your food!',
                    activeStep,
                  ),

                  const Divider(height: 40),

                  // GPS delivery location
                  const Text(
                    'GPS Delivery Location',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Area: ${_order!.neighborhood}\n${_order!.latitude.toStringAsFixed(6)}, ${_order!.longitude.toStringAsFixed(6)}',
                    style: const TextStyle(color: SimboTheme.textMuted),
                  ),

                  const SizedBox(height: 16),

                  // Payment Details
                  const Text(
                    'Payment Details',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Method: ${_order!.paymentMethod} | Status: ${_order!.paymentStatus}',
                    style: const TextStyle(color: SimboTheme.textMuted),
                  ),

                  const Divider(height: 40),

                  // Real-time Simulator Panel
                  Theme(
                    data: Theme.of(
                      context,
                    ).copyWith(dividerColor: Colors.transparent),
                    child: ExpansionTile(
                      title: const Row(
                        children: [
                          Icon(Icons.science, color: SimboTheme.primaryGold),
                          SizedBox(width: 8),
                          Text(
                            'Real-Time Simulator Panel',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: SimboTheme.secondaryCharcoal,
                            ),
                          ),
                        ],
                      ),
                      subtitle: const Text(
                        'Change statuses to test WebSockets & Redis Pub/Sub',
                        style: TextStyle(fontSize: 11),
                      ),
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10.0),
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              ActionChip(
                                label: const Text('Confirm Order'),
                                onPressed: () =>
                                    _simulateStatusUpdate('CONFIRMED'),
                              ),
                              ActionChip(
                                label: const Text('Start Preparing'),
                                onPressed: () =>
                                    _simulateStatusUpdate('PREPARING'),
                              ),
                              ActionChip(
                                label: const Text('Dispatch Courier'),
                                onPressed: () =>
                                    _simulateStatusUpdate('OUT_FOR_DELIVERY'),
                              ),
                              ActionChip(
                                label: const Text('Complete Delivery'),
                                onPressed: () => _simulateStatusUpdate(
                                  'DELIVERED',
                                  paymentStatus: 'PAID',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTrackStep(
    int stepIndex,
    String title,
    String description,
    int activeStep,
  ) {
    final isDone = activeStep >= stepIndex;
    final isCurrent = activeStep == stepIndex;

    Color iconColor = Colors.grey[300]!;
    if (isDone) iconColor = SimboTheme.accentGreen;
    if (isCurrent) iconColor = SimboTheme.primaryGold;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: iconColor,
              ),
              child: isDone
                  ? const Icon(Icons.check, color: Colors.white, size: 14)
                  : null,
            ),
            if (stepIndex < 4)
              Container(
                width: 2,
                height: 35,
                color: activeStep > stepIndex
                    ? SimboTheme.accentGreen
                    : Colors.grey[200],
              ),
          ],
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: isDone
                      ? SimboTheme.secondaryCharcoal
                      : Colors.grey[400],
                ),
              ),
              Text(
                description,
                style: TextStyle(
                  fontSize: 12,
                  color: isDone ? SimboTheme.textMuted : Colors.grey[400],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.grey[200]!
      ..strokeWidth = 1.0;

    for (double i = 0; i < size.width; i += 20) {
      canvas.drawLine(Offset(i, 0), Offset(i, size.height), paint);
    }
    for (double i = 0; i < size.height; i += 20) {
      canvas.drawLine(Offset(0, i), Offset(size.width, i), paint);
    }

    // Draw routing path
    final pathPaint = Paint()
      ..color = SimboTheme.primaryGold.withValues(alpha: 0.5)
      ..strokeWidth = 3.0
      ..style = PaintingStyle.stroke;

    final path = Path()
      ..moveTo(60, 95)
      ..lineTo(160, 95)
      ..lineTo(160, 160)
      ..lineTo(325, 160)
      ..lineTo(325, 60);

    canvas.drawPath(path, pathPaint);
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}
