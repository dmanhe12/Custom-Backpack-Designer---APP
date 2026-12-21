import 'package:material_ui/material_ui.dart';

import 'catalog_page.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Custom Backpack Designer',
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff22624e)),
      scaffoldBackgroundColor: const Color(0xfffaf9f5),
    ),
    home: const CatalogPage(),
  );
}
