import 'package:flutter/material.dart';

import '../../../core/theme/app_color.dart';
import '../../../core/theme/app_font_size.dart';
import '../../../core/utils/helpers/format_helper.dart';
import '../../../core/widgets/app_images.dart';
import '../../../core/widgets/app_label.dart';
import '../model/product_model.dart';

/// A product photo on a light background, or an icon when there is none.
class ProductImage extends StatelessWidget {
  const ProductImage({super.key, required this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    const noImage = Center(
      child: Icon(Icons.image_outlined, size: 48, color: AppColors.grey),
    );
    return ColoredBox(
      color: AppColors.background,
      child: SizedBox.expand(
        child: url == null
            ? noImage
            : AppImage.network(url!, fit: BoxFit.contain, errorWidget: noImage),
      ),
    );
  }
}

/// What the customer pays, with the old price struck through.
class ProductPrice extends StatelessWidget {
  const ProductPrice({super.key, required this.product, this.large = false});

  final ProductModel product;
  final bool large;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        text: FormatHelper.currency(product.finalPrice, withComma: true),
        style: TextStyle(
          fontSize: large ? AppFontSizes.titleLarge : AppFontSizes.body,
          fontWeight: FontWeight.bold,
          color: AppColors.primary,
        ),
        children: [
          if (product.hasDiscount) ...[
            const TextSpan(text: '  '),
            TextSpan(
              text: FormatHelper.currency(product.price, withComma: true),
              style: TextStyle(
                fontSize: large ? AppFontSizes.body : AppFontSizes.caption,
                fontWeight: FontWeight.normal,
                color: AppColors.grey,
                decoration: TextDecoration.lineThrough,
              ),
            ),
          ],
        ],
      ),
      maxLines: large ? null : 1,
      overflow: large ? null : TextOverflow.ellipsis,
    );
  }
}

class DiscountBadge extends StatelessWidget {
  const DiscountBadge({super.key, required this.percentage});

  final num percentage;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.error,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        child: AppLabel(
          text: '-${percentage.toStringAsFixed(percentage < 1 ? 1 : 0)}%',
          fontSize: AppFontSizes.caption,
          fontWeight: FontWeight.w600,
          color: AppColors.white,
        ),
      ),
    );
  }
}

class RatingLabel extends StatelessWidget {
  const RatingLabel({super.key, required this.rating, this.suffix = ''});

  final num rating;
  final String suffix;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.star_rounded, size: 18, color: Colors.amber),
        const SizedBox(width: 4),
        Flexible(
          child: AppLabel(
            text: '${rating.toStringAsFixed(1)}$suffix',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
