import 'package:flutter/material.dart';
import 'package:pvm/core/theme/app_theme.dart';
import 'package:pvm/core/utils/formatters.dart';
import 'package:pvm/features/dashboard/domain/entities/dashboard_stats.dart';

class TopProductsList extends StatelessWidget {
  const TopProductsList({super.key, required this.products});

  final List<TopProduct> products;

  @override
  Widget build(BuildContext context) {
    if (products.isEmpty) {
      return const Text('Sin productos vendidos en este periodo.');
    }

    final maxQuantity = products.fold<int>(
      1,
      (max, product) => product.quantity > max ? product.quantity : max,
    );

    return Column(
      children: [
        for (var i = 0; i < products.length; i++)
          _ProductBar(
            rank: i + 1,
            product: products[i],
            fraction: products[i].quantity / maxQuantity,
          ),
      ],
    );
  }
}

class _ProductBar extends StatelessWidget {
  const _ProductBar({
    required this.rank,
    required this.product,
    required this.fraction,
  });

  final int rank;
  final TopProduct product;
  final double fraction;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final pieces = product.quantity == 1 ? 'pieza' : 'piezas';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '$rank. ${product.name}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '${product.quantity} $pieces  -  '
                '${Formatters.currency(product.totalCents / 100)}',
                style: textTheme.bodyMedium?.copyWith(
                  color: PosColors.fieldLabel,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: fraction,
              minHeight: 10,
              backgroundColor: PosColors.background,
            ),
          ),
        ],
      ),
    );
  }
}