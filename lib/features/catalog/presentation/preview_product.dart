import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/product.dart';
export '../domain/product.dart';

enum Category {
  smartphones('smartphones', 123),
  laptops('laptops', 78),
  mobileaccessories('mobile-accessories', 101),
  womensbags('womens-bags', 174),
  mensshoes('mens-shoes', 88),
  fragrances('fragrances', 8),
  beauty('beauty', 1),
  furniture('furniture', 14),
  groceries('groceries', 40),
  homedecoration('home-decoration', 47),
  kitchenaccessories('kitchen-accessories', 66),
  mensshirts('mens-shirts', 83),
  menswatches('mens-watches', 98),
  motorcycle('motorcycle', 114),
  skincare('skin-care', 118),
  sportsaccessories('sports-accessories', 140),
  sunglasses('sunglasses', 158),
  tablets('tablets', 159),
  tops('tops', 162),
  vehicle('vehicle', 169),
  womensdresses('womens-dresses', 177),
  womensjewellery('womens-jewellery', 182),
  womensshoes('womens-shoes', 189),
  womenswatches('womens-watches', 190);

  const Category(this.slug, this.cover);
  final String slug;
  final int cover;
  String title(AppLocalizations l) => switch (this) {
    smartphones => l.catsmartphones,
    laptops => l.catlaptops,
    mobileaccessories => l.catmobileaccessories,
    womensbags => l.catwomensbags,
    mensshoes => l.catmensshoes,
    fragrances => l.catfragrances,
    beauty => l.catbeauty,
    furniture => l.catfurniture,
    groceries => l.catgroceries,
    homedecoration => l.cathomedecoration,
    kitchenaccessories => l.catkitchenaccessories,
    mensshirts => l.catmensshirts,
    menswatches => l.catmenswatches,
    motorcycle => l.catmotorcycle,
    skincare => l.catskincare,
    sportsaccessories => l.catsportsaccessories,
    sunglasses => l.catsunglasses,
    tablets => l.cattablets,
    tops => l.cattops,
    vehicle => l.catvehicle,
    womensdresses => l.catwomensdresses,
    womensjewellery => l.catwomensjewellery,
    womensshoes => l.catwomensshoes,
    womenswatches => l.catwomenswatches,
  };
}

String priceLabel(int price, AppLocalizations l) =>
    '${NumberFormat.decimalPattern(l.localeName).format(price)} ₸';

extension ProductView on Product {
  Category get category => Category.values.firstWhere((c) => c.slug == slug);
  String title(AppLocalizations l) => switch (l.localeName) {
    'ru' => ru ?? name,
    'kk' => kk ?? name,
    _ => name,
  };
  Image photo({double? size}) => Image.asset(
    'assets/products/$id.webp',
    width: size,
    height: size,
    fit: BoxFit.contain,
    errorBuilder: (_, error, stack) =>
        const Icon(Icons.image_not_supported_outlined),
  );
}
