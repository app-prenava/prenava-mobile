import '../../../../core/utils/image_url_helper.dart';
import '../../domain/entities/product.dart';

class ProductModel extends Product {
  const ProductModel({
    super.productId,
    super.userId,
    required super.productName,
    required super.price,
    super.stock,
    super.weightGram,
    super.shippingMethods,
    super.originPostalCode,
    super.status,
    required super.url,
    super.photo,
    super.description,
    super.category,
    super.averageRating,
    super.ratingCount,
    super.createdAt,
    super.updatedAt,
    super.sellerName,
  });

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    final rawPhoto = json['photo']?.toString();
    final photoUrl = ImageUrlHelper.normalizeImageUrl(rawPhoto);

    final stockVal = json['stock'];
    final stock = stockVal is int
        ? stockVal
        : (int.tryParse(stockVal?.toString() ?? '1') ?? 1);
    final weightVal = json['weight_gram'];
    final weightGram = weightVal is int
        ? weightVal
        : (int.tryParse(weightVal?.toString() ?? '500') ?? 500);
    final status = json['status']?.toString() ?? 'ACTIVE';

    return ProductModel(
      productId: json['product_id'] as int?,
      userId: json['user_id'] as int?,
      productName: json['product_name']?.toString() ?? '',
      price: json['price']?.toString() ?? '0',
      stock: stock,
      weightGram: weightGram,
      shippingMethods: json['shipping_methods']?.toString() ??
          'COD_PMB,COD_POSYANDU,NATIONAL_COURIER',
      originPostalCode: json['origin_postal_code']?.toString(),
      status: status,
      url: json['url']?.toString() ?? '',
      photo: photoUrl,
      description: json['description']?.toString(),
      category: json['category']?.toString(),
      averageRating: (json['average_rating'] is num)
          ? (json['average_rating'] as num).toDouble()
          : 0,
      ratingCount: (json['rating_count'] as int?) ?? 0,
      createdAt: json['created_at']?.toString(),
      updatedAt: json['updated_at']?.toString(),
      sellerName: json['seller_name']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{
      'product_name': productName,
      'price': price,
      'stock': stock,
      'weight_gram': weightGram,
      'shipping_methods': shippingMethods,
      'status': status,
      'url': url,
    };

    if (originPostalCode != null) map['origin_postal_code'] = originPostalCode;
    
    if (productId != null) map['product_id'] = productId;
    if (userId != null) map['user_id'] = userId;
    if (photo != null) map['photo'] = photo;
    if (description != null) map['description'] = description;
    if (category != null) map['category'] = category;
    if (averageRating != 0) map['average_rating'] = averageRating;
    if (ratingCount != 0) map['rating_count'] = ratingCount;
    if (createdAt != null) map['created_at'] = createdAt;
    if (updatedAt != null) map['updated_at'] = updatedAt;
    if (sellerName != null) map['seller_name'] = sellerName;
    
    return map;
  }
}
