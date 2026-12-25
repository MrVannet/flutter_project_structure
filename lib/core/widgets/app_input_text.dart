import 'package:flutter/material.dart';

import '../theme/app_color.dart';
import '../utils/extensions/context_extension.dart';

class AppInputText extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode? focusNode;
  final String? hintText;
  final TextStyle? hintStyle;
  final TextStyle? textStyle;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onFieldSubmitted;
  final bool isSearch;
  final TextInputType keyboardType;
  final TextInputAction? textInputAction;
  final bool obscureText;
  final String? Function(String?)? validator;
  final EdgeInsetsGeometry? contentPadding;
  final Color? fillColor;
  final Color? borderColor;
  final Color? focusedBorderColor;
  final double borderRadius;
  final double focusedBorderWidth;
  final bool enabled;
  final bool showBorder;

  /// For password managers, e.g. `[AutofillHints.username]`.
  final Iterable<String>? autofillHints;

  const AppInputText({
    super.key,
    required this.controller,
    this.focusNode,
    this.hintText,
    this.hintStyle,
    this.textStyle,
    this.prefixIcon,
    this.suffixIcon,
    this.onChanged,
    this.onFieldSubmitted,
    this.isSearch = false,
    this.keyboardType = TextInputType.text,
    this.textInputAction,
    this.obscureText = false,
    this.validator,
    this.contentPadding,
    this.fillColor,
    this.borderColor,
    this.focusedBorderColor,
    this.borderRadius = 8,
    this.focusedBorderWidth = 1.5,
    this.enabled = true,
    this.showBorder = true,
    this.autofillHints,
  });

  InputBorder _border(Color color, [double width = 1]) => showBorder
      ? OutlineInputBorder(
          borderRadius: BorderRadius.circular(borderRadius),
          borderSide: BorderSide(color: color, width: width),
        )
      : InputBorder.none;

  @override
  Widget build(BuildContext context) {
    final defaultBorder = borderColor ?? AppColors.grey;
    final activeBorder = focusedBorderColor ?? AppColors.primary;
    return TextFormField(
      controller: controller,
      focusNode: focusNode,
      enabled: enabled,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      obscureText: obscureText,
      style: textStyle,
      onChanged: onChanged,
      onFieldSubmitted: onFieldSubmitted,
      validator: validator,
      autofillHints: autofillHints,
      decoration: InputDecoration(
        filled: true,
        fillColor: fillColor ?? AppColors.white,
        hintText: hintText ?? (isSearch ? context.tr('search_hint') : null),
        hintStyle: hintStyle,
        prefixIcon:
            prefixIcon ??
            (isSearch ? const Icon(Icons.search, color: AppColors.grey) : null),
        suffixIcon: suffixIcon,
        contentPadding:
            contentPadding ??
            const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        enabledBorder: _border(defaultBorder),
        disabledBorder: _border(defaultBorder.withValues(alpha: 0.5)),
        focusedBorder: _border(activeBorder, focusedBorderWidth),
        errorBorder: _border(AppColors.error),
        focusedErrorBorder: _border(AppColors.error, focusedBorderWidth),
      ),
    );
  }
}
