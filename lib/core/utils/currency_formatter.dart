/// Formats a whole-naira integer with thousand separators.
/// formatNaira(10500) → '₦10,500'
/// formatNaira(350) → '₦350'
String formatNaira(int amount) {
  final isNegative = amount < 0;
  final absStr = amount.abs().toString();
  final formatted = absStr.replaceAllMapped(
    RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
    (m) => '${m[1]},',
  );
  return isNegative ? '-₦$formatted' : '₦$formatted';
}
