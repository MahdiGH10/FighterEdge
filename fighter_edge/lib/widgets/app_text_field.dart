import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_accessibility.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../theme/app_typography.dart';

/// Dark, brand-styled text input used across the auth screens.
class AppTextField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final IconData icon;
  final bool obscure;
  final TextInputType keyboardType;
  final TextInputAction textInputAction;
  final Widget? suffix;
  final String? errorText;
  final bool multilineError;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool autofocus;
  final TextCapitalization textCapitalization;
  final List<TextInputFormatter> inputFormatters;
  final FocusNode? focusNode;
  final Iterable<String>? autofillHints;

  /// A field that shows a value picked elsewhere (a date): tapping it calls
  /// [onTap] instead of opening the keyboard.
  final bool readOnly;
  final VoidCallback? onTap;

  const AppTextField({
    super.key,
    required this.controller,
    required this.label,
    required this.icon,
    this.obscure = false,
    this.keyboardType = TextInputType.text,
    this.textInputAction = TextInputAction.next,
    this.suffix,
    this.errorText,
    this.multilineError = false,
    this.onChanged,
    this.onSubmitted,
    this.autofocus = false,
    this.textCapitalization = TextCapitalization.none,
    this.inputFormatters = const [],
    this.focusNode,
    this.autofillHints,
    this.readOnly = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // Keyboards "correcting" an email address or suggesting a password are
    // the classic reason a correct sign-in fails.
    final literal = obscure || keyboardType == TextInputType.emailAddress;
    return TextField(
      controller: controller,
      focusNode: focusNode,
      autofillHints: autofillHints,
      obscureText: obscure,
      autocorrect: !literal,
      enableSuggestions: !literal,
      keyboardType: keyboardType,
      textCapitalization: textCapitalization,
      textInputAction: textInputAction,
      inputFormatters: inputFormatters,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      autofocus: autofocus,
      readOnly: readOnly,
      showCursor: readOnly ? false : null,
      onTap: onTap,
      style: AppAccessibility.adjustStyle(context, AppType.callout()),
      // Neutral: crimson is reserved for the screen's one primary action.
      cursorColor: AppColors.textPrimary,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: AppAccessibility.adjustStyle(
          context,
          AppType.callout(color: AppAccessibility.textMuted(context)),
        ),
        floatingLabelStyle: WidgetStateTextStyle.resolveWith((states) {
          final color = states.contains(WidgetState.error)
              ? AppColors.negative
              : AppAccessibility.textSecondary(context);
          return AppType.subhead(color: color);
        }),
        prefixIcon:
            Icon(icon, color: AppAccessibility.textMuted(context), size: 20),
        suffixIcon: suffix,
        errorText: multilineError ? null : errorText,
        error: multilineError && errorText != null ? Text(errorText!) : null,
        filled: true,
        fillColor: AppColors.surface,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.button),
          borderSide: BorderSide(color: AppAccessibility.border(context)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.button),
          borderSide: const BorderSide(color: AppColors.textPrimary),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.button),
          borderSide: const BorderSide(color: AppColors.negative),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.button),
          borderSide: const BorderSide(color: AppColors.negative),
        ),
      ),
    );
  }
}
