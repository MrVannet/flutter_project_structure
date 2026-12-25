// Local fake repository only: no backend calls.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_project_structure/core/network/network_error_model.dart';
import 'package:flutter_project_structure/core/network/result.dart';
import 'package:flutter_project_structure/core/storage/secure_storage_service.dart';
import 'package:flutter_project_structure/core/storage/shared_preference_service.dart';
import 'package:flutter_project_structure/core/utils/app_globals.dart';
import 'package:flutter_project_structure/core/utils/app_language.dart';
import 'package:flutter_project_structure/features/product/model/product_model.dart';
import 'package:flutter_project_structure/features/product/repository/product_repository.dart';
import 'package:flutter_project_structure/features/product/view/product_detail_screen.dart';
import 'package:flutter_project_structure/features/product/view/product_list_screen.dart';
import 'package:flutter_project_structure/features/product/viewmodel/product_detail_view_model_cubit.dart';
import 'package:flutter_project_structure/features/product/viewmodel/product_list_view_model_cubit.dart';
import 'package:flutter_project_structure/main.dart';

// Same shape as the products/1 response, without photos: tests have no network.
Map<String, dynamic> _json(int id) => {
  'id': id,
  'title': 'Product $id with a long name that needs more than two lines',
  'description': 'Description $id',
  'category': 'mens-shirts',
  'price': 1000,
  'discountPercentage': 10.4,
  'rating': 4.56,
  'stock': 5,
  'availabilityStatus': 'Low Stock',
  'tags': ['one', 'two'],
  'sku': 'SKU-$id',
  'weight': 4,
  'dimensions': {'width': 15.14, 'height': 13, 'depth': 22.99},
  'shippingInformation': 'Ships overnight',
  'minimumOrderQuantity': 3,
  'reviews': [
    {
      'rating': 3,
      'comment': 'Fine',
      'date': '2025-04-30T09:41:02.053Z',
      'reviewerName': 'Sample Person',
    },
  ],
};

ProductModel _product(int id) => ProductModel.tryParse(_json(id))!;

final _error = NetworkErrorModel(
  title: 'Error',
  description: 'server is down',
  statusCode: 500,
);

/// Serves [total] products, or [searchTotal] for a search.
class _FakeRepository implements ProductRepository {
  _FakeRepository({this.searchTotal = 3});

  final int total = 25;
  final int searchTotal;
  final List<(String query, int skip)> calls = [];
  bool fail = false;

  /// Holds back the answers for a query until completed.
  final Map<String, Completer<void>> gates = {};

  @override
  Future<Result<ProductPage>> getProducts({
    required int limit,
    required int skip,
    String query = '',
  }) async {
    calls.add((query, skip));
    final failed = fail;
    await gates[query]?.future;
    if (failed) return Failure(_error);
    final count = query.isEmpty ? total : searchTotal;
    return Success(
      ProductPage(
        total: count,
        products: [
          for (var i = skip; i < count && i < skip + limit; i++)
            _product(query.isEmpty ? i + 1 : i + 1001),
        ],
      ),
    );
  }

  @override
  Future<Result<ProductModel>> getProduct(int id) async =>
      fail ? Failure(_error) : Success(_product(id));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({'first_launch_done': true});
    FlutterSecureStorage.setMockInitialValues({});
    await SharedPreferenceService.init();
    await SecureStorageService.init();
    await initializeDateFormatting();
    AppLanguage.init();
  });

  group('model', () {
    test('reads the API fields and works out the discounted price', () {
      final product = _product(1);
      expect(product.finalPrice, closeTo(896, 0.001));
      expect(product.depth, 22.99);
      expect(product.tags, ['one', 'two']);
      expect(product.reviews.single.reviewerName, 'Sample Person');
      expect(product.brand, isNull);
    });

    test('wrong types never throw, and broken products are left out', () {
      final product = ProductModel.tryParse({
        'id': 1,
        'title': 'A',
        'price': 2,
        'stock': 'many',
        'images': 'none',
        'reviews': [
          5,
          {'rating': 'good'},
        ],
        'dimensions': [],
      })!;
      expect(product.stock, isNull);
      expect(product.images, isEmpty);
      expect(product.reviews, isEmpty);
      expect(product.hasDiscount, isFalse);
      expect(ProductModel.tryParse({'id': '1', 'title': 'A'}), isNull);

      final page = ProductPage.tryParse({
        'total': 2,
        'products': [_json(1), {}, 'x'],
      })!;
      expect(page.products.single.id, 1);
      expect(ProductPage.tryParse({'products': []}), isNull);
      expect(ProductPage.tryParse([]), isNull);
    });
  });

  group('list cubit', () {
    ProductListViewModelLoaded loaded(ProductListViewModelCubit cubit) =>
        cubit.state as ProductListViewModelLoaded;
    const typingPause = Duration(milliseconds: 600);

    test('loads every page once, then stops', () async {
      final repository = _FakeRepository();
      final cubit = ProductListViewModelCubit(repository);
      await cubit.load();
      await Future.wait([cubit.loadMore(), cubit.loadMore()]);
      await cubit.loadMore();
      await cubit.loadMore();
      expect(repository.calls, [('', 0), ('', 10), ('', 20)]);
      expect([
        for (final product in loaded(cubit).products) product.id,
      ], List.generate(25, (i) => i + 1));
      expect(loaded(cubit).hasMore, isFalse);
      await cubit.close();
    });

    test('a failed page keeps the list and can be retried', () async {
      final repository = _FakeRepository();
      final cubit = ProductListViewModelCubit(repository);
      await cubit.load();
      repository.fail = true;
      await cubit.loadMore();
      expect(loaded(cubit).products, hasLength(10));
      expect(loaded(cubit).loadMoreError, _error);
      await cubit.load();
      expect(loaded(cubit).products, hasLength(10));
      expect(loaded(cubit).reloadError, _error);
      repository.fail = false;
      await cubit.loadMore();
      expect(loaded(cubit).products, hasLength(20));
      expect(loaded(cubit).loadMoreError, isNull);
      await cubit.close();
    });

    test('search waits for a pause, trims, and clearing lists all', () async {
      final repository = _FakeRepository();
      final cubit = ProductListViewModelCubit(repository);
      await cubit.load();
      cubit
        ..search('p')
        ..search('ph')
        ..search(' phone ');
      await Future<void>.delayed(typingPause);
      expect(repository.calls, [('', 0), ('phone', 0)]);
      expect(loaded(cubit).total, 3);
      cubit.search('phone');
      await Future<void>.delayed(typingPause);
      expect(repository.calls, hasLength(2));
      cubit.search('');
      await Future<void>.delayed(typingPause);
      expect(loaded(cubit).total, 25);
      await cubit.close();
    });

    test('a slow earlier answer does not replace a newer search', () async {
      final repository = _FakeRepository();
      final cubit = ProductListViewModelCubit(repository);
      await cubit.load();
      repository.gates[''] = Completer<void>();
      final slowPage = cubit.loadMore();
      cubit.search('phone');
      await Future<void>.delayed(typingPause);
      expect(loaded(cubit).total, 3);
      repository.gates['']!.complete();
      await slowPage;
      expect(loaded(cubit).products, hasLength(3));
      await cubit.close();
    });

    test('can close while loading', () async {
      final repository = _FakeRepository()..gates[''] = Completer<void>();
      final cubit = ProductListViewModelCubit(repository);
      final pending = cubit.load();
      cubit.search('x');
      await cubit.close();
      repository.gates['']!.complete();
      await pending;
    });
  });

  group('list screen', () {
    Future<List<int>> open(
      WidgetTester tester,
      _FakeRepository repository, {
      double textScale = 1,
    }) async {
      final opened = <int>[];
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: BlocProvider(
            create: (_) => ProductListViewModelCubit(repository)..load(),
            child: ProductListScreen(onOpenProduct: opened.add),
          ),
        ),
      );
      await tester.pump();
      return opened;
    }

    Future<void> size(WidgetTester tester, Size size) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.binding.setSurfaceSize(size);
    }

    testWidgets('scrolling loads all pages; tapping opens a product', (
      tester,
    ) async {
      await size(tester, const Size(360, 720));
      final repository = _FakeRepository();
      final opened = await open(tester, repository);
      expect(find.text('25 products'), findsOneWidget);
      expect(repository.calls, hasLength(1), reason: 'not scrolled yet');
      await tester.tap(find.textContaining('Product 1 '));
      expect(opened, [1]);
      await tester.scrollUntilVisible(
        find.textContaining('Product 25 '),
        300,
        scrollable: find.byType(Scrollable).last,
      );
      expect(repository.calls, [('', 0), ('', 10), ('', 20)]);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('a tall screen keeps loading until it is full', (tester) async {
      await size(tester, const Size(1600, 2400));
      final repository = _FakeRepository();
      await open(tester, repository);
      await tester.pumpAndSettle();
      expect(repository.calls, hasLength(3));
    });

    testWidgets('small screen with large text does not overflow', (
      tester,
    ) async {
      await size(tester, const Size(320, 568));
      await open(tester, _FakeRepository(), textScale: 2);
      expect(tester.takeException(), isNull);
    });

    testWidgets('search, no results, and clear', (tester) async {
      final repository = _FakeRepository(searchTotal: 0);
      await open(tester, repository);
      await tester.enterText(find.byType(TextFormField), 'zzz');
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      expect(find.text('No products found'), findsOneWidget);
      await tester.tap(find.byTooltip('Clear'));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump();
      expect(find.text('25 products'), findsOneWidget);
    });

    testWidgets('first page failure recovers with Retry', (tester) async {
      final repository = _FakeRepository()..fail = true;
      await open(tester, repository);
      expect(find.text('server is down'), findsOneWidget);
      repository.fail = false;
      await tester.tap(find.text('Retry'));
      await tester.pump();
      await tester.pump();
      expect(find.text('25 products'), findsOneWidget);
    });

    testWidgets('next page failure shows Retry below the list', (tester) async {
      await size(tester, const Size(360, 720));
      final repository = _FakeRepository();
      await open(tester, repository);
      repository.fail = true;
      await tester.scrollUntilVisible(
        find.text('Retry'),
        300,
        scrollable: find.byType(Scrollable).last,
      );
      expect(repository.calls, hasLength(2), reason: 'no endless retrying');
      repository.fail = false;
      await tester.ensureVisible(find.text('Retry'));
      await tester.pump();
      await tester.tap(find.text('Retry'));
      await tester.pump();
      await tester.pump();
      expect(find.text('Retry'), findsNothing);
      expect(repository.calls.last, ('', 10));
    });
  });

  group('detail screen', () {
    Future<void> open(WidgetTester tester, _FakeRepository repository) async {
      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider(
            create: (_) => ProductDetailViewModelCubit(repository, 7)..load(),
            child: const ProductDetailScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('shows the product on compact and wide layouts', (
      tester,
    ) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await open(tester, _FakeRepository());
      for (final size in [const Size(320, 640), const Size(1100, 800)]) {
        await tester.binding.setSurfaceSize(size);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
      for (final text in [
        'mens shirts',
        r'$896.00  $1,000.00',
        '-10%',
        '4.6 (1 reviews)',
        'Low stock (5)',
        'Description 7',
        'Ships overnight',
        '15.14 × 13 × 22.99',
        'SKU-7',
        'Fine\n30/04/2025',
      ]) {
        expect(
          find.text(text, findRichText: true),
          findsOneWidget,
          reason: text,
        );
      }
      expect(find.text('Warranty'), findsNothing, reason: 'not in the data');
    });

    testWidgets('failure recovers with Retry', (tester) async {
      final repository = _FakeRepository()..fail = true;
      await open(tester, repository);
      expect(find.text('server is down'), findsOneWidget);
      repository.fail = false;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.text('Description 7'), findsOneWidget);
    });
  });

  testWidgets('home opens products; a broken product link opens the list', (
    tester,
  ) async {
    await SecureStorageService.saveTokens(accessToken: 'test');
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Products'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(ProductListScreen), findsOneWidget);
    final context = AppGlobals.navigatorKey.currentContext!;
    context.go('/products/7');
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(ProductDetailScreen), findsOneWidget);
    if (context.mounted) context.go('/products/abc');
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(ProductListScreen), findsOneWidget);
    expect(find.byType(ProductDetailScreen), findsNothing);
  });
}
