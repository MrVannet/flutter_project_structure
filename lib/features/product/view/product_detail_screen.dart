import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_color.dart';
import '../../../core/theme/app_font_size.dart';
import '../../../core/utils/extensions/context_extension.dart';
import '../../../core/utils/helpers/date_helper.dart';
import '../../../core/utils/helpers/format_helper.dart';
import '../../../core/widgets/app_label.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_widget.dart';
import '../model/product_model.dart';
import '../viewmodel/product_detail_view_model_cubit.dart';
import 'product_widgets.dart';

class ProductDetailScreen extends StatelessWidget {
  const ProductDetailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('product_detail'))),
      body: SafeArea(
        child:
            BlocBuilder<
              ProductDetailViewModelCubit,
              ProductDetailViewModelState
            >(
              builder: (context, state) => switch (state) {
                ProductDetailViewModelLoading() => LoadingWidget(
                  message: context.tr('loading'),
                ),
                ProductDetailViewModelFailure(:final error) => ErrorView(
                  message: error.description,
                  onRetry: context.read<ProductDetailViewModelCubit>().load,
                ),
                ProductDetailViewModelLoaded(:final product) => _ProductView(
                  product: product,
                ),
              },
            ),
      ),
    );
  }
}

class _ProductView extends StatelessWidget {
  const _ProductView({required this.product});

  final ProductModel product;

  @override
  Widget build(BuildContext context) {
    final gallery = _Gallery(
      images: product.images.isEmpty ? [?product.thumbnail] : product.images,
    );
    final summary = _Summary(product: product);
    final more = [
      const SizedBox(height: 24),
      _Information(product: product),
      if (product.reviews.isNotEmpty) ...[
        const SizedBox(height: 24),
        _Reviews(reviews: product.reviews),
      ],
    ];
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1000),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (constraints.maxWidth < 720) ...[
                  gallery,
                  const SizedBox(height: 16),
                  summary,
                ] else
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: gallery),
                      const SizedBox(width: 24),
                      Expanded(child: summary),
                    ],
                  ),
                ...more,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Swipe through the photos.
class _Gallery extends StatefulWidget {
  const _Gallery({required this.images});

  final List<String> images;

  @override
  State<_Gallery> createState() => _GalleryState();
}

class _GalleryState extends State<_Gallery> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final images = widget.images;
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            height: 300,
            child: images.isEmpty
                ? const ProductImage(url: null)
                : PageView.builder(
                    itemCount: images.length,
                    onPageChanged: (index) => setState(() => _index = index),
                    itemBuilder: (_, index) => ProductImage(url: images[index]),
                  ),
          ),
        ),
        if (images.length > 1) ...[
          const SizedBox(height: 8),
          Semantics(
            label: '${_index + 1} / ${images.length}',
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < images.length; i++)
                  Container(
                    width: 8,
                    height: 8,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: i == _index
                          ? AppColors.primary
                          : AppColors.grey.withValues(alpha: 0.4),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.product});

  final ProductModel product;

  @override
  Widget build(BuildContext context) {
    final rating = product.rating;
    final description = product.description;
    final origin = [
      ?product.brand,
      ?product.category?.replaceAll('-', ' '),
    ].join(' · ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (origin.isNotEmpty) ...[
          AppLabel(text: origin),
          const SizedBox(height: 4),
        ],
        AppLabel(
          text: product.title,
          fontSize: AppFontSizes.titleLarge,
          fontWeight: FontWeight.bold,
        ),
        const SizedBox(height: 8),
        if (rating != null)
          RatingLabel(
            rating: rating,
            suffix: product.reviews.isEmpty
                ? ''
                : ' (${context.tr('review_count', args: {'n': '${product.reviews.length}'})})',
          ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ProductPrice(product: product, large: true),
            if (product.hasDiscount)
              DiscountBadge(percentage: product.discountPercentage),
          ],
        ),
        const SizedBox(height: 8),
        _Availability(product: product),
        if (description != null) ...[
          const SizedBox(height: 16),
          AppLabel(
            text: description,
            fontSize: AppFontSizes.body,
            lineHeight: 1.5,
          ),
        ],
        if (product.tags.isNotEmpty) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: [for (final tag in product.tags) Chip(label: Text(tag))],
          ),
        ],
      ],
    );
  }
}

class _Availability extends StatelessWidget {
  const _Availability({required this.product});

  final ProductModel product;

  @override
  Widget build(BuildContext context) {
    final (text, color) = switch (product.availabilityStatus) {
      'In Stock' => (context.tr('in_stock'), AppColors.primary),
      'Low Stock' => (context.tr('low_stock'), Colors.orange.shade800),
      'Out of Stock' => (context.tr('out_of_stock'), AppColors.error),
      final other => (other, null),
    };
    if (text == null) return const SizedBox.shrink();
    final stock = product.stock;
    return AppLabel(
      text: stock == null || stock <= 0 ? text : '$text ($stock)',
      fontWeight: FontWeight.w600,
      color: color,
    );
  }
}

class _Information extends StatelessWidget {
  const _Information({required this.product});

  final ProductModel product;

  @override
  Widget build(BuildContext context) {
    final ProductModel(:width, :height, :depth, :weight) = product;
    // The API gives no units for the weight and size.
    final rows = [
      (Icons.local_shipping_outlined, 'shipping', product.shipping),
      (Icons.verified_outlined, 'warranty', product.warranty),
      (Icons.assignment_return_outlined, 'return_policy', product.returnPolicy),
      (
        Icons.shopping_cart_outlined,
        'minimum_order',
        product.minimumOrderQuantity?.toString(),
      ),
      (
        Icons.straighten,
        'dimensions',
        width == null || height == null || depth == null
            ? null
            : [width, height, depth].map(FormatHelper.clean).join(' × '),
      ),
      (
        Icons.scale_outlined,
        'weight',
        weight == null ? null : FormatHelper.clean(weight),
      ),
      (Icons.qr_code, 'sku', product.sku),
    ];
    return Card(
      margin: EdgeInsets.zero,
      child: Column(
        children: [
          for (final (icon, labelKey, value) in rows)
            if (value != null)
              ListTile(
                leading: Icon(icon, color: AppColors.primary),
                title: Text(context.tr(labelKey)),
                subtitle: Text(value),
              ),
        ],
      ),
    );
  }
}

class _Reviews extends StatelessWidget {
  const _Reviews({required this.reviews});

  final List<ProductReview> reviews;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppLabel(
          text: context.tr('reviews'),
          fontSize: AppFontSizes.titleSmall,
          fontWeight: FontWeight.w600,
        ),
        for (final review in reviews)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Row(
              children: [
                Expanded(child: Text(review.reviewerName ?? '')),
                const SizedBox(width: 8),
                RatingLabel(rating: review.rating),
              ],
            ),
            subtitle: Text(
              [
                ?review.comment,
                if (review.date case final date?) DateHelper.formatDate(date),
              ].join('\n'),
            ),
          ),
      ],
    );
  }
}
