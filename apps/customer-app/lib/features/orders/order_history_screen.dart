import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'order_model.dart';
import 'order_tracking_screen.dart';
import '../../core/api_client.dart';
import '../../core/theme.dart';

class OrderHistoryScreen extends StatefulWidget {
  const OrderHistoryScreen({super.key});

  @override
  State<OrderHistoryScreen> createState() => _OrderHistoryScreenState();
}

class _OrderHistoryScreenState extends State<OrderHistoryScreen> {
  List<OrderModel> _orders = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetchOrders();
  }

  void _fetchOrders() async {
    try {
      final response = await ApiClient().get('/api/orders');
      if (response.statusCode == 200) {
        final List data = jsonDecode(response.body);
        setState(() {
          _orders = data.map((json) => OrderModel.fromJson(json)).toList();
          _isLoading = false;
        });
      } else {
        setState(() {
          _error = 'Failed to load order history';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _error = 'Connection error. Check backend.';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.canPop(context);

    return Scaffold(
      backgroundColor: SimboTheme.backgroundDark,
      appBar: AppBar(
        backgroundColor: SimboTheme.backgroundDark,
        elevation: 0,
        leading: canPop
            ? IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                onPressed: () => Navigator.pop(context),
              )
            : null,
        title: const Text(
          'My Orders',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: SimboTheme.primaryOrange),
            )
          : _error != null
              ? Center(child: Text(_error!, style: const TextStyle(color: SimboTheme.errorRed)))
              : _orders.isEmpty
                  ? const Center(
                      child: Text(
                        'You haven\'t placed any orders yet.',
                        style: TextStyle(color: SimboTheme.textSecondary),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(16.0),
                      itemCount: _orders.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final order = _orders[index];
                        final dateString = DateFormat('MMM d, yyyy - h:mm a').format(order.createdAt);

                        return Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: SimboTheme.surfaceDark,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.white.withValues(alpha: 0.04)),
                          ),
                          child: InkWell(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => OrderTrackingScreen(orderId: order.id),
                                ),
                              );
                            },
                            child: Row(
                              children: [
                                // Left image
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: order.restaurantCoverImage != null
                                      ? Image.network(
                                          order.restaurantCoverImage!,
                                          width: 52,
                                          height: 52,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, __, ___) => Container(
                                            width: 52,
                                            height: 52,
                                            color: SimboTheme.surfaceElevated,
                                            child: const Icon(Icons.restaurant, color: SimboTheme.textSecondary),
                                          ),
                                        )
                                      : Container(
                                          width: 52,
                                          height: 52,
                                          color: SimboTheme.surfaceElevated,
                                          child: const Icon(Icons.restaurant, color: SimboTheme.textSecondary),
                                        ),
                                ),
                                const SizedBox(width: 14),

                                // Mid details
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        order.restaurantName,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 15,
                                          fontWeight: FontWeight.bold,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        '${order.items.fold<int>(0, (sum, i) => sum + i.quantity)} items • $dateString',
                                        style: const TextStyle(
                                          color: SimboTheme.textSecondary,
                                          fontSize: 11,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: _getStatusBgColor(order.status),
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          order.status,
                                          style: TextStyle(
                                            fontSize: 9,
                                            fontWeight: FontWeight.bold,
                                            color: _getStatusTextColor(order.status),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                // Right price & chevron
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      '${order.total.toInt()} ETB',
                                      style: const TextStyle(
                                        color: SimboTheme.primaryOrange,
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    const Icon(
                                      Icons.chevron_right,
                                      color: SimboTheme.textSecondary,
                                      size: 20,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
    );
  }

  Color _getStatusBgColor(String status) {
    switch (status) {
      case 'PENDING':
        return Colors.amber.withValues(alpha: 0.15);
      case 'CONFIRMED':
        return Colors.blue.withValues(alpha: 0.15);
      case 'PREPARING':
        return Colors.purple.withValues(alpha: 0.15);
      case 'OUT_FOR_DELIVERY':
        return Colors.orange.withValues(alpha: 0.15);
      case 'DELIVERED':
        return SimboTheme.successGreen.withValues(alpha: 0.15);
      case 'CANCELLED':
        return SimboTheme.errorRed.withValues(alpha: 0.15);
      default:
        return Colors.grey.withValues(alpha: 0.15);
    }
  }

  Color _getStatusTextColor(String status) {
    switch (status) {
      case 'PENDING':
        return Colors.amber[300]!;
      case 'CONFIRMED':
        return Colors.blue[300]!;
      case 'PREPARING':
        return Colors.purple[300]!;
      case 'OUT_FOR_DELIVERY':
        return Colors.orange[300]!;
      case 'DELIVERED':
        return SimboTheme.successGreen;
      case 'CANCELLED':
        return SimboTheme.errorRed;
      default:
        return Colors.grey[300]!;
    }
  }
}
