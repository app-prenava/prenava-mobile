import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/datasources/shop_remote_datasource.dart';
import '../../data/models/shop_order_model.dart';
import 'shop_providers.dart';

class ShopOrdersState {
  final bool isLoading;
  final List<ShopOrderModel> buyerOrders;
  final List<ShopOrderModel> sellerOrders;
  final String? errorMessage;
  final String? successMessage;

  const ShopOrdersState({
    this.isLoading = false,
    this.buyerOrders = const [],
    this.sellerOrders = const [],
    this.errorMessage,
    this.successMessage,
  });

  ShopOrdersState copyWith({
    bool? isLoading,
    List<ShopOrderModel>? buyerOrders,
    List<ShopOrderModel>? sellerOrders,
    String? errorMessage,
    String? successMessage,
  }) {
    return ShopOrdersState(
      isLoading: isLoading ?? this.isLoading,
      buyerOrders: buyerOrders ?? this.buyerOrders,
      sellerOrders: sellerOrders ?? this.sellerOrders,
      errorMessage: errorMessage,
      successMessage: successMessage,
    );
  }
}

class ShopOrdersNotifier extends Notifier<ShopOrdersState> {
  ShopRemoteDatasource get _datasource => ref.read(shopRemoteDatasourceProvider);

  @override
  ShopOrdersState build() {
    Future.microtask(() => loadAllOrders());
    return const ShopOrdersState();
  }

  Future<void> loadAllOrders() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final buyerList = await _datasource.getBuyerOrders();
      final sellerList = await _datasource.getSellerOrders();

      state = state.copyWith(
        isLoading: false,
        buyerOrders: buyerList,
        sellerOrders: sellerList,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString().replaceAll('Exception: ', ''),
      );
    }
  }

  Future<Map<String, dynamic>?> checkout({
    required int productId,
    int quantity = 1,
    String shippingMethod = 'COD_PMB',
    String? pickupLocation,
    String? courierCode,
    String? courierService,
    double? shippingCost,
    String? recipientName,
    String? recipientPhone,
    String? destinationAddress,
    String? destinationPostalCode,
    String? notes,
    String paymentMethod = 'SP',
  }) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final res = await _datasource.checkoutOrder(
        productId: productId,
        quantity: quantity,
        shippingMethod: shippingMethod,
        pickupLocation: pickupLocation,
        courierCode: courierCode,
        courierService: courierService,
        shippingCost: shippingCost,
        recipientName: recipientName,
        recipientPhone: recipientPhone,
        destinationAddress: destinationAddress,
        destinationPostalCode: destinationPostalCode,
        notes: notes,
        paymentMethod: paymentMethod,
      );

      state = state.copyWith(
        isLoading: false,
        successMessage: 'Pesanan berhasil dibuat.',
      );

      await loadAllOrders();
      return res['data'] as Map<String, dynamic>?;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString().replaceAll('Exception: ', ''),
      );
      return null;
    }
  }

  Future<bool> verifyHandshakePin(dynamic orderId, String pin) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final res = await _datasource.verifyHandshakePin(orderId, pin);
      state = state.copyWith(
        isLoading: false,
        successMessage: res['message']?.toString() ?? 'Serah terima barang berhasil diverifikasi.',
      );
      await loadAllOrders();
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString().replaceAll('Exception: ', ''),
      );
      return false;
    }
  }

  Future<bool> checkPaymentStatus(String orderNumber) async {
    try {
      final res = await _datasource.checkDuitkuPaymentStatus(orderNumber);
      final isPaid = res['data']?['is_paid'] == true;
      if (isPaid) {
        await loadAllOrders();
      }
      return isPaid;
    } catch (_) {
      return false;
    }
  }

  Future<Map<String, dynamic>?> simulateSandboxPayment(String orderNumber) async {
    try {
      final res = await _datasource.simulateSandboxPayment(orderNumber);
      await loadAllOrders();
      final data = res['data'];
      if (data is Map<String, dynamic>) {
        return data;
      }
      return {'order_number': orderNumber};
    } catch (e) {
      state = state.copyWith(
        errorMessage: e.toString().replaceAll('Exception: ', ''),
      );
      return null;
    }
  }

  Future<bool> shipOrder(dynamic orderId) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final res = await _datasource.shipOrder(orderId);
      state = state.copyWith(
        isLoading: false,
        successMessage: res['message']?.toString() ?? 'Resi pengiriman berhasil diterbitkan.',
      );
      await loadAllOrders();
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString().replaceAll('Exception: ', ''),
      );
      return false;
    }
  }

  Future<bool> confirmDelivery(dynamic orderId) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final res = await _datasource.confirmDelivery(orderId);
      state = state.copyWith(
        isLoading: false,
        successMessage: res['message']?.toString() ?? 'Pesanan selesai dan dana telah dicairkan ke penjual.',
      );
      await loadAllOrders();
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString().replaceAll('Exception: ', ''),
      );
      return false;
    }
  }

  Future<bool> cancelOrder(dynamic orderId) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      await _datasource.cancelOrder(orderId);
      state = state.copyWith(
        isLoading: false,
        successMessage: 'Pesanan berhasil dibatalkan.',
      );
      await loadAllOrders();
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString().replaceAll('Exception: ', ''),
      );
      return false;
    }
  }

  void clearMessages() {
    state = state.copyWith(errorMessage: null, successMessage: null);
  }
}

final shopOrdersProvider = NotifierProvider<ShopOrdersNotifier, ShopOrdersState>(() {
  return ShopOrdersNotifier();
});
