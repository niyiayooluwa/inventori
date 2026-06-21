import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:inventori/data/datasources/database_helper.dart';
import 'package:inventori/data/models/user_model.dart';
import 'package:inventori/data/models/product_model.dart';
import 'package:inventori/presentation/providers/auth_provider.dart';
import 'package:inventori/presentation/providers/app_providers.dart';
import 'package:inventori/router/route_constants.dart';

/// A helper widget to keep all dialogs visually consistent
class _BaseDialog extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget child;

  const _BaseDialog({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = ShadTheme.of(context).colorScheme;
    final textTheme = ShadTheme.of(context).textTheme;

    return Dialog(
      backgroundColor: colorScheme.background,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: textTheme.h4.copyWith(fontWeight: FontWeight.w600)),
                        const SizedBox(height: 4),
                        Text(subtitle, style: TextStyle(color: colorScheme.mutedForeground, fontSize: 14)),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close, color: colorScheme.mutedForeground, size: 20),
                    onPressed: () => context.pop(),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    splashRadius: 24,
                  ),
                ],
              ),
              const SizedBox(height: 24),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// 1. ADD PRODUCT DIALOG
// ============================================================================
class AddProductDialog extends HookConsumerWidget {
  const AddProductDialog({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nameCtrl = useTextEditingController();
    final unitCtrl = useTextEditingController();
    final costCtrl = useTextEditingController();
    final priceCtrl = useTextEditingController();
    final thresholdCtrl = useTextEditingController(text: '5');
    final isLoading = useState(false);

    void submit() async {
      if (nameCtrl.text.isEmpty || priceCtrl.text.isEmpty) {
        ShadToaster.of(context).show(const ShadToast.destructive(description: Text('Please fill all required fields.')));
        return;
      }

      isLoading.value = true;
      try {
        final product = ProductModel(
          name: nameCtrl.text.trim(),
          unit: unitCtrl.text.trim().isEmpty ? 'piece' : unitCtrl.text.trim(),
          costPrice: double.tryParse(costCtrl.text)?.toInt() ?? 0,
          sellingPrice: double.tryParse(priceCtrl.text)?.toInt() ?? 0,
          currentQty: 0.0,
          lowStockThreshold: double.tryParse(thresholdCtrl.text) ?? 5.0,
          isActive: 1,
          createdAt: DateTime.now().toIso8601String(),
          updatedAt: DateTime.now().toIso8601String(),
        );

        await ref.read(productRepositoryProvider).createProduct(product);
        ref.invalidate(productsFutureProvider);
        
        if (context.mounted) {
          context.pop();
          ShadToaster.of(context).show(const ShadToast(description: Text('New product added to catalog')));
        }
      } catch (e) {
        if (context.mounted) {
          ShadToaster.of(context).show(ShadToast.destructive(description: Text('Error: $e')));
        }
      } finally {
        isLoading.value = false;
      }
    }

    return _BaseDialog(
      title: 'Create New Product',
      subtitle: 'Add a new item to your catalog.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Product Name', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
          const SizedBox(height: 8),
          ShadInput(controller: nameCtrl, placeholder: const Text('e.g. Indomie 70g')),
          const SizedBox(height: 16),
          
          const Text('Unit (e.g. piece, carton)', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
          const SizedBox(height: 8),
          ShadInput(controller: unitCtrl, placeholder: const Text('piece')),
          const SizedBox(height: 16),

          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Cost Price', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                    const SizedBox(height: 8),
                    ShadInput(controller: costCtrl, placeholder: const Text('₦0'), keyboardType: TextInputType.number),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Selling Price', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                    const SizedBox(height: 8),
                    ShadInput(controller: priceCtrl, placeholder: const Text('₦0'), keyboardType: TextInputType.number),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          const Text('Low Stock Threshold', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
          const SizedBox(height: 8),
          ShadInput(controller: thresholdCtrl, keyboardType: TextInputType.number),
          const SizedBox(height: 24),

          ShadButton(
            width: double.infinity,
            onPressed: isLoading.value ? null : submit,
            child: isLoading.value ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Save Product'),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// 2. ADD STOCK DIALOG
// ============================================================================
class AddStockDialog extends HookConsumerWidget {
  const AddStockDialog({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productsAsync = ref.watch(productsFutureProvider);
    final products = productsAsync.value ?? [];
    final selectedProduct = useState<ProductModel?>(null); 
    final qtyCtrl = useTextEditingController(text: '1');
    final costCtrl = useTextEditingController();
    final isLoading = useState(false);

    final user = ref.watch(authProvider).user;
    final isOwner = user?.role.toLowerCase() == 'owner';

    void submit() async {
      if (selectedProduct.value == null || (isOwner && costCtrl.text.isEmpty)) {
        ShadToaster.of(context).show(const ShadToast.destructive(description: Text('Select a product and ensure all fields are filled.')));
        return;
      }
      
      isLoading.value = true;
      try {
        final p = selectedProduct.value!;
        final qtyToAdd = double.tryParse(qtyCtrl.text) ?? 1.0;
        final updatedP = p.copyWith(
          currentQty: p.currentQty + qtyToAdd,
          updatedAt: DateTime.now().toIso8601String(),
        );
        
        await ref.read(productRepositoryProvider).updateProduct(updatedP);
        ref.invalidate(productsFutureProvider);
        
        if (context.mounted) {
          context.pop();
          ShadToaster.of(context).show(const ShadToast(description: Text('Inventory stock updated')));
        }
      } catch (e) {
         if (context.mounted) {
           ShadToaster.of(context).show(ShadToast.destructive(description: Text('Error: $e')));
         }
      } finally {
        isLoading.value = false;
      }
    }

    return _BaseDialog(
      title: 'Add Inventory',
      subtitle: 'Restock an existing product.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Select Product', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
          const SizedBox(height: 8),
          ShadSelect<ProductModel>(
            placeholder: const Text('Choose an item...'),
            initialValue: selectedProduct.value,
            onChanged: (val) => selectedProduct.value = val,
            options: products.map((p) => ShadOption(value: p, child: Text(p.name))).toList(),
            selectedOptionBuilder: (context, value) => Text(value?.name ?? '', style: const TextStyle(fontWeight: FontWeight.w500)),
          ),
          const SizedBox(height: 16),

          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Quantity', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                    const SizedBox(height: 8),
                    ShadInput(controller: qtyCtrl, keyboardType: TextInputType.number),
                  ],
                ),
              ),
              if (isOwner) ...[
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Unit Cost (₦)', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                      const SizedBox(height: 8),
                      ShadInput(controller: costCtrl, placeholder: const Text('0.00'), keyboardType: TextInputType.number),
                    ],
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 24),

          ShadButton(
            width: double.infinity,
            onPressed: isLoading.value ? null : submit,
            child: isLoading.value ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Update Stock'),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// 3. SALE DETAILS DIALOG
// ============================================================================
class SaleDetailsDialog extends HookConsumerWidget {
  final String saleId;
  final String time;
  final double totalAmount;
  final List<Map<String, dynamic>> lineItems; 

  const SaleDetailsDialog({
    super.key,
    required this.saleId,
    required this.time,
    required this.totalAmount,
    required this.lineItems,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = ShadTheme.of(context).colorScheme;

    return _BaseDialog(
      title: 'Sale $saleId Details',
      subtitle: 'Recorded at $time',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            constraints: const BoxConstraints(maxHeight: 200),
            decoration: BoxDecoration(
              border: Border.symmetric(horizontal: BorderSide(color: colorScheme.border)),
            ),
            child: ListView.separated(
              shrinkWrap: true,
              padding: const EdgeInsets.symmetric(vertical: 16),
              itemCount: lineItems.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final item = lineItems[index];
                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item['name'], style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                        Text('${item['qty']} x ₦${item['price']}', style: TextStyle(fontSize: 12, color: colorScheme.mutedForeground)),
                      ],
                    ),
                    Text('₦${item['qty'] * item['price']}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Total Paid', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              Text('₦${totalAmount.toStringAsFixed(0)}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 24),
          ShadButton.outline(
            width: double.infinity,
            onPressed: () => context.pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// 4. ADD ATTENDANT DIALOG
// ============================================================================
class AddAttendantDialog extends HookConsumerWidget {
  const AddAttendantDialog({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = ShadTheme.of(context).colorScheme;
    
    final nameCtrl = useTextEditingController();
    final pinCtrl = useTextEditingController();
    final confirmCtrl = useTextEditingController();
    
    final recoveryCode = useState<String?>(null);
    final isLoading = useState(false);

    void submit() async {
      if (pinCtrl.text != confirmCtrl.text || pinCtrl.text.length < 4) {
        ShadToaster.of(context).show(const ShadToast.destructive(description: Text('Invalid PIN or mismatch.')));
        return;
      }
      isLoading.value = true;
      
      // Simulate account creation returning a generated code
      await Future.delayed(const Duration(seconds: 1));
      recoveryCode.value = "K9P2-X7M1"; // Mocked code
      
      isLoading.value = false;
    }

    // Success State - Show Recovery Code
    if (recoveryCode.value != null) {
      return Dialog(
        backgroundColor: colorScheme.background,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56, height: 56,
                decoration: BoxDecoration(color: Colors.amber.withOpacity(0.15), shape: BoxShape.circle),
                child: const Icon(Icons.vpn_key_rounded, color: Colors.amber, size: 28),
              ),
              const SizedBox(height: 16),
              const Text('Attendant Created', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text(
                'Give this recovery code to the attendant. They will need it if they forget their PIN.',
                textAlign: TextAlign.center,
                style: TextStyle(color: colorScheme.mutedForeground, fontSize: 13),
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                decoration: BoxDecoration(color: colorScheme.muted, borderRadius: BorderRadius.circular(8)),
                child: Text(
                  recoveryCode.value!,
                  style: const TextStyle(fontSize: 28, fontFamily: 'monospace', fontWeight: FontWeight.bold, letterSpacing: 3),
                ),
              ),
              const SizedBox(height: 32),
              ShadButton(
                width: double.infinity,
                onPressed: () => context.pop(),
                child: const Text('Done'),
              ),
            ],
          ),
        ),
      );
    }

    // Default Form State
    return _BaseDialog(
      title: 'Add Attendant',
      subtitle: 'Create a restricted sub-account.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Attendant Name', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
          const SizedBox(height: 8),
          ShadInput(controller: nameCtrl, placeholder: const Text('e.g. John Doe')),
          const SizedBox(height: 16),

          const Text('Create 4-Digit PIN', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
          const SizedBox(height: 8),
          ShadInput(controller: pinCtrl, placeholder: const Text('••••'), obscureText: true, keyboardType: TextInputType.number, maxLength: 4),
          const SizedBox(height: 16),

          const Text('Confirm PIN', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
          const SizedBox(height: 8),
          ShadInput(controller: confirmCtrl, placeholder: const Text('••••'), obscureText: true, keyboardType: TextInputType.number, maxLength: 4),
          const SizedBox(height: 24),

          ShadButton(
            width: double.infinity,
            onPressed: isLoading.value ? null : submit,
            child: isLoading.value ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Create Account'),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// 5. RESET PIN DIALOG
// ============================================================================
class ResetPinDialog extends HookConsumerWidget {
  const ResetPinDialog({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedUser = useState<UserModel?>(null);
    final codeCtrl = useTextEditingController();
    final newPinCtrl = useTextEditingController();
    final confirmCtrl = useTextEditingController();
    final isLoading = useState(false);

    // Fetch active users from DB
    final usersMemo = useMemoized(() => ref.read(userRepositoryProvider).getActiveUsers());
    final usersFuture = useFuture(usersMemo);

    void submit() async {
      if (selectedUser.value == null) {
        ShadToaster.of(context).show(const ShadToast.destructive(description: Text('Select a user first.')));
        return;
      }
      if (newPinCtrl.text.length != 4 || newPinCtrl.text != confirmCtrl.text || codeCtrl.text.isEmpty) {
        ShadToaster.of(context).show(const ShadToast.destructive(description: Text('Invalid code or PIN mismatch.')));
        return;
      }
      
      isLoading.value = true;
      
      final authUseCases = ref.read(authUseCasesProvider);
      final success = await authUseCases.resetPinWithRecoveryCode(
        selectedUser.value!.id!,
        codeCtrl.text.trim().toUpperCase(),
        newPinCtrl.text,
      );
      
      isLoading.value = false;

      if (success) {
        if (context.mounted) {
          context.pop();
          ShadToaster.of(context).show(const ShadToast(description: Text('PIN successfully reset!')));
        }
      } else {
        if (context.mounted) {
          ShadToaster.of(context).show(const ShadToast.destructive(description: Text('Invalid Recovery Code.')));
        }
      }
    }

    return _BaseDialog(
      title: 'Reset PIN',
      subtitle: 'Use your recovery code to reset a PIN.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Select Account', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
          const SizedBox(height: 8),
          if (usersFuture.connectionState == ConnectionState.waiting)
            const Center(child: CircularProgressIndicator())
          else if (usersFuture.hasData)
            ShadSelect<UserModel>(
              placeholder: const Text('Select User'),
              initialValue: selectedUser.value,
              onChanged: (val) => selectedUser.value = val,
              options: usersFuture.data!.map((u) => ShadOption(value: u, child: Text('${u.name} (${u.role.toUpperCase()})'))).toList(),
              selectedOptionBuilder: (context, value) => Text('${value.name} (${value.role.toUpperCase()})', style: const TextStyle(fontWeight: FontWeight.w500)),
            ),
          const SizedBox(height: 16),

          const Text('Recovery Code', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
          const SizedBox(height: 8),
          ShadInput(controller: codeCtrl, placeholder: const Text('XXXX-XXXX')),
          const SizedBox(height: 16),

          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('New PIN', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                    const SizedBox(height: 8),
                    ShadInput(controller: newPinCtrl, placeholder: const Text('••••'), obscureText: true, keyboardType: TextInputType.number, maxLength: 4),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Confirm', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                    const SizedBox(height: 8),
                    ShadInput(controller: confirmCtrl, placeholder: const Text('••••'), obscureText: true, keyboardType: TextInputType.number, maxLength: 4),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          ShadButton(
            width: double.infinity,
            onPressed: isLoading.value ? null : submit,
            child: isLoading.value ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Reset PIN'),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// 6. ALERT THRESHOLDS DIALOG
// ============================================================================
class AlertThresholdsDialog extends HookConsumerWidget {
  const AlertThresholdsDialog({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final qtyCtrl = useTextEditingController(text: '5');
    final expiryCtrl = useTextEditingController(text: '30');
    final isLoading = useState(false);

    void submit() async {
      isLoading.value = true;
      await Future.delayed(const Duration(milliseconds: 500));
      if (context.mounted) {
        context.pop();
        ShadToaster.of(context).show(const ShadToast(description: Text('Threshold preferences saved')));
      }
    }

    return _BaseDialog(
      title: 'Alert Thresholds',
      subtitle: 'Set when the system should warn you.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Global Minimum Quantity', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
          const SizedBox(height: 8),
          ShadInput(controller: qtyCtrl, keyboardType: TextInputType.number),
          const SizedBox(height: 16),

          const Text('Expiry Warning (Days)', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
          const SizedBox(height: 8),
          ShadInput(controller: expiryCtrl, keyboardType: TextInputType.number),
          const SizedBox(height: 24),

          ShadButton(
            width: double.infinity,
            onPressed: isLoading.value ? null : submit,
            child: isLoading.value ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Save Preferences'),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// 7. RESET APP DIALOG
// ============================================================================
class ResetAppDialog extends HookConsumerWidget {
  const ResetAppDialog({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = ShadTheme.of(context).colorScheme;
    final textTheme = ShadTheme.of(context).textTheme;

    // Step 1: Initial warning. Step 2: Typing confirmation. Step 3: PIN Verification.
    final step = useState(1);
    final confirmController = useTextEditingController();
    final pinController = useTextEditingController();
    final isConfirming = useValueListenable(confirmController);
    final isPinning = useValueListenable(pinController);
    final isLoading = useState(false);
    final errorMessage = useState<String?>(null);

    final canProceedStep2 = isConfirming.text.trim().toUpperCase() == 'WIPE';
    final canProceedStep3 = isPinning.text.length == 4;
    final user = ref.read(authProvider).user;

    String getTitle() {
      if (step.value == 1) return 'Wipe All App Data?';
      if (step.value == 2) return 'Final Confirmation';
      return 'Security Verification';
    }

    return Dialog(
      backgroundColor: colorScheme.background,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: 400,
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  step.value == 3 ? Icons.lock_outline_rounded : Icons.warning_amber_rounded, 
                  color: step.value == 3 ? colorScheme.foreground : colorScheme.destructive, 
                  size: 28,
                ),
                const SizedBox(width: 12),
                Text(
                  getTitle(),
                  style: textTheme.h4.copyWith(fontSize: 18),
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            if (step.value == 1) ...[
              Text(
                'This action is completely destructive. It will delete all your products, sales history, users, and stock records. You will be logged out and returned to the onboarding screen.',
                style: TextStyle(color: colorScheme.mutedForeground, fontSize: 14, height: 1.5),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  ShadButton.outline(
                    child: const Text('Cancel'),
                    onPressed: () => context.pop(),
                  ),
                  const SizedBox(width: 12),
                  ShadButton.destructive(
                    child: const Text('Yes, Proceed'),
                    onPressed: () => step.value = 2,
                  ),
                ],
              ),
            ] else if (step.value == 2) ...[
              Text(
                'To verify that you absolutely want to wipe this device, type WIPE below.',
                style: TextStyle(color: colorScheme.mutedForeground, fontSize: 14, height: 1.5),
              ),
              const SizedBox(height: 16),
              ShadInput(
                controller: confirmController,
                placeholder: const Text('WIPE'),
                autofocus: true,
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  ShadButton.outline(
                    child: const Text('Cancel'),
                    onPressed: () => context.pop(),
                  ),
                  const SizedBox(width: 12),
                  ShadButton.destructive(
                    enabled: canProceedStep2,
                    child: const Text('Next'),
                    onPressed: () => step.value = 3,
                  ),
                ],
              ),
            ] else ...[
              Text(
                'Enter your 4-digit PIN to authorize this action.',
                style: TextStyle(color: colorScheme.mutedForeground, fontSize: 14, height: 1.5),
              ),
              const SizedBox(height: 16),
              ShadInput(
                controller: pinController,
                placeholder: const Text('••••'),
                obscureText: true,
                keyboardType: TextInputType.number,
                maxLength: 4,
                autofocus: true,
              ),
              if (errorMessage.value != null) ...[
                const SizedBox(height: 8),
                Text(
                  errorMessage.value!,
                  style: TextStyle(color: colorScheme.destructive, fontSize: 12),
                ),
              ],
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  ShadButton.outline(
                    child: const Text('Cancel'),
                    onPressed: () => context.pop(),
                  ),
                  const SizedBox(width: 12),
                  ShadButton.destructive(
                    enabled: canProceedStep3 && !isLoading.value,
                    child: isLoading.value 
                      ? const SizedBox(
                          width: 16, height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Text('Delete Everything'),
                    onPressed: () async {
                      if (user == null || user.id == null) return;
                      
                      isLoading.value = true;
                      errorMessage.value = null;
                      
                      // Authenticate user's PIN
                      final authUser = await ref.read(userRepositoryProvider).authenticate(user.id!, pinController.text);
                      
                      if (authUser == null) {
                        isLoading.value = false;
                        errorMessage.value = 'Incorrect PIN.';
                        return;
                      }
                      
                      // Clear SQLite Database
                      await DatabaseHelper().clearAllData();
                      
                      // Clear SharedPreferences
                      final prefs = await SharedPreferences.getInstance();
                      await prefs.clear();
                      
                      ref.read(authProvider.notifier).logout();

                      if (context.mounted) {
                        ShadToaster.of(context).show(
                          const ShadToast.destructive(description: Text('App data wiped.')),
                        );
                        context.go(RouteConstants.onboarding);
                      }
                    },
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

