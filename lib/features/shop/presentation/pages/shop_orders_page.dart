import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../providers/shop_order_providers.dart';
import '../providers/shop_providers.dart';
import '../../data/models/shop_order_model.dart';
import '../widgets/duitku_qris_dialog.dart';
import '../widgets/shop_feedback_ui.dart';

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
          if (order.status != 'CANCELLED') ...[
            const SizedBox(height: 12),
            _buildMiniStepper(order),
          ],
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

          // PIN Serah Terima (KHUSUS COD lokal, TIDAK tampil untuk Kurir Nasional)
          if (!order.isNationalCourier && isReadyForPickup && order.handshakePin != null) ...[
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
            Builder(
              builder: (_) {
                final gateway = (order.payment?.paymentGateway ?? 'DUITKU').toUpperCase();
                final isMidtrans = gateway == 'MIDTRANS';
                return SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    icon: Icon(
                      isMidtrans ? Icons.payment_rounded : Icons.qr_code_2,
                      size: 18,
                    ),
                    label: Text(
                      isMidtrans ? 'Bayar Sekarang via Midtrans' : 'Bayar Sekarang via QRIS',
                    ),
                    onPressed: () {
                      DuitkuQrisDialog.show(
                        context,
                        orderNumber: order.orderNumber,
                        totalAmount: order.totalAmount,
                        paymentGateway: gateway,
                        isNationalCourier: order.isNationalCourier,
                        platformFee: order.platformFee,
                        qrString: order.payment?.qrString,
                        paymentUrl: order.payment?.paymentUrl,
                        initialPin: order.isNationalCourier ? null : order.handshakePin,
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFA6978),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
                );
              },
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
              child: Row(
                children: [
                  Expanded(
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
                  IconButton(
                    tooltip: 'Salin Resi',
                    icon: const Icon(Icons.copy_rounded, size: 18, color: Color(0xFF0369A1)),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: order.trackingNumber!));
                      ShopToast.show(
                        context,
                        title: 'Nomor Resi Disalin',
                        message: order.trackingNumber,
                        type: ShopToastType.info,
                        duration: const Duration(seconds: 2),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],

          if (order.isNationalCourier &&
              (order.status == 'PAID' ||
                  order.status == 'SHIPPED' ||
                  order.status == 'DELIVERED' ||
                  order.status == 'COMPLETED')) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.local_shipping_outlined, size: 16),
                    label: const Text('Lacak Paket', style: TextStyle(fontSize: 12)),
                    onPressed: () => _showTrackingBottomSheet(order, isBuyer: true),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF0369A1),
                      side: const BorderSide(color: Color(0xFF0369A1)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
                if (order.status == 'SHIPPED' || order.status == 'DELIVERED') ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.check_circle_outline, size: 16),
                      label: const Text('Pesanan Diterima', style: TextStyle(fontSize: 12)),
                      onPressed: () => _confirmDeliveryAction(order),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2E7D32),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                  ),
                ],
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
          if (order.status != 'CANCELLED') ...[
            const SizedBox(height: 12),
            _buildMiniStepper(order),
          ],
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

          if (order.isNationalCourier) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Info Pengiriman Pembeli',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE0F2FE),
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: Text(
                          '${(order.courierCode ?? '-').toUpperCase()} ${(order.courierService ?? '').toUpperCase()}'.trim(),
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF0369A1),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Penerima: ${order.recipientName ?? order.buyerName ?? "-"}'
                    '${(order.recipientPhone != null && order.recipientPhone!.isNotEmpty) ? " (${order.recipientPhone})" : ""}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF334155),
                    ),
                  ),
                  if (order.destinationAddress != null && order.destinationAddress!.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      '${order.destinationAddress}'
                      '${(order.destinationPostalCode != null && order.destinationPostalCode!.isNotEmpty) ? " (${order.destinationPostalCode})" : ""}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: Color(0xFF64748B),
                        height: 1.35,
                      ),
                    ),
                  ],
                  if (order.notes != null && order.notes!.trim().isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Catatan: ${order.notes}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontStyle: FontStyle.italic,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],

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
                  elevation: 0,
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
                  final ok = await ref.read(shopOrdersProvider.notifier).shipOrder(order.id);
                  if (mounted) {
                    ShopToast.show(
                      context,
                      title: ok ? 'Resi Berhasil Diterbitkan' : 'Gagal Memesan Pickup',
                      message: ok
                          ? 'Permintaan pickup kurir berhasil diproses dan nomor resi sudah aktif.'
                          : (ref.read(shopOrdersProvider).errorMessage ?? 'Terjadi kendala saat menghubungi ekspedisi.'),
                      type: ok ? ShopToastType.success : ShopToastType.error,
                    );
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0369A1),
                  foregroundColor: Colors.white,
                  elevation: 0,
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
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFF0F9FF),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFBAE6FD)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Resi ${(order.courierCode ?? '').toUpperCase()}',
                          style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                        ),
                        Text(
                          order.trackingNumber!,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF0369A1),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Salin Resi',
                    icon: const Icon(Icons.copy_rounded, size: 18, color: Color(0xFF0369A1)),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: order.trackingNumber!));
                      ShopToast.show(
                        context,
                        title: 'Nomor Resi Disalin',
                        message: order.trackingNumber,
                        type: ShopToastType.info,
                        duration: const Duration(seconds: 2),
                      );
                    },
                  ),
                  TextButton(
                    onPressed: () => _showTrackingBottomSheet(order, isBuyer: false),
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFF0369A1),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                    child: const Text('Lacak', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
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

    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Verifikasi PIN Handshake',
      barrierColor: Colors.black.withValues(alpha: 0.48),
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (ctx, _, __) => const SizedBox.shrink(),
      transitionBuilder: (dialogCtx, animation, _, __) {
        final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutBack);
        return FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.92, end: 1.0).animate(curved),
            child: StatefulBuilder(
              builder: (ctx, setDialogState) => Dialog(
                backgroundColor: Colors.white,
                elevation: 0,
                insetPadding: const EdgeInsets.symmetric(horizontal: 24),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: const Color(0xFFECFDF5),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: const Color(0xFF059669).withValues(alpha: 0.22),
                            width: 4,
                          ),
                        ),
                        child: const Icon(
                          Icons.verified_user_outlined,
                          color: Color(0xFF059669),
                          size: 28,
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Verifikasi PIN Serah Terima',
                        style: TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Minta pembeli menunjukkan 4 digit PIN COD yang tertera pada halaman Pesanan di aplikasinya.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B), height: 1.45),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: pinController,
                        keyboardType: TextInputType.number,
                        maxLength: 4,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 10,
                          color: Color(0xFF1E293B),
                        ),
                        decoration: InputDecoration(
                          counterText: '',
                          hintText: '0000',
                          hintStyle: const TextStyle(color: Color(0xFFCBD5E1), letterSpacing: 10),
                          filled: true,
                          fillColor: const Color(0xFFF8FAFC),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: Color(0xFF059669), width: 1.5),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => Navigator.pop(dialogCtx),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFF475569),
                                side: const BorderSide(color: Color(0xFFE2E8F0)),
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              child: const Text('Batal', style: TextStyle(fontWeight: FontWeight.w600)),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: isSubmitting
                                  ? null
                                  : () async {
                                      final pin = pinController.text.trim();
                                      if (pin.length != 4) return;
                                      setDialogState(() => isSubmitting = true);

                                      final nav = Navigator.of(dialogCtx);
                                      final success = await ref
                                          .read(shopOrdersProvider.notifier)
                                          .verifyHandshakePin(order.id, pin);

                                      if (mounted) {
                                        nav.pop();
                                        ShopToast.show(
                                          context,
                                          title: success ? 'Serah Terima Berhasil' : 'Verifikasi PIN Gagal',
                                          message: success
                                              ? 'Dana penjualan telah masuk ke saldo aktif dompet Anda.'
                                              : 'PIN 4 digit tidak cocok. Silakan cek kembali bersama pembeli.',
                                          type: success ? ShopToastType.success : ShopToastType.error,
                                        );
                                      }
                                    },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF059669),
                                foregroundColor: Colors.white,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              child: isSubmitting
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                    )
                                  : const Text('Verifikasi', style: TextStyle(fontWeight: FontWeight.bold)),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _confirmDeliveryAction(ShopOrderModel order) async {
    final firstItemName = order.items.isNotEmpty ? order.items.first.productName : order.orderNumber;
    final confirmed = await ShopActionModal.showConfirm(
      context,
      icon: Icons.inventory_2_outlined,
      accentColor: const Color(0xFF059669),
      iconBgColor: const Color(0xFFECFDF5),
      title: 'Konfirmasi Paket Diterima?',
      description:
          'Pastikan paket yang Bunda terima sudah sesuai pesanan dan dalam kondisi baik. Setelah dikonfirmasi, pesanan akan ditandai selesai.',
      confirmLabel: 'Ya, Sudah Diterima',
      cancelLabel: 'Periksa Lagi',
      detailCard: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              order.orderNumber,
              style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B), fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 2),
            Text(
              firstItemName,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true || !mounted) return;

    final ok = await ref.read(shopOrdersProvider.notifier).confirmDelivery(order.id);
    if (mounted) {
      ShopToast.show(
        context,
        title: ok ? 'Pesanan Selesai' : 'Konfirmasi Gagal',
        message: ok
            ? 'Terima kasih Bunda! Paket telah dikonfirmasi diterima dengan baik.'
            : (ref.read(shopOrdersProvider).errorMessage ?? 'Gagal mengonfirmasi penerimaan paket.'),
        type: ok ? ShopToastType.success : ShopToastType.error,
      );
    }
  }

  Widget _buildMiniStepper(ShopOrderModel order) {
    final steps = order.isNationalCourier
        ? const ['Dibayar', 'Diproses', 'Dikirim', 'Sampai']
        : const ['Dibayar', 'Siap Ambil', 'Serah Terima', 'Selesai'];

    int activeStep;
    switch (order.status) {
      case 'PENDING_PAYMENT':
        activeStep = -1;
        break;
      case 'PAID':
        activeStep = 1;
        break;
      case 'READY_FOR_PICKUP':
        activeStep = 1;
        break;
      case 'SHIPPED':
        activeStep = 2;
        break;
      case 'DELIVERED':
        activeStep = 3;
        break;
      case 'COMPLETED':
        activeStep = 3;
        break;
      default:
        activeStep = 0;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: List.generate(steps.length, (index) {
          final isDone = activeStep >= index;
          final isCurrent = activeStep == index;
          final isLast = index == steps.length - 1;

          return Expanded(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          if (index > 0)
                            Expanded(
                              child: Container(
                                height: 2,
                                color: isDone ? const Color(0xFFFA6978) : const Color(0xFFE2E8F0),
                              ),
                            ),
                          Container(
                            width: 16,
                            height: 16,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isDone ? const Color(0xFFFA6978) : Colors.white,
                              border: Border.all(
                                color: isDone ? const Color(0xFFFA6978) : const Color(0xFFCBD5E1),
                                width: isCurrent ? 2 : 1.5,
                              ),
                            ),
                            child: isDone
                                ? const Icon(Icons.check, size: 10, color: Colors.white)
                                : null,
                          ),
                          if (!isLast)
                            Expanded(
                              child: Container(
                                height: 2,
                                color: activeStep > index
                                    ? const Color(0xFFFA6978)
                                    : const Color(0xFFE2E8F0),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(
                        steps[index],
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: isCurrent ? FontWeight.bold : FontWeight.w500,
                          color: isDone ? const Color(0xFF1E293B) : const Color(0xFF94A3B8),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }

  void _showTrackingBottomSheet(ShopOrderModel order, {required bool isBuyer}) {
    Future<Map<String, dynamic>> trackingFuture =
        ref.read(shopRemoteDatasourceProvider).getOrderTracking(order.id);
    bool isRefreshing = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          return SafeArea(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(ctx).size.height * 0.82,
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE2E8F0),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Lacak Pengiriman',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            TextButton.icon(
                              onPressed: isRefreshing
                                  ? null
                                  : () {
                                      setSheetState(() {
                                        isRefreshing = true;
                                        trackingFuture = ref
                                            .read(shopRemoteDatasourceProvider)
                                            .getOrderTracking(order.id, force: true)
                                            .whenComplete(() {
                                          if (ctx.mounted) {
                                            setSheetState(() => isRefreshing = false);
                                          }
                                        });
                                      });
                                    },
                              icon: isRefreshing
                                  ? const SizedBox(
                                      width: 14,
                                      height: 14,
                                      child: CircularProgressIndicator(strokeWidth: 2),
                                    )
                                  : const Icon(Icons.refresh, size: 16),
                              label: const Text('Perbarui', style: TextStyle(fontSize: 12)),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close, size: 20, color: Color(0xFF64748B)),
                              onPressed: () => Navigator.pop(sheetCtx),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const Divider(height: 16),
                    Flexible(
                      child: FutureBuilder<Map<String, dynamic>>(
                        future: trackingFuture,
                        builder: (fbCtx, snapshot) {
                          if (snapshot.connectionState == ConnectionState.waiting &&
                              !snapshot.hasData) {
                            return const Padding(
                              padding: EdgeInsets.symmetric(vertical: 40),
                              child: Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    CircularProgressIndicator(color: Color(0xFFFA6978)),
                                    SizedBox(height: 12),
                                    Text(
                                      'Mengambil status pengiriman dari ekspedisi...',
                                      style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }

                          final data = snapshot.data;
                          final history =
                              (data?['shipping_history'] as List?) ?? order.shippingHistory;
                          final trackingNum =
                              data?['tracking_number']?.toString() ?? order.trackingNumber;
                          final courier =
                              '${(data?['courier_code'] ?? order.courierCode ?? '').toString().toUpperCase()} ${(data?['courier_service'] ?? order.courierService ?? '').toString().toUpperCase()}'
                                  .trim();
                          final shippingStatus =
                              (data?['shipping_status'] ?? order.shippingStatus ?? 'MENUNGGU PICKUP')
                                  .toString()
                                  .toUpperCase();
                          final lastSynced = data?['last_synced_at']?.toString();
                          final reversedHistory = history.reversed.toList();

                          return SingleChildScrollView(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Courier & Resi Header Card
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF8FAFC),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: const Color(0xFFE2E8F0)),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            courier.isNotEmpty ? courier : 'Kurir Nasional',
                                            style: const TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.bold,
                                              color: Color(0xFF1E293B),
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 8, vertical: 3),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFE0F2FE),
                                              borderRadius: BorderRadius.circular(6),
                                            ),
                                            child: Text(
                                              shippingStatus,
                                              style: const TextStyle(
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.bold,
                                                color: Color(0xFF0369A1),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              trackingNum != null && trackingNum.isNotEmpty
                                                  ? 'No. Resi: $trackingNum'
                                                  : 'No. Resi belum diterbitkan penjual',
                                              style: const TextStyle(
                                                fontSize: 12.5,
                                                color: Color(0xFF0369A1),
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                          if (trackingNum != null && trackingNum.isNotEmpty)
                                            InkWell(
                                              onTap: () {
                                                Clipboard.setData(ClipboardData(text: trackingNum));
                                                ShopToast.show(
                                                  context,
                                                  title: 'Nomor Resi Disalin',
                                                  message: trackingNum,
                                                  type: ShopToastType.info,
                                                  duration: const Duration(seconds: 2),
                                                );
                                              },
                                              borderRadius: BorderRadius.circular(6),
                                              child: Container(
                                                padding: const EdgeInsets.symmetric(
                                                    horizontal: 8, vertical: 4),
                                                decoration: BoxDecoration(
                                                  color: Colors.white,
                                                  borderRadius: BorderRadius.circular(6),
                                                  border: Border.all(color: const Color(0xFFCBD5E1)),
                                                ),
                                                child: const Row(
                                                  mainAxisSize: MainAxisSize.min,
                                                  children: [
                                                    Icon(Icons.copy_rounded,
                                                        size: 13, color: Color(0xFF334155)),
                                                    SizedBox(width: 4),
                                                    Text(
                                                      'Salin',
                                                      style: TextStyle(
                                                        fontSize: 11,
                                                        fontWeight: FontWeight.w600,
                                                        color: Color(0xFF334155),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                      if (lastSynced != null) ...[
                                        const SizedBox(height: 6),
                                        Text(
                                          'Sinkron terakhir: $lastSynced',
                                          style: const TextStyle(
                                            fontSize: 10.5,
                                            color: Color(0xFF94A3B8),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 16),
                                const Text(
                                  'Riwayat Perjalanan Paket',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF1E293B),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                if (reversedHistory.isEmpty)
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF8FAFC),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      order.status == 'PAID'
                                          ? 'Pembayaran sudah diterima. Menunggu penjual memproses pesanan dan meminta penjemputan kurir.'
                                          : 'Belum ada pembaruan lokasi terbaru dari pihak ekspedisi. Coba tekan Perbarui beberapa saat lagi.',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Color(0xFF64748B),
                                        height: 1.45,
                                      ),
                                    ),
                                  )
                                else
                                  ...List.generate(reversedHistory.length, (idx) {
                                    final item = reversedHistory[idx];
                                    final map = item is Map ? item : {};
                                    final isFirst = idx == 0;
                                    final isLast = idx == reversedHistory.length - 1;

                                    return IntrinsicHeight(
                                      child: Row(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          SizedBox(
                                            width: 22,
                                            child: Column(
                                              children: [
                                                Container(
                                                  width: 10,
                                                  height: 10,
                                                  margin: const EdgeInsets.only(top: 4),
                                                  decoration: BoxDecoration(
                                                    shape: BoxShape.circle,
                                                    color: isFirst
                                                        ? const Color(0xFFFA6978)
                                                        : const Color(0xFFCBD5E1),
                                                  ),
                                                ),
                                                if (!isLast)
                                                  Expanded(
                                                    child: Container(
                                                      width: 1.5,
                                                      color: const Color(0xFFE2E8F0),
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Padding(
                                              padding: const EdgeInsets.only(bottom: 14),
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    (map['status'] ?? '-').toString().toUpperCase(),
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      fontWeight: FontWeight.bold,
                                                      color: isFirst
                                                          ? const Color(0xFFFA6978)
                                                          : const Color(0xFF334155),
                                                    ),
                                                  ),
                                                  if ((map['note'] ?? '').toString().isNotEmpty) ...[
                                                    const SizedBox(height: 2),
                                                    Text(
                                                      map['note'].toString(),
                                                      style: const TextStyle(
                                                        fontSize: 12,
                                                        color: Color(0xFF475569),
                                                        height: 1.35,
                                                      ),
                                                    ),
                                                  ],
                                                  if (map['updated_at'] != null) ...[
                                                    const SizedBox(height: 3),
                                                    Text(
                                                      map['updated_at'].toString(),
                                                      style: const TextStyle(
                                                        fontSize: 10.5,
                                                        color: Color(0xFF94A3B8),
                                                      ),
                                                    ),
                                                  ],
                                                ],
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  }),
                                if (isBuyer &&
                                    (order.status == 'SHIPPED' || order.status == 'DELIVERED')) ...[
                                  const SizedBox(height: 8),
                                  SizedBox(
                                    width: double.infinity,
                                    child: ElevatedButton.icon(
                                      icon: const Icon(Icons.check_circle_outline, size: 18),
                                      label: const Text('Konfirmasi Paket Diterima'),
                                      onPressed: () async {
                                        Navigator.pop(sheetCtx);
                                        await _confirmDeliveryAction(order);
                                      },
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(0xFF2E7D32),
                                        foregroundColor: Colors.white,
                                        elevation: 0,
                                        padding: const EdgeInsets.symmetric(vertical: 12),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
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
