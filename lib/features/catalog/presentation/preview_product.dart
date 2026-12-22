import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';

enum Category {
  tech(Icons.devices_outlined),
  style(Icons.checkroom),
  interior(Icons.chair_outlined),
  beauty(Icons.spa_outlined);

  const Category(this.icon);
  final IconData icon;
  String title(AppLocalizations l) => switch (this) {
    tech => l.tech,
    style => l.style,
    interior => l.interior,
    beauty => l.beauty,
  };
}

String priceLabel(int price, AppLocalizations l) =>
    '${NumberFormat.decimalPattern(l.localeName).format(price)} ₸';

enum PreviewProduct {
  watch(106, 89990, Category.tech, 'Apple Watch Series 4'),
  bag(174, 129990, Category.style, null),
  max(101, 249990, Category.tech, 'AirPods Max'),
  glasses(158, 14990, Category.style, null),
  chair(14, 69990, Category.interior, null),
  perfume(6, 32990, Category.beauty, 'Calvin Klein CK One'),
  laptop(78, 899990, Category.tech, 'MacBook Pro 14″'),
  phone(123, 299990, Category.tech, 'iPhone 13 Pro');

  const PreviewProduct(this.id, this.price, this.category, this._name);
  final int id;
  final int price;
  final Category category;
  final String? _name;
  String title(AppLocalizations l) => switch (this) {
    bag => l.bag,
    glasses => l.glasses,
    chair => l.chair,
    _ => _name!,
  };
  Image photo({double? size}) => Image.asset(
    'assets/products/$id.webp',
    width: size,
    height: size,
    fit: BoxFit.contain,
  );
}
