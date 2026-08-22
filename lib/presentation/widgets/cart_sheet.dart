import 'package:flutter/material.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:inventori/presentation/screens/pos_screen.dart';

class CartSheet extends StatelessWidget {
  final ValueNotifier<List<CartItem>> cart;

  const CartSheet({super.key, required this.cart});

  @override
  Widget build(BuildContext context) {
    final colorScheme = ShadTheme.of(context).colorScheme;
    
    return ValueListenableBuilder<List<CartItem>>(
      valueListenable: cart,
      builder: (context, cartItems, child) {
        return Container(
          padding: const EdgeInsets.all(20),
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.7,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Current Order',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (cartItems.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(32.0),
                  child: Center(
                    child: Text('Cart is empty'),
                  ),
                )
              else
                Expanded(
                  child: ListView.builder(
                    itemCount: cartItems.length,
                    itemBuilder: (context, index) {
                      final item = cartItems[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12.0),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.product.name,
                                    style: const TextStyle(fontWeight: FontWeight.w600),
                                  ),
                                  Text(
                                    '₦${item.product.sellingPricePerItem} each',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: colorScheme.mutedForeground,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Row(
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.remove_circle_outline),
                                  onPressed: () {
                                    final newCart = List<CartItem>.from(cart.value);
                                    if (newCart[index].quantity > 1) {
                                      newCart[index].quantity--;
                                    } else {
                                      newCart.removeAt(index);
                                    }
                                    cart.value = newCart;
                                  },
                                ),
                                Text(
                                  '${item.quantity.toInt()}',
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.add_circle_outline),
                                  onPressed: () {
                                    if (item.quantity >= item.product.currentTotalItems) {
                                      ShadToaster.of(context).show(
                                        const ShadToast.destructive(
                                          description: Text('Cannot exceed stock limit'),
                                        ),
                                      );
                                      return;
                                    }
                                    final newCart = List<CartItem>.from(cart.value);
                                    newCart[index].quantity++;
                                    cart.value = newCart;
                                  },
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
