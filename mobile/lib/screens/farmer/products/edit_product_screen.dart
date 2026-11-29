import 'package:flutter/material.dart';

import '../../../widgets/farmer/product_form_screen.dart';

class EditProductScreen extends StatelessWidget {
  final int id;
  final Map<String, dynamic>? product;

  const EditProductScreen({super.key, required this.id, this.product});

  @override
  Widget build(BuildContext context) =>
      ProductFormScreen(id: id, product: product);
}
