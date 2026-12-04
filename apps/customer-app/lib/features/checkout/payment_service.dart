import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/api_client.dart';
import '../../core/location_service.dart';
import '../cart/cart_provider.dart';

enum PaymentFlowStatus { pendingIntegration, cashOnDelivery }

class PaymentFlowResult {
  final String orderId;
  final String paymentMethod;
  final double amount;
  final PaymentFlowStatus status;
  final String message;

  const PaymentFlowResult({
    required this.orderId,
    required this.paymentMethod,
    required this.amount,
    required this.status,
    required this.message,
  });
}

class PaymentGatewayRequest {
  final String orderId;
  final String providerId;
  final String phoneNumber;
  final double amount;

  const PaymentGatewayRequest({
    required this.orderId,
    required this.providerId,
    required this.phoneNumber,
    required this.amount,
  });
}

class PaymentGatewayResult {
  final String message;

  const PaymentGatewayResult.pendingIntegration(this.message);
}

abstract interface class PaymentGateway {
  Future<PaymentGatewayResult> initiatePayment(PaymentGatewayRequest request);
}

/// The repository currently has no live TeleBirr, CBE Birr, Chapa, or Amole
/// gateway. This adapter leaves the created order pending and never reports a
/// payment as successful.
class UnconfiguredPaymentGateway implements PaymentGateway {
  const UnconfiguredPaymentGateway();

  @override
  Future<PaymentGatewayResult> initiatePayment(
    PaymentGatewayRequest request,
  ) async {
    return const PaymentGatewayResult.pendingIntegration(
      'Payment provider integration is not available yet. Your order is pending and no payment was taken.',
    );
  }
}

class PaymentServiceException implements Exception {
  final String message;

  const PaymentServiceException(this.message);

  @override
  String toString() => message;
}

class PaymentService {
  final PaymentGateway gateway;

  const PaymentService({required this.gateway});

  Future<PaymentFlowResult> submitOrder({
    required CartState cart,
    required CustomerLocation location,
    required String neighborhood,
    required String landmark,
    required String paymentMethod,
    required double amount,
    String phoneNumber = '',
  }) async {
    final response = await ApiClient().post('/api/orders', {
      if (cart.restaurantId != null) 'restaurantId': cart.restaurantId,
      'paymentMethod': paymentMethod,
      'neighborhood': neighborhood,
      'landmark': landmark,
      'latitude': location.latitude,
      'longitude': location.longitude,
      'items': cart.items.map((item) => item.toOrderItemPayload()).toList(),
    });

    if (response.statusCode != 201) {
      var message = 'Could not submit your order. Please try again.';
      try {
        final body = jsonDecode(response.body) as Map<String, dynamic>;
        message = body['error'] as String? ?? message;
      } catch (_) {
        // Keep the default user-facing error when the response is not JSON.
      }
      throw PaymentServiceException(message);
    }

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    final order = body['order'] as Map<String, dynamic>;
    final orderId = order['id'] as String;
    final methodName = paymentMethodName(paymentMethod);

    if (paymentMethod == 'CASH_ON_DELIVERY') {
      return PaymentFlowResult(
        orderId: orderId,
        paymentMethod: methodName,
        amount: amount,
        status: PaymentFlowStatus.cashOnDelivery,
        message: 'Your order is placed. Pay the courier when it arrives.',
      );
    }

    final gatewayResult = await gateway.initiatePayment(
      PaymentGatewayRequest(
        orderId: orderId,
        providerId: paymentMethod,
        phoneNumber: phoneNumber,
        amount: amount,
      ),
    );

    return PaymentFlowResult(
      orderId: orderId,
      paymentMethod: methodName,
      amount: amount,
      status: PaymentFlowStatus.pendingIntegration,
      message: gatewayResult.message,
    );
  }
}

String paymentMethodName(String id) {
  switch (id) {
    case 'CBE_BIRR':
      return 'CBE Birr';
    case 'CHAPA':
      return 'Chapa';
    case 'AMOLE':
      return 'Amole';
    case 'CASH_ON_DELIVERY':
      return 'Cash on Delivery';
    case 'TELEBIRR':
    default:
      return 'TeleBirr';
  }
}

final paymentGatewayProvider = Provider<PaymentGateway>(
  (ref) => const UnconfiguredPaymentGateway(),
);

final paymentServiceProvider = Provider<PaymentService>(
  (ref) => PaymentService(gateway: ref.watch(paymentGatewayProvider)),
);
