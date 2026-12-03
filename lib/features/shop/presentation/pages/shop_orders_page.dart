import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../providers/shop_order_providers.dart';
import '../providers/shop_providers.dart';
import '../../data/models/shop_order_model.dart';
import '../widgets/duitku_qris_dialog.dart';

class ShopOrdersPage extends ConsumerStatefulWidget {
  const ShopOrdersPage({super.key});

  @override
  ConsumerState<ShopOrdersPage> createState() => _ShopOrdersPageState();
}

class _ShopOrdersPageState extends ConsumerState<ShopOrdersPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(shopOrdersProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black, size: 20),
          onPressed: () => context.pop(),
        ),
        title: const Text(
          'Pesanan Komunitas Bunda',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        centerTitle: true,
        bottom: TabBar(
          controller: _tabController,
          labelColor: const Color(0xFFFA6978),
          unselectedLabelColor: Colors.grey,
          indicatorColor: const Color(0xFFFA6978),
          indicatorWeight: 3,
          labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          tabs: const [
            Tab(text: 'Pembelian Saya'),
            Tab(text: 'Penjualan Saya'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildBuyerOrdersList(state),
          _buildSellerOrdersList(state),
        ],
      ),
    );
  }

  Widget _buildBuyerOrdersList(ShopOrdersState state) {
    if (state.isLoading && state.buyerOrders.isEmpty) {
      return const Center(child: CircularProgressIndicator(color: Color(0xFFFA6978)));
    }

    if (state.buyerOrders.isEmpty) {
      return _buildEmptyState(
        icon: Icons.shopping_bag_outlined,
        title: 'Belum Ada Pembelian',
        description: 'Bunda belum memiliki riwayat pembelian barang di etalase komunitas.',
      );
    }

    return RefreshIndicator(
      color: const Color(0xFFFA6978),
      onRefresh: () => ref.read(shopOrdersProvider.notifier).loadAllOrders(),
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: state.buyerOrders.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final order = state.buyerOrders[index];
          return _buildBuyerOrderCard(order);
        },
      ),
    );
  }

  Widget _buildSellerOrdersList(ShopOrdersState state) {
    if (state.isLoading && state.sellerOrders.isEmpty) {
      return const Center(child: CircularProgressIndicator(color: Color(0xFFFA6978)));
    }

    if (state.sellerOrders.isEmpty) {
      return _buildEmptyState(
        icon: Icons.storefront_outlined,
        title: 'Belum Ada Penjualan',
        description: 'Barang yang Bunda posting belum ada yang membeli saat ini.',
      );
    }

    return RefreshIndicator(
      color: const Color(0xFFFA6978),
      onRefresh: () => ref.read(shopOrdersProvider.notifier).loadAllOrders(),
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: state.sellerOrders.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final order = state.sellerOrders[index];
          return _buildSellerOrderCard(order);
        },
      ),
    );
  }

  Widget _buildBuyerOrderCard(ShopOrderModel order) {
    final currencyFormat = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
    final isReadyForPickup = order.status == 'READY_FOR_PICKUP';
    final isPendingPayment = order.status == 'PENDING_PAYMENT';
    final isCompleted = order.status == 'COMPLETED';

    final firstItem = order.items.isNotEmpty ? order.items.first : null;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Order Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                order.orderNumber,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF1E293B)),
              ),
              _buildStatusBadge(order.status),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 12),

          // Product Summary
          if (firstItem != null) ...[
            Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.shopping_bag, color: Color(0xFF94A3B8)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        firstItem.productName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${firstItem.quantity} barang x ${currencyFormat.format(firstItem.price)}',
                        style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],

          // Total & Platform Fee
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Total Pembayaran (Inc. Fee)',
                style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
              ),
              Text(
                currencyFormat.format(order.totalAmount),
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFFFA6978)),
              ),
            ],
          ),

          if (order.pickupLocation != null) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(Icons.location_on_outlined, size: 14, color: Color(0xFF64748B)),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    'Lokasi: ${order.pickupLocation}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                  ),
                ),
              ],
            ),
          ],

          // PIN Serah Terima (Jika status READY_FOR_PICKUP)
          if (isReadyForPickup && order.handshakePin != null) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF0F3),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFA6978)),
              ),
              child: Column(
                children: [
                  const Text(
                    'TUNJUKKAN PIN INI KE PENJUAL SAAT SERAH TERIMA',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFFFA6978)),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    order.handshakePin!,
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 6,
                      color: Color(0xFFFA6978),
                    ),
                  ),
                ],
              ),
            ),
          ],

          if (isPendingPayment) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.qr_code_2, size: 18),
                label: const Text('Bayar Sekarang via QRIS'),
                onPressed: () {
                  DuitkuQrisDialog.show(
                    context,
                    orderNumber: order.orderNumber,
                    totalAmount: order.totalAmount,
                    qrString: order.payment?.qrString,
                    paymentUrl: order.payment?.paymentUrl,
                    initialPin: order.handshakePin,
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFA6978),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                ),
              ),
            ),
          ],

          if (order.isNationalCourier && order.trackingNumber != null) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFF0F9FF),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFBAE6FD)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Kurir: ${(order.courierCode ?? '').toUpperCase()} ${(order.courierService ?? '').toUpperCase()}',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF0369A1)),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'No. Resi: ${order.trackingNumber}',
                    style: const TextStyle(fontSize: 12, color: Color(0xFF0C4A6E)),
                  ),
                  if (order.shippingStatus != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      'Status Ekspedisi: ${order.shippingStatus!.toUpperCase()}',
                      style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                    ),
                  ],
                ],
              ),
            ),
          ],

          if (order.isNationalCourier && (order.status == 'SHIPPED' || order.status == 'DELIVERED')) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.local_shipping_outlined, size: 16),
                    label: const Text('Lacak Paket', style: TextStyle(fontSize: 12)),
                    onPressed: () => _showTrackingDialog(order),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF0369A1),
                      side: const BorderSide(color: Color(0xFF0369A1)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.check_circle_outline, size: 16),
                    label: const Text('Pesanan Diterima', style: TextStyle(fontSize: 12)),
                    onPressed: () async {
                      final messenger = ScaffoldMessenger.of(context);
                      final ok = await ref.read(shopOrdersProvider.notifier).confirmDelivery(order.id);
                      if (mounted) {
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(ok
                                ? 'Pesanan dikonfirmasi selesai. Dana telah dicairkan ke penjual.'
                                : (ref.read(shopOrdersProvider).errorMessage ?? 'Gagal mengonfirmasi pesanan.')),
                            backgroundColor: ok ? Colors.green : Colors.red,
                          ),
                        );
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2E7D32),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
              ],
            ),
          ],

          if (isCompleted) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFE8F5E9),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.check_circle, color: Color(0xFF2E7D32), size: 16),
                  const SizedBox(width: 6),
                  Text(
                    order.isNationalCourier
                        ? 'Paket telah diterima oleh pembeli'
                        : 'Barang telah diterima di PMB/Posyandu',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF2E7D32)),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSellerOrderCard(ShopOrderModel order) {
    final currencyFormat = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
    final isReadyForPickup = order.status == 'READY_FOR_PICKUP';
    final isCompleted = order.status == 'COMPLETED';
    final firstItem = order.items.isNotEmpty ? order.items.first : null;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                order.orderNumber,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF1E293B)),
              ),
              _buildStatusBadge(order.status),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 12),

          if (firstItem != null) ...[
            Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.storefront, color: Color(0xFF94A3B8)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        firstItem.productName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Pembeli: ${order.buyerName ?? "Bunda Prenava"}',
                        style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Dana Penjualan (Akan Masuk Dompet)',
                style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
              ),
              Text(
                currencyFormat.format(order.totalProductsAmount),
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF2E7D32)),
              ),
            ],
          ),

          if (isReadyForPickup && !order.isNationalCourier) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.verified_user_outlined, size: 18),
                label: const Text('Verifikasi PIN Serah Terima'),
                onPressed: () => _showVerifyPinDialog(order),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2E7D32),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                ),
              ),
            ),
          ],

          if (order.isNationalCourier && (order.status == 'PAID' || order.status == 'READY_FOR_PICKUP')) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.local_shipping_outlined, size: 18),
                label: const Text('Proses & Request Pickup Kurir'),
                onPressed: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  final ok = await ref.read(shopOrdersProvider.notifier).shipOrder(order.id);
                  if (mounted) {
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text(ok
                            ? 'Pickup kurir berhasil dipesan dan nomor resi diterbitkan.'
                            : (ref.read(shopOrdersProvider).errorMessage ?? 'Gagal memesan pickup kurir.')),
                        backgroundColor: ok ? Colors.green : Colors.red,
                      ),
                    );
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0369A1),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                ),
              ),
            ),
          ],

          if (order.isNationalCourier && order.trackingNumber != null) ...[
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Resi ${(order.courierCode ?? '').toUpperCase()}: ${order.trackingNumber}',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF0369A1)),
                  ),
                ),
                TextButton(
                  onPressed: () => _showTrackingDialog(order),
                  child: const Text('Lacak', style: TextStyle(fontSize: 12)),
                ),
              ],
            ),
          ],

          if (isCompleted) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFE8F5E9),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.check_circle, color: Color(0xFF2E7D32), size: 16),
                  SizedBox(width: 6),
                  Text(
                    'Selesai: Dana penjualan sudah masuk ke saldo aktif dompet',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF2E7D32)),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _showVerifyPinDialog(ShopOrderModel order) {
    final pinController = TextEditingController();
    bool isSubmitting = false;

    showDialog(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Verifikasi PIN Handshake', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Minta pembeli untuk menunjukkan 4 digit PIN yang tertera pada aplikasi Prenava miliknya.',
                style: TextStyle(fontSize: 13, color: Colors.grey, height: 1.4),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: pinController,
                keyboardType: TextInputType.number,
                maxLength: 4,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, letterSpacing: 8),
                decoration: InputDecoration(
                  counterText: '',
                  hintText: '0000',
                  hintStyle: TextStyle(color: Colors.grey[300]),
                  filled: true,
                  fillColor: const Color(0xFFF8F9FA),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: isSubmitting
                  ? null
                  : () async {
                      final pin = pinController.text.trim();
                      if (pin.length != 4) return;
                      setDialogState(() => isSubmitting = true);

                      final nav = Navigator.of(dialogCtx);
                      final messenger = ScaffoldMessenger.of(context);

                      final success = await ref
                          .read(shopOrdersProvider.notifier)
                          .verifyHandshakePin(order.id, pin);

                      if (mounted) {
                        nav.pop();
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(
                              success
                                  ? 'Serah terima berhasil diverifikasi! Dana penjualan telah masuk ke dompet Anda.'
                                  : 'PIN salah atau verifikasi gagal.',
                            ),
                            backgroundColor: success ? Colors.green : Colors.red,
                          ),
                        );
                      }
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2E7D32),
                foregroundColor: Colors.white,
              ),
              child: isSubmitting
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('Verifikasi'),
            ),
          ],
        ),
      ),
    );
  }

  void _showTrackingDialog(ShopOrderModel order) async {
    showDialog(
      context: context,
      builder: (dialogCtx) => FutureBuilder<Map<String, dynamic>>(
        future: ref.read(shopRemoteDatasourceProvider).getOrderTracking(order.id),
        builder: (ctx, snapshot) {
          final data = snapshot.data;
          final history = (data?['shipping_history'] as List?) ?? order.shippingHistory;
          final trackingNum = data?['tracking_number']?.toString() ?? order.trackingNumber ?? '-';
          final courier = '${(data?['courier_code'] ?? order.courierCode ?? '').toString().toUpperCase()} ${(data?['courier_service'] ?? order.courierService ?? '').toString().toUpperCase()}'.trim();

          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: const Text('Pelacakan Pengiriman', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            content: SizedBox(
              width: double.maxFinite,
              child: snapshot.connectionState == ConnectionState.waiting
                  ? const SizedBox(height: 80, child: Center(child: CircularProgressIndicator()))
                  : SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Ekspedisi: $courier', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                          const SizedBox(height: 4),
                          Text('No. Resi: $trackingNum', style: const TextStyle(fontSize: 13, color: Color(0xFF0369A1))),
                          const Divider(height: 20),
                          if (history.isEmpty)
                            const Text('Belum ada riwayat pembaruan dari ekspedisi.', style: TextStyle(fontSize: 12, color: Colors.grey))
                          else
                            ...history.reversed.map((item) {
                              final map = item is Map ? item : {};
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      (map['status'] ?? '-').toString().toUpperCase(),
                                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                                    ),
                                    Text(
                                      (map['note'] ?? '').toString(),
                                      style: const TextStyle(fontSize: 12, color: Color(0xFF475569)),
                                    ),
                                    if (map['updated_at'] != null)
                                      Text(
                                        map['updated_at'].toString(),
                                        style: const TextStyle(fontSize: 10, color: Color(0xFF94A3B8)),
                                      ),
                                  ],
                                ),
                              );
                            }),
                        ],
                      ),
                    ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogCtx),
                child: const Text('Tutup'),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    Color bg;
    Color fg;
    String label;

    switch (status) {
      case 'PENDING_PAYMENT':
        bg = const Color(0xFFFFF3E0);
        fg = const Color(0xFFE65100);
        label = 'Menunggu Pembayaran';
        break;
      case 'PAID':
        bg = const Color(0xFFE0F2FE);
        fg = const Color(0xFF0369A1);
        label = 'Dibayar (Menunggu Kirim)';
        break;
      case 'READY_FOR_PICKUP':
        bg = const Color(0xFFE0F2FE);
        fg = const Color(0xFF0369A1);
        label = 'Siap Diambil (COD)';
        break;
      case 'SHIPPED':
        bg = const Color(0xFFEDE9FE);
        fg = const Color(0xFF6D28D9);
        label = 'Dalam Pengiriman';
        break;
      case 'DELIVERED':
        bg = const Color(0xFFDCFCE7);
        fg = const Color(0xFF15803D);
        label = 'Paket Sampai';
        break;
      case 'COMPLETED':
        bg = const Color(0xFFE8F5E9);
        fg = const Color(0xFF2E7D32);
        label = 'Selesai';
        break;
      case 'CANCELLED':
        bg = const Color(0xFFFFEBEE);
        fg = const Color(0xFFC62828);
        label = 'Dibatalkan';
        break;
      default:
        bg = Colors.grey[100]!;
        fg = Colors.grey[700]!;
        label = status;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(6)),
      child: Text(label, style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.bold)),
    );
  }

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String description,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 64, color: Colors.grey[300]),
            const SizedBox(height: 16),
            Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
            const SizedBox(height: 8),
            Text(description, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, color: Color(0xFF64748B), height: 1.4)),
          ],
        ),
      ),
    );
  }
}
