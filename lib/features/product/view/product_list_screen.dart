import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_color.dart';
import '../../../core/theme/app_font_size.dart';
import '../../../core/utils/extensions/context_extension.dart';
import '../../../core/widgets/app_input_text.dart';
import '../../../core/widgets/app_label.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_more_widget.dart';
import '../../../core/widgets/loading_widget.dart';
import '../model/product_model.dart';
import '../viewmodel/product_list_view_model_cubit.dart';
import 'product_widgets.dart';

/// All products, with search. More load while scrolling; pull down to reload.
class ProductListScreen extends StatefulWidget {
  const ProductListScreen({super.key, required this.onOpenProduct});

  final ValueChanged<int> onOpenProduct;

  @override
  State<ProductListScreen> createState() => _ProductListScreenState();
}

class _ProductListScreenState extends State<ProductListScreen> {
  final TextEditingController _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ProductListViewModelCubit>();
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('products'))),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: ValueListenableBuilder(
                valueListenable: _search,
                builder: (context, value, _) => AppInputText(
                  controller: _search,
                  isSearch: true,
                  hintText: context.tr('search_products'),
                  textInputAction: TextInputAction.search,
                  onChanged: cubit.search,
                  suffixIcon: value.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: context.tr('clear'),
                          icon: const Icon(Icons.close),
                          onPressed: () {
                            _search.clear();
                            cubit.search('');
                          },
                        ),
                ),
              ),
            ),
            Expanded(
              child:
                  BlocConsumer<
                    ProductListViewModelCubit,
                    ProductListViewModelState
                  >(
                    listener: (context, state) {
                      if (state case ProductListViewModelLoaded(
                        :final reloadError?,
                      )) {
                        context.showSnackBar(reloadError.description);
                      }
                    },
                    builder: (context, state) => switch (state) {
                      ProductListViewModelLoading() => LoadingWidget(
                        message: context.tr('loading'),
                      ),
                      ProductListViewModelFailure(:final error) => ErrorView(
                        message: error.description,
                        onRetry: cubit.load,
                      ),
                      ProductListViewModelLoaded(products: []) =>
                        const _EmptyView(),
                      ProductListViewModelLoaded() => RefreshIndicator(
                        onRefresh: cubit.load,
                        child: _ProductGrid(
                          state: state,
                          onOpenProduct: widget.onOpenProduct,
                        ),
                      ),
                    },
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyView extends StatelessWidget {
  const _EmptyView();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Icon(Icons.search_off, size: 48, color: AppColors.grey),
            const SizedBox(height: 16),
            AppLabel(
              text: context.tr('no_products'),
              fontSize: AppFontSizes.body,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _ProductGrid extends StatelessWidget {
  const _ProductGrid({required this.state, required this.onOpenProduct});

  final ProductListViewModelLoaded state;
  final ValueChanged<int> onOpenProduct;

  @override
  Widget build(BuildContext context) {
    final products = state.products;
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          sliver: SliverToBoxAdapter(
            child: AppLabel(
              text: context.tr('product_count', args: {'n': '${state.total}'}),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverGrid.builder(
            gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 220,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              // The photo, plus text that grows with the user's text size.
              mainAxisExtent:
                  _ProductCard.imageHeight +
                  32 +
                  MediaQuery.textScalerOf(context).scale(92),
            ),
            itemCount: products.length,
            itemBuilder: (context, index) {
              final card = _ProductCard(
                product: products[index],
                onTap: () => onOpenProduct(products[index].id),
              );
              // The grid builds a card only when it gets near the screen, so
              // building the last one asks for the next page.
              final loadMore =
                  index == products.length - 1 &&
                  state.hasMore &&
                  state.loadMoreError == null;
              return loadMore
                  ? _LoadMore(key: ObjectKey(products), child: card)
                  : card;
            },
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.all(16),
          sliver: SliverToBoxAdapter(
            child: switch (state.loadMoreError) {
              final error? => _LoadMoreError(message: error.description),
              null when state.hasMore => const LoadingMoreWidget(),
              null => null,
            },
          ),
        ),
      ],
    );
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({required this.product, required this.onTap});

  static const double imageHeight = 150;

  final ProductModel product;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final rating = product.rating;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: imageHeight,
              child: Stack(
                children: [
                  ProductImage(url: product.thumbnail),
                  if (product.hasDiscount)
                    Positioned(
                      top: 8,
                      left: 8,
                      child: DiscountBadge(
                        percentage: product.discountPercentage,
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppLabel(
                      text: product.title,
                      fontWeight: FontWeight.w500,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const Spacer(),
                    if (rating != null) RatingLabel(rating: rating),
                    ProductPrice(product: product),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Asks for the next page once, when [child] is first built.
class _LoadMore extends StatefulWidget {
  const _LoadMore({super.key, required this.child});

  final Widget child;

  @override
  State<_LoadMore> createState() => _LoadMoreState();
}

class _LoadMoreState extends State<_LoadMore> {
  @override
  void initState() {
    super.initState();
    context.read<ProductListViewModelCubit>().loadMore();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _LoadMoreError extends StatelessWidget {
  const _LoadMoreError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AppLabel(text: message, textAlign: TextAlign.center),
        TextButton(
          onPressed: context.read<ProductListViewModelCubit>().loadMore,
          child: Text(context.tr('retry')),
        ),
      ],
    );
  }
}
