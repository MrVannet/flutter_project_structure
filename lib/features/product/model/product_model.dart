import '../../../core/utils/helpers/date_helper.dart';

/// A product, from the list, the search and the detail endpoints.
/// Missing fields, or fields of an unexpected type, become null or empty.
class ProductModel {
  final int id;
  final String title;
  final String? description;
  final String? category;
  final String? brand;

  /// Before the discount.
  final num price;
  final num discountPercentage;
  final num? rating;
  final int? stock;
  final String? availabilityStatus;
  final String? thumbnail;
  final List<String> images;
  final List<String> tags;
  final String? sku;
  final num? weight;
  final num? width;
  final num? height;
  final num? depth;
  final String? warranty;
  final String? shipping;
  final String? returnPolicy;
  final int? minimumOrderQuantity;
  final List<ProductReview> reviews;

  const ProductModel({
    required this.id,
    required this.title,
    required this.price,
    this.description,
    this.category,
    this.brand,
    this.discountPercentage = 0,
    this.rating,
    this.stock,
    this.availabilityStatus,
    this.thumbnail,
    this.images = const [],
    this.tags = const [],
    this.sku,
    this.weight,
    this.width,
    this.height,
    this.depth,
    this.warranty,
    this.shipping,
    this.returnPolicy,
    this.minimumOrderQuantity,
    this.reviews = const [],
  });

  /// Null when [json] has no id, title or price: that is not a product.
  static ProductModel? tryParse(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    final id = json['id'];
    final title = _text(json['title']);
    final price = _number(json['price']);
    if (id is! int || title == null || price == null) return null;
    final size = json['dimensions'];
    final dimensions = size is Map<String, dynamic> ? size : const {};
    return ProductModel(
      id: id,
      title: title,
      price: price,
      description: _text(json['description']),
      category: _text(json['category']),
      brand: _text(json['brand']),
      discountPercentage: _number(json['discountPercentage']) ?? 0,
      rating: _number(json['rating']),
      stock: _number(json['stock'])?.toInt(),
      availabilityStatus: _text(json['availabilityStatus']),
      thumbnail: _text(json['thumbnail']),
      images: _list(json['images'], _text),
      tags: _list(json['tags'], _text),
      sku: _text(json['sku']),
      weight: _number(json['weight']),
      width: _number(dimensions['width']),
      height: _number(dimensions['height']),
      depth: _number(dimensions['depth']),
      warranty: _text(json['warrantyInformation']),
      shipping: _text(json['shippingInformation']),
      returnPolicy: _text(json['returnPolicy']),
      minimumOrderQuantity: _number(json['minimumOrderQuantity'])?.toInt(),
      reviews: _list(json['reviews'], ProductReview.tryParse),
    );
  }

  bool get hasDiscount => discountPercentage > 0;

  /// What the customer pays.
  num get finalPrice => price * (1 - discountPercentage / 100);
}

/// A review. The API also returns the reviewer's email address, which is left
/// out on purpose: other customers must not see it.
class ProductReview {
  final num rating;
  final String? comment;
  final String? reviewerName;
  final DateTime? date;

  const ProductReview({
    required this.rating,
    this.comment,
    this.reviewerName,
    this.date,
  });

  static ProductReview? tryParse(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    final rating = _number(json['rating']);
    if (rating == null) return null;
    return ProductReview(
      rating: rating,
      comment: _text(json['comment']),
      reviewerName: _text(json['reviewerName']),
      date: DateHelper.parseApi(_text(json['date'])),
    );
  }
}

/// One page of the list or of the search results.
class ProductPage {
  final List<ProductModel> products;

  /// How many products there are on all pages together.
  final int total;

  const ProductPage({required this.products, required this.total});

  static ProductPage? tryParse(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    final total = json['total'];
    if (json['products'] is! List || total is! int) return null;
    return ProductPage(
      products: _list(json['products'], ProductModel.tryParse),
      total: total,
    );
  }
}

String? _text(Object? value) =>
    value is String && value.trim().isNotEmpty ? value.trim() : null;

num? _number(Object? value) => value is num ? value : null;

/// Leaves out the entries that [parse] cannot read.
List<T> _list<T extends Object>(Object? value, T? Function(Object?) parse) =>
    value is List ? value.map(parse).nonNulls.toList() : const [];
