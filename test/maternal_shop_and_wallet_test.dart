import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prenava_mobile/features/shop/data/models/shop_order_model.dart';
import 'package:prenava_mobile/features/shop/presentation/pages/shop_orders_page.dart';
import 'package:prenava_mobile/features/shop/presentation/widgets/duitku_qris_dialog.dart';
import 'package:prenava_mobile/features/shop/presentation/providers/shop_order_providers.dart';
import 'package:prenava_mobile/features/wallet/data/models/wallet_model.dart';

class MockShopOrdersNotifier extends ShopOrdersNotifier {
  @override
  ShopOrdersState build() {
    return const ShopOrdersState(
      isLoading: false,
      buyerOrders: [],
      sellerOrders: [],
    );
  }

  @override
  Future<void> loadAllOrders() async {}
}

void main() {
  group('Maternal Community Shop & Wallet Models Test', () {
    test('ShopOrderModel parses correctly from backend JSON', () {
      final json = {
        'id': 101,
        'order_number': 'ORD-20261122-A1B2',
        'buyer_id': 12,
        'seller_id': 15,
        'total_products_amount': '60000.00',
        'platform_fee': '1500.00',
        'total_amount': '61500.00',
        'shipping_method': 'COD_PMB',
        'pickup_location': 'PMB Bidan Siti Coblong',
        'handshake_pin': '4821',
        'status': 'READY_FOR_PICKUP',
        'created_at': '2026-11-22T12:00:00Z',
        'seller': {'name': 'Bunda Sarah'},
        'buyer': {'name': 'Bunda Dina'},
        'items': [
          {
            'id': 1,
            'product_id': 20,
            'product_name': 'Korset Pasca Melahirkan',
            'price': 60000.00,
            'quantity': 1,
            'subtotal': 60000.00,
          }
        ],
        'payment': {
          'merchant_order_id': 'ORD-20261122-A1B2',
          'payment_gateway': 'DUITKU',
          'payment_method': 'NQ',
          'amount': 61500.00,
          'status': 'SUCCESS',
          'qr_string': '00020101021226590014ID.LINKAJA.WWW',
        },
      };

      final order = ShopOrderModel.fromJson(json);

      expect(order.id, 101);
      expect(order.orderNumber, 'ORD-20261122-A1B2');
      expect(order.totalProductsAmount, 60000.00);
      expect(order.platformFee, 1500.00);
      expect(order.totalAmount, 61500.00);
      expect(order.shippingMethod, 'COD_PMB');
      expect(order.pickupLocation, 'PMB Bidan Siti Coblong');
      expect(order.handshakePin, '4821');
      expect(order.status, 'READY_FOR_PICKUP');
      expect(order.sellerName, 'Bunda Sarah');
      expect(order.buyerName, 'Bunda Dina');
      expect(order.items.length, 1);
      expect(order.items.first.productName, 'Korset Pasca Melahirkan');
      expect(order.payment?.paymentGateway, 'DUITKU');
      expect(order.payment?.status, 'SUCCESS');
    });

    test('WalletBalanceModel parses available and pending escrow balance', () {
      final json = {
        'wallet_id': 5,
        'balance_available': '75000.00',
        'balance_pending': '60000.00',
        'wallet_ad': '0.00',
        'wallet_dinkes': '25000.00',
        'recent_withdrawals': [
          {
            'id': 1,
            'withdrawal_number': 'WDR-20261122-1234',
            'amount': '50000.00',
            'fee': '2500.00',
            'net_amount': '47500.00',
            'payout_channel': 'DANA',
            'account_number': '081234567890',
            'account_name': 'Sarah Aminah',
            'status': 'PROCESSED',
          }
        ],
      };

      final balance = WalletBalanceModel.fromJson(json);

      expect(balance.walletId, 5);
      expect(balance.balanceAvailable, 75000.00);
      expect(balance.balancePending, 60000.00);
      expect(balance.walletDinkes, 25000.00);
      expect(balance.recentWithdrawals.length, 1);
      expect(balance.recentWithdrawals.first.netAmount, 47500.00);
      expect(balance.recentWithdrawals.first.payoutChannel, 'DANA');
      expect(balance.recentWithdrawals.first.status, 'PROCESSED');
    });

    test('WalletWithdrawalModel calculates net payout deduction correctly', () {
      final json = {
        'id': 2,
        'withdrawal_number': 'WDR-20261122-ABCD',
        'amount': 100000.00,
        'fee': 2500.00,
        'net_amount': 97500.00,
        'payout_channel': 'GOPAY',
        'account_number': '08987654321',
        'account_name': 'Rina Wati',
        'status': 'PENDING',
      };

      final wdr = WalletWithdrawalModel.fromJson(json);

      expect(wdr.amount, 100000.00);
      expect(wdr.fee, 2500.00);
      expect(wdr.netAmount, 97500.00);
      expect(wdr.status, 'PENDING');
    });
  });

  group('Maternal Community Shop & Wallet Widgets Test', () {
    testWidgets('DuitkuQrisDialog renders QRIS payment elements properly', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DuitkuQrisDialog(
              orderNumber: 'ORD-20261122-TEST',
              totalAmount: 61500.0,
              qrString: '00020101021226590014ID.LINKAJA.WWW',
              paymentUrl: 'https://sandbox.duitku.com/simulator',
              initialPin: '9988',
            ),
          ),
        ),
      );

      expect(find.text('Pembayaran QRIS'), findsOneWidget);
      expect(find.textContaining('61.500'), findsOneWidget);
      expect(find.text('Sudah termasuk biaya platform Rp 1.500'), findsOneWidget);
      expect(find.text('No: ORD-20261122-TEST'), findsOneWidget);
      expect(find.text('Cek Status Pembayaran'), findsOneWidget);
    });

    testWidgets('ShopOrdersPage renders tabs for buyer and seller orders', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            shopOrdersProvider.overrideWith(() => MockShopOrdersNotifier()),
          ],
          child: const MaterialApp(
            home: ShopOrdersPage(),
          ),
        ),
      );

      expect(find.text('Pesanan Komunitas Bunda'), findsOneWidget);
      expect(find.text('Pembelian Saya'), findsOneWidget);
      expect(find.text('Penjualan Saya'), findsOneWidget);
    });
  });
}
