import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class PrimaryButton extends StatelessWidget {
  final String label;
  final bool loading;
  final VoidCallback? onPressed;
  const PrimaryButton({super.key, required this.label, this.loading = false, this.onPressed});
  @override
  Widget build(BuildContext context) => SizedBox(height: 56, child: FilledButton(
    style: FilledButton.styleFrom(
      backgroundColor: AppColors.forest,
      foregroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
    ),
    onPressed: loading ? null : onPressed,
    child: loading ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : Text(label),
  ));
}
