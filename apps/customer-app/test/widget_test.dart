import 'package:customer_app/core/location_service.dart';
import 'package:customer_app/features/cart/cart_provider.dart';
import 'package:customer_app/features/checkout/checkout_screen.dart';
import 'package:customer_app/features/checkout/payment_service.dart';
import 'package:customer_app/features/shop/shop_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:customer_app/main.dart';

const _gpsLocation = CustomerLocation(
  latitude: 9.0901,
  longitude: 36.5501,
  areaName: 'Nekemte',
  isFallback: false,
);

void main() {
  testWidgets('app starts with a granted GPS location', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          locationServiceProvider.overrideWithValue(_GrantedLocationService()),
        ],
        child: const SimboDeliveryApp(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(SimboDeliveryApp), findsOneWidget);
    expect(find.text('Location access is required'), findsNothing);
  });

  testWidgets('checkout navigates through payment selection and confirmation', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          customerLocationProvider.overrideWith((ref) async => _gpsLocation),
          cartProvider.overrideWith((ref) => _PopulatedCartNotifier()),
          paymentServiceProvider.overrideWith(
            (ref) => const _SuccessfulTestPaymentService(),
          ),
        ],
        child: const MaterialApp(home: CheckoutScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Checkout'), findsOneWidget);
    expect(find.text('Test product  x1'), findsOneWidget);
    await tester.tap(find.text('Continue to Payment'));
    await tester.pumpAndSettle();

    expect(find.text('Choose Payment Method'), findsOneWidget);
    expect(find.text('TeleBirr'), findsOneWidget);
    await tester.tap(find.text('Continue to Pay'));
    await tester.pumpAndSettle();

    expect(find.text('Confirm Payment'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), '912345678');
    await tester.tap(find.text('Pay with TeleBirr · 150 ETB'));
    await tester.pumpAndSettle();

    expect(find.text('Payment Pending'), findsOneWidget);
    expect(find.text('Test gateway response.'), findsOneWidget);
  });
}

class _GrantedLocationService extends LocationService {
  @override
  Future<CustomerLocation> requestCurrentLocation() async => _gpsLocation;

  @override
  Future<CustomerLocation> getCurrentLocation() async => _gpsLocation;
}

class _PopulatedCartNotifier extends CartNotifier {
  _PopulatedCartNotifier() {
    state = CartState(
      items: [
        CartItem(
          sourceType: CartSourceType.shop,
          sourceDeliveryFee: 50,
          shopProduct: const ShopProductModel(
            id: 'product-1',
            vendorId: 'vendor-1',
            vendorName: 'Test vendor',
            vendorDeliveryFee: 50,
            vendorNeighborhood: 'Nekemte',
            vendorDeliveryTimeRange: '25-40 min',
            vendorLatitude: 9.09,
            vendorLongitude: 36.55,
            name: 'Test product',
            description: '',
            brand: '',
            category: 'More',
            price: 100,
            imageUrl: '',
            rating: 4.5,
            reviewCount: 1,
            inStock: true,
            isPopular: false,
          ),
          quantity: 1,
        ),
      ],
    );
  }
}

class _SuccessfulTestPaymentService extends PaymentService {
  const _SuccessfulTestPaymentService()
    : super(gateway: const UnconfiguredPaymentGateway());

  @override
  Future<PaymentFlowResult> submitOrder({
    required CartState cart,
    required CustomerLocation location,
    required String neighborhood,
    required String landmark,
    required String paymentMethod,
    required double amount,
    String phoneNumber = '',
  }) async => PaymentFlowResult(
    orderId: 'test-order-1',
    paymentMethod: 'TeleBirr',
    amount: amount,
    status: PaymentFlowStatus.pendingIntegration,
    message: 'Test gateway response.',
  );
}
