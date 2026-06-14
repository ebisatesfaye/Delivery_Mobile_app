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
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Orders'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: SimboTheme.primaryGold))
          : _error != null
              ? Center(child: Text(_error!))
              : _orders.isEmpty
                  ? const Center(
                      child: Text(
                        'You haven\'t placed any orders yet.',
                        style: TextStyle(color: SimboTheme.textMuted),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(16.0),
                      itemCount: _orders.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final order = _orders[index];
                        final dateString = DateFormat('MMM d, yyyy - h:mm a').format(order.createdAt);

                        return Card(
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            leading: ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: order.restaurantCoverImage != null
                                  ? Image.network(
                                      order.restaurantCoverImage!,
                                      width: 50,
                                      height: 50,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) => Container(
                                        width: 50,
                                        height: 50,
                                        color: Colors.grey[200],
                                        child: const Icon(Icons.restaurant, size: 24, color: Colors.grey),
                                      ),
                                    )
                                  : Container(
                                      width: 50,
                                      height: 50,
                                      color: Colors.grey[200],
                                      child: const Icon(Icons.restaurant, size: 24, color: Colors.grey),
                                    ),
                            ),
                            title: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    order.restaurantName,
                                    style: const TextStyle(fontWeight: FontWeight.bold),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                Text(
                                  '${order.total.toInt()} ETB',
                                  style: const TextStyle(fontWeight: FontWeight.bold, color: SimboTheme.accentGreen),
                                ),
                              ],
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 4),
                                Text(
                                  '${order.items.fold<int>(0, (sum, i) => sum + i.quantity)} items • $dateString',
                                  style: const TextStyle(fontSize: 12, color: SimboTheme.textMuted),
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
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: _getStatusTextColor(order.status),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            trailing: const Icon(Icons.chevron_right, color: SimboTheme.textMuted),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => OrderTrackingScreen(orderId: order.id),
                                ),
                              );
                            },
                          ),
                        );
                      },
                    ),
    );
  }

  Color _getStatusBgColor(String status) {
    switch (status) {
      case 'PENDING':
        return Colors.amber[50]!;
      case 'CONFIRMED':
        return Colors.blue[50]!;
      case 'PREPARING':
        return Colors.purple[50]!;
      case 'OUT_FOR_DELIVERY':
        return Colors.orange[50]!;
      case 'DELIVERED':
        return Colors.green[50]!;
      case 'CANCELLED':
        return Colors.red[50]!;
      default:
        return Colors.grey[50]!;
    }
  }

  Color _getStatusTextColor(String status) {
    switch (status) {
      case 'PENDING':
        return Colors.amber[800]!;
      case 'CONFIRMED':
        return Colors.blue[800]!;
      case 'PREPARING':
        return Colors.purple[800]!;
      case 'OUT_FOR_DELIVERY':
        return Colors.orange[800]!;
      case 'DELIVERED':
        return Colors.green[800]!;
      case 'CANCELLED':
        return Colors.red[800]!;
      default:
        return Colors.grey[800]!;
    }
  }
}
