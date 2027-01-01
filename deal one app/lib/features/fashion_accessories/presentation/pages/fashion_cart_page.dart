import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/activity_hub/presentation/widgets/cart/cart_tab_view.dart';
import 'package:market_space/features/fashion_accessories/presentation/pages/fashion_buyer_navigation_shell.dart';
import 'package:market_space/features/fashion_accessories/presentation/theme/fashion_dark_tokens.dart';

class FashionCartPage extends StatelessWidget {
  const FashionCartPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: FashionDarkTokens.canvas,
      appBar: AppBar(
        title: const Text('سلة الأزياء والإكسسوارات'),
        backgroundColor: FashionDarkTokens.surface,
        actions: [
          IconButton(
            tooltip: 'قائمة الأزياء',
            onPressed: () => FashionBuyerShellScope.openDrawerOf(context),
            icon: const Icon(Icons.menu_rounded),
          ),
        ],
      ),
      body: const CartTabView(
        lockedCategorySlug: 'fashion',
        forceBuyerMode: true,
      ),
    );
  }
}
