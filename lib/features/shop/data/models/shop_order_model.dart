class ShopOrderModel {
  final int id;
  final String orderNumber;
  final int buyerId;
  final int sellerId;
  final double totalProductsAmount;
  final double platformFee;
  final double shippingCost;
  final double totalAmount;
  final String shippingMethod;
  final String? courierCode;
  final String? courierService;
  final String? biteshipOrderId;
  final String? trackingNumber;
  final String? shippingStatus;
  final List<Map<String, dynamic>> shippingHistory;
  final String? pickupLocation;
  final String? recipientName;
  final String? recipientPhone;
  final String? destinationAddress;
  final String? destinationPostalCode;
  final String? handshakePin;
  final String? handshakeVerifiedAt;
  final String? shippedAt;
  final String? deliveredAt;
  final String? notes;
  final String status;
  final String? createdAt;
  final String? sellerName;
  final String? buyerName;
  final List<ShopOrderItemModel> items;
  final ShopOrderPaymentModel? payment;

  const ShopOrderModel({
    required this.id,
    required this.orderNumber,
    required this.buyerId,
    required this.sellerId,
    required this.totalProductsAmount,
    required this.platformFee,
    this.shippingCost = 0.0,
    required this.totalAmount,
    required this.shippingMethod,
    this.courierCode,
    this.courierService,
    this.biteshipOrderId,
    this.trackingNumber,
    this.shippingStatus,
    this.shippingHistory = const [],
    this.pickupLocation,
    this.recipientName,
    this.recipientPhone,
    this.destinationAddress,
    this.destinationPostalCode,
    this.handshakePin,
    this.handshakeVerifiedAt,
    this.shippedAt,
    this.deliveredAt,
    this.notes,
    required this.status,
    this.createdAt,
    this.sellerName,
    this.buyerName,
    this.items = const [],
    this.payment,
  });

  bool get isNationalCourier => shippingMethod == 'NATIONAL_COURIER';

  factory ShopOrderModel.fromJson(Map<String, dynamic> json) {
    final rawHistory = json['shipping_history'];
    final history = (rawHistory is List)
        ? rawHistory
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList()
        : <Map<String, dynamic>>[];

    return ShopOrderModel(
      id: (json['id'] is int) ? json['id'] as int : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      orderNumber: json['order_number']?.toString() ?? '',
      buyerId: (json['buyer_id'] is int) ? json['buyer_id'] as int : int.tryParse(json['buyer_id']?.toString() ?? '0') ?? 0,
      sellerId: (json['seller_id'] is int) ? json['seller_id'] as int : int.tryParse(json['seller_id']?.toString() ?? '0') ?? 0,
      totalProductsAmount: (json['total_products_amount'] is num)
          ? (json['total_products_amount'] as num).toDouble()
          : double.tryParse(json['total_products_amount']?.toString() ?? '0') ?? 0.0,
      platformFee: (json['platform_fee'] is num)
          ? (json['platform_fee'] as num).toDouble()
          : double.tryParse(json['platform_fee']?.toString() ?? '0') ?? 1500.0,
      shippingCost: (json['shipping_cost'] is num)
          ? (json['shipping_cost'] as num).toDouble()
          : double.tryParse(json['shipping_cost']?.toString() ?? '0') ?? 0.0,
      totalAmount: (json['total_amount'] is num)
          ? (json['total_amount'] as num).toDouble()
          : double.tryParse(json['total_amount']?.toString() ?? '0') ?? 0.0,
      shippingMethod: json['shipping_method']?.toString() ?? 'COD_PMB',
      courierCode: json['courier_code']?.toString(),
      courierService: json['courier_service']?.toString(),
      biteshipOrderId: json['biteship_order_id']?.toString(),
      trackingNumber: json['tracking_number']?.toString(),
      shippingStatus: json['shipping_status']?.toString(),
      shippingHistory: history,
      pickupLocation: json['pickup_location']?.toString(),
      recipientName: json['recipient_name']?.toString(),
      recipientPhone: json['recipient_phone']?.toString(),
      destinationAddress: json['destination_address']?.toString(),
      destinationPostalCode: json['destination_postal_code']?.toString(),
      handshakePin: json['handshake_pin']?.toString(),
      handshakeVerifiedAt: json['handshake_verified_at']?.toString(),
      shippedAt: json['shipped_at']?.toString(),
      deliveredAt: json['delivered_at']?.toString(),
      notes: json['notes']?.toString(),
      status: json['status']?.toString() ?? 'PENDING_PAYMENT',
      createdAt: json['created_at']?.toString(),
      sellerName: json['seller']?['name']?.toString() ?? json['seller_name']?.toString(),
      buyerName: json['buyer']?['name']?.toString() ?? json['buyer_name']?.toString(),
      items: (json['items'] as List?)
              ?.map((item) => ShopOrderItemModel.fromJson(item as Map<String, dynamic>))
              .toList() ??
          const [],
      payment: json['payment'] != null
          ? ShopOrderPaymentModel.fromJson(json['payment'] as Map<String, dynamic>)
          : null,
    );
  }
}

class ShopOrderItemModel {
  final int? id;
  final int productId;
  final String productName;
  final double price;
  final int quantity;
  final double subtotal;
  final String? photo;

  const ShopOrderItemModel({
    this.id,
    required this.productId,
    required this.productName,
    required this.price,
    required this.quantity,
    required this.subtotal,
    this.photo,
  });

  factory ShopOrderItemModel.fromJson(Map<String, dynamic> json) {
    return ShopOrderItemModel(
      id: json['id'] as int?,
      productId: (json['product_id'] is int)
          ? json['product_id'] as int
          : int.tryParse(json['product_id']?.toString() ?? '0') ?? 0,
      productName: json['product_name']?.toString() ?? json['product']?['product_name']?.toString() ?? 'Produk',
      price: (json['price'] is num)
          ? (json['price'] as num).toDouble()
          : double.tryParse(json['price']?.toString() ?? '0') ?? 0.0,
      quantity: (json['quantity'] is int)
          ? json['quantity'] as int
          : int.tryParse(json['quantity']?.toString() ?? '1') ?? 1,
      subtotal: (json['subtotal'] is num)
          ? (json['subtotal'] as num).toDouble()
          : double.tryParse(json['subtotal']?.toString() ?? '0') ?? 0.0,
      photo: json['product']?['photo']?.toString(),
    );
  }
}

class ShopOrderPaymentModel {
  final int? id;
  final String merchantOrderId;
  final String paymentGateway;
  final String? paymentMethod;
  final String? paymentReference;
  final String? qrString;
  final String? paymentUrl;
  final double amount;
  final String status;

  const ShopOrderPaymentModel({
    this.id,
    required this.merchantOrderId,
    this.paymentGateway = 'DUITKU',
    this.paymentMethod,
    this.paymentReference,
    this.qrString,
    this.paymentUrl,
    required this.amount,
    required this.status,
  });

  factory ShopOrderPaymentModel.fromJson(Map<String, dynamic> json) {
    return ShopOrderPaymentModel(
      id: json['id'] as int?,
      merchantOrderId: json['merchant_order_id']?.toString() ?? '',
      paymentGateway: json['payment_gateway']?.toString() ?? 'DUITKU',
      paymentMethod: json['payment_method']?.toString(),
      paymentReference: json['payment_reference']?.toString(),
      qrString: json['qr_string']?.toString(),
      paymentUrl: json['payment_url']?.toString(),
      amount: (json['amount'] is num)
          ? (json['amount'] as num).toDouble()
          : double.tryParse(json['amount']?.toString() ?? '0') ?? 0.0,
      status: json['status']?.toString() ?? 'PENDING',
    );
  }
}
