class Product {
  final int? productId;
  final int? userId;
  final String productName;
  final String price;
  final int stock;
  final int weightGram;
  final String shippingMethods;
  final String? originPostalCode;
  final String status;
  final String url;
  final String? photo;
  final String? description;
  final String? category;
  final double averageRating;
  final int ratingCount;
  final String? createdAt;
  final String? updatedAt;
  final String? sellerName;

  const Product({
    this.productId,
    this.userId,
    required this.productName,
    required this.price,
    this.stock = 1,
    this.weightGram = 500,
    this.shippingMethods = 'COD_PMB,COD_POSYANDU,NATIONAL_COURIER',
    this.originPostalCode,
    this.status = 'ACTIVE',
    required this.url,
    this.photo,
    this.description,
    this.category,
    this.averageRating = 0,
    this.ratingCount = 0,
    this.createdAt,
    this.updatedAt,
    this.sellerName,
  });

  bool get supportsNationalCourier =>
      shippingMethods.toUpperCase().contains('NATIONAL_COURIER');
  bool get supportsCod =>
      shippingMethods.toUpperCase().contains('COD_PMB') ||
      shippingMethods.toUpperCase().contains('COD_POSYANDU');
}
