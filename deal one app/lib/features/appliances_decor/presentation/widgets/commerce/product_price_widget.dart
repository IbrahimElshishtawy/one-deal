import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:market_space/features/appliances_decor/presentation/theme/commerce_design_tokens.dart';

class ProductPriceWidget extends StatelessWidget {
  final double price;
  final String currency;
  final bool isArabic;

  const ProductPriceWidget({
    super.key,
    required this.price,
    this.currency = 'EGP',
    required this.isArabic,
  });

  @override
  Widget build(BuildContext context) {
    final formatted = NumberFormat('#,###').format(price);
    final currencyLabel =
        isArabic && currency.toUpperCase() == 'EGP' ? 'ج.م' : currency;

    return Text(
      '$formatted $currencyLabel',
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: 14.5,
        fontWeight: FontWeight.w900,
        color: CommerceDesignTokens.priceAccentOf(context),
      ),
    );
  }
}
