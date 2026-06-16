/// {@template cart_provider_file}
/// Manages the state of the point-of-sale shopping cart.
///
/// Layer: **Presentation (State Management)** — This file handles transient 
/// UI state representing the items currently being purchased.
///
/// Responsibilities:
///   - Maintain an in-memory list of cart items.
///   - Handle business rules around adding, updating, and removing items.
///   - Calculate the running subtotal.
///
/// Relationships:
///   - Primarily used by the POS screen and its child widgets.
///   - Reads [ProductModel] data but does not persist to the database itself 
///     (the checkout usecase handles that).
/// {@endtemplate}

import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:inventori/data/models/product_model.dart';

/// {@template cart_item_class}
/// Represents an item in the shopping cart.
///
/// Pattern: Immutable Data Class.
///
/// What it does NOT do:
///   - Does not persist itself to the database.
///   - Does not enforce stock limits (the notifier handles that logic).
/// {@endtemplate}
class CartItem {
  /// The domain representation of the product added to the cart.
  final ProductModel product;

  /// The quantity of the product in the cart.
  /// 
  /// Represented as a double to support partial units (e.g., 1.5 kg).
  final double quantity;

  /// Creates a new [CartItem] with the given [product] and [quantity].
  ///
  /// [product] - The product entity.
  /// [quantity] - The amount being purchased.
  CartItem({required this.product, required this.quantity});

  /// Creates a copy of this [CartItem] with optionally updated [product] or [quantity].
  ///
  /// Useful for state updates in immutable architectures.
  ///
  /// Returns: A new [CartItem] instance.
  CartItem copyWith({ProductModel? product, double? quantity}) {
    return CartItem(
      product: product ?? this.product,
      quantity: quantity ?? this.quantity,
    );
  }
}

/// {@template cart_notifier_class}
/// A notifier that manages the state of the shopping cart.
///
/// Pattern: Riverpod Notifier.
///
/// Responsibilities:
///   - Ensure that added quantities do not exceed available stock.
///   - Remove items if their quantity drops to zero.
///   - Provide derived calculations (like subtotal).
/// {@endtemplate}
class CartNotifier extends Notifier<List<CartItem>> {
  /// Initializes the cart state.
  ///
  /// Returns: An empty list of cart items.
  @override
  List<CartItem> build() => [];

  /// Adds a [product] to the cart, or increments its quantity if it already exists.
  ///
  /// Validates the current stock levels before incrementing. If the requested 
  /// quantity exceeds the `currentQty`, the addition is ignored.
  ///
  /// [product] - The product to add.
  ///
  /// Returns: void.
  ///
  /// NOTE: Increments by a fixed value of 1. For partial units, `updateQuantity` 
  /// must be used directly.
  void addItem(ProductModel product) {
    // Check if the item is already in the cart.
    final existingIndex = state.indexWhere((item) => item.product.id == product.id);
    if (existingIndex >= 0) {
      final currentItem = state[existingIndex];
      // Guard against adding more than we have in inventory.
      if (currentItem.quantity + 1 <= product.currentQty) {
        final updatedList = List<CartItem>.from(state);
        updatedList[existingIndex] = currentItem.copyWith(quantity: currentItem.quantity + 1);
        state = updatedList;
      }
    } else {
      // Guard against adding out-of-stock items.
      if (product.currentQty >= 1) {
        // Create a new list instance with the spread operator to trigger a state update.
        state = [...state, CartItem(product: product, quantity: 1)];
      }
    }
  }

  /// Updates the [quantity] of a specific product by its [productId].
  ///
  /// Automatically removes the item from the cart if the new quantity is <= 0.
  ///
  /// [productId] - The ID of the product to update.
  /// [quantity] - The explicit new quantity.
  ///
  /// Returns: void.
  void updateQuantity(int productId, double quantity) {
    // If the quantity falls to zero or below, just remove the item entirely.
    if (quantity <= 0) {
      removeItem(productId);
      return;
    }
    
    final existingIndex = state.indexWhere((item) => item.product.id == productId);
    if (existingIndex >= 0) {
      final updatedList = List<CartItem>.from(state);
      updatedList[existingIndex] = updatedList[existingIndex].copyWith(quantity: quantity);
      state = updatedList;
    }
  }

  /// Removes a specific product from the cart by its [productId].
  ///
  /// [productId] - The ID of the product to remove.
  ///
  /// Returns: void.
  void removeItem(int productId) {
    // Filter out the item matching the ID.
    state = state.where((item) => item.product.id != productId).toList();
  }

  /// Clears all items from the cart.
  ///
  /// Typically called after a successful checkout or when cancelling a transaction.
  ///
  /// Returns: void.
  void clearCart() {
    state = [];
  }

  /// Calculates and returns the total subtotal for all items in the cart.
  ///
  /// Multiplies each item's selling price by its quantity and sums them up.
  ///
  /// Returns: An integer representing the subtotal (typically in the lowest currency unit).
  int get subtotal {
    return state.fold(0, (sum, item) => sum + (item.product.sellingPrice * item.quantity).toInt());
  }
}

/// {@template cart_provider}
/// A provider that exposes the [CartNotifier] state.
///
/// State Managed: A List of [CartItem].
/// Who should use it: The POS UI (Cart Sidebar, Add-to-cart buttons).
/// Dependencies: None.
/// Auto-dispose: False. The cart persists across screen navigations unless explicitly cleared.
/// {@endtemplate}
final cartProvider = NotifierProvider<CartNotifier, List<CartItem>>(() {
  return CartNotifier();
});
