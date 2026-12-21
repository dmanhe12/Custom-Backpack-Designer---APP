import 'package:material_ui/material_ui.dart';

import 'catalog_data.dart';
import 'pricing.dart';

export 'catalog_data.dart';
export 'pricing.dart';

final Map<String, Color> colors = {
  for (final c in defaultColors) c.name: c.color,
};

final Map<String, int> pockets = {
  for (final p in defaultPockets) p.name: p.surcharge,
};

String money(int value) {
  final sign = value < 0 ? '-' : '';
  final absText = value.abs().toString().replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+$)'),
    (m) => '${m[1]}.',
  );
  return '$sign$absText đ';
}

class Design {
  Design(
    this.model, {
    this.name = '',
    this.id = '',
    String? color,
    this.pocket = 'Không gắn',
    this.charm = false,
  }) : color = color ?? productById(model).defaultColor;

  final String model;
  String name, id, color, pocket;
  bool charm;

  BackpackProduct get product => productById(model);
  bool get laptop => model == 'Laptop';
  int get liters => product.liters;
  int get base => product.basePrice;

  PriceBreakdown get priceBreakdown => calculatePrice(this);
  Map<String, int> get charges => priceBreakdown.asMap;
  int get total => priceBreakdown.totalPrice;

  String get accessorySummary => charm ? 'Móc khóa' : 'Không gắn';

  Map<String, dynamic> toJson() => {
    'model': model,
    'name': name,
    'id': id,
    'color': color,
    'pocket': pocket,
    'charm': charm,
  };

  factory Design.fromJson(Map<String, dynamic> m) => Design(
    m['model'],
    name: m['name'],
    id: m['id'],
    color: m['color'],
    pocket: m['pocket'],
    charm: m['charm'],
  );

  Design copy() => Design.fromJson(toJson());
}
