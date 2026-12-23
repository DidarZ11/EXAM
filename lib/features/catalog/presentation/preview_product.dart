import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/product.dart';
export '../domain/product.dart';

enum Category {
  smartphones('smartphones', 123),
  bags('bags', 2001),
  tees('tees', 2002),
  outerwear('outerwear', 2003),
  storage('storage', 2009),
  monitors('monitors', 2013),
  smartwatches('smartwatches', 1121),
  pants('pants', 139386),
  extras('extras', 148123),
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
  womenswatches('womens-watches', 190),
  caps('caps', 139492),
  ties('ties', 158902),
  scarves('scarves', 133992),
  skirts('skirts', 105005),
  shorts('shorts', 128140),
  sweaters('sweaters', 120217),
  socks('socks', 102216),
  laptopbags('laptopbags', 151948);

  const Category(this.slug, this.cover);
  final String slug;
  final int cover;
  static final bySlug = {for (final c in values) c.slug: c};
  String title(AppLocalizations l) => switch (this) {
    smartphones => l.catsmartphones,
    bags => l.catbags,
    tees => l.cattees,
    outerwear => l.catouterwear,
    storage => l.catstorage,
    monitors => l.catmonitors,
    smartwatches => l.catsmartwatches,
    pants => l.catpants,
    extras => l.catextras,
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
    caps => l.catcaps,
    ties => l.catties,
    scarves => l.catscarves,
    skirts => l.catskirts,
    shorts => l.catshorts,
    sweaters => l.catsweaters,
    socks => l.catsocks,
    laptopbags => l.catlaptopbags,
  };
}

String priceLabel(int price, AppLocalizations l) =>
    '${NumberFormat.decimalPattern(l.localeName).format(price)} ₸';

String productAsset(int id) {
  final ext = id >= 100000
      ? 'jpg'
      : id >= 2000
      ? 'png'
      : 'webp';
  return 'assets/products/$id.$ext';
}

extension ProductView on Product {
  Category get category => Category.bySlug[slug]!;
  String title(AppLocalizations l) => switch (l.localeName) {
    'ru' => ru ?? name,
    'kk' => kk ?? name,
    _ => name,
  };
  Image photo({double? size}) => Image.asset(
    productAsset(photoId ?? id),
    cacheWidth: id >= 2000 && id < 100000 ? 440 : null,
    width: size,
    height: size,
    fit: BoxFit.contain,
    errorBuilder: (_, error, stack) =>
        const Icon(Icons.image_not_supported_outlined),
  );
}
