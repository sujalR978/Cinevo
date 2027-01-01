import 'package:cinevo/core/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class CinevoTextField extends StatefulWidget {
  const CinevoTextField({
    super.key,
    required this.controller,
    required this.hintText,
    this.prefixIcon,
    this.validator,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.suffixIcon,
    this.onChanged,
    this.inputFormatters,
    this.textCapitalization = TextCapitalization.none,
    this.showSuccessIcon = true,
    this.maxLines = 1,
    this.minLines,
    this.enabled = true,
    this.readOnly = false,
    this.onTap,
    this.fillColor,
  });

  final TextEditingController controller;
  final String hintText;
  final IconData? prefixIcon;
  final String? Function(String?)? validator;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Widget? suffixIcon;
  final ValueChanged<String>? onChanged;
  final List<TextInputFormatter>? inputFormatters;
  final TextCapitalization textCapitalization;
  final bool showSuccessIcon;
  final int maxLines;
  final int? minLines;
  final bool enabled;
  final bool readOnly;
  final VoidCallback? onTap;
  final Color? fillColor;

  @override
  State<CinevoTextField> createState() => _CinevoTextFieldState();
}

class _CinevoTextFieldState extends State<CinevoTextField> {
  final FocusNode _focusNode = FocusNode();

  bool _hasInteracted = false;
  bool _isFocused = false;
  String? _errorText;

  static const Color _errorColor = AppColors.errorDark;
  static const Color _successColor = AppColors.successContainer;

  bool get _hasError => _hasInteracted && _errorText != null;
  bool get _isSuccess =>
      _hasInteracted &&
      _errorText == null &&
      widget.controller.text.trim().isNotEmpty &&
      widget.validator != null;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocusChange);
    widget.controller.addListener(_onTextChanged);
  }

  @override
  void didUpdateWidget(covariant CinevoTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onTextChanged);
      widget.controller.addListener(_onTextChanged);
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChange);
    widget.controller.removeListener(_onTextChanged);
    _focusNode.dispose();
    super.dispose();
  }

  void _onFocusChange() {
    final wasFocused = _isFocused;
    final nowFocused = _focusNode.hasFocus;
    if (wasFocused && !nowFocused && widget.controller.text.isNotEmpty) {
      _runValidation(widget.controller.text);
    } else if (mounted) {
      setState(() => _isFocused = nowFocused);
    }
  }

  void _onTextChanged() {
    // Keeps success/error border states accurate when text is set programmatically
    // (e.g., from the Google Maps picker).
    if (!_hasInteracted && widget.controller.text.isEmpty) return;
    if (mounted) setState(() {});
  }

  void _runValidation(String value) {
    final result = widget.validator?.call(value);
    if (!mounted) return;
    setState(() {
      _hasInteracted = true;
      _errorText = result;
    });
  }

  OutlineInputBorder _buildBorder(Color color, {double width = 1.4}) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: color, width: width),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final effectiveMaxLines = widget.obscureText ? 1 : widget.maxLines;

    // Priority: Error -> Success -> Focused -> Default
    final Color activeBorderColor = _hasError
        ? _errorColor
        : _isSuccess
        ? _successColor
        : _isFocused
        ? AppColors.neonPurple
        : AppColors.outlineVariant;

    final Color prefixIconColor = _hasError
        ? _errorColor
        : _isSuccess
        ? _successColor
        : AppColors.neonPurple;

    final Widget? resolvedSuffix =
        widget.suffixIcon ??
        (widget.showSuccessIcon && _isSuccess
            ? const Icon(
                Icons.check_circle_rounded,
                color: _successColor,
                size: 20,
              )
            : null);

    return TextFormField(
      controller: widget.controller,
      focusNode: _focusNode,
      obscureText: widget.obscureText,
      keyboardType: widget.keyboardType,
      textInputAction: widget.textInputAction,
      inputFormatters: widget.inputFormatters,
      textCapitalization: widget.textCapitalization,
      maxLines: effectiveMaxLines,
      minLines: widget.minLines,
      enabled: widget.enabled,
      readOnly: widget.readOnly,
      onTap: widget.onTap,
      style: textTheme.bodyLarge,
      onChanged: (value) {
        _runValidation(value);
        widget.onChanged?.call(value);
      },
      validator: (value) {
        final result = widget.validator?.call(value);
        if (!_hasInteracted || _errorText != result) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              setState(() {
                _hasInteracted = true;
                _errorText = result;
              });
            }
          });
        }
        return result;
      },
      decoration: InputDecoration(
        filled: widget.fillColor != null,
        fillColor: widget.fillColor,
        hintText: widget.hintText,
        hintMaxLines: effectiveMaxLines > 1 ? effectiveMaxLines : 1,
        hintStyle: const TextStyle(color: AppColors.hintText),
        prefixIcon: widget.prefixIcon != null
            ? Padding(
                padding: effectiveMaxLines > 1
                    ? const EdgeInsets.only(bottom: 36)
                    : EdgeInsets.zero,
                child: Icon(
                  widget.prefixIcon,
                  color: prefixIconColor,
                  size: 20,
                ),
              )
            : null,
        suffixIcon: resolvedSuffix,
        enabledBorder: _buildBorder(activeBorderColor),
        focusedBorder: _buildBorder(activeBorderColor, width: 1.8),
        disabledBorder: _buildBorder(
          AppColors.outlineVariant.withValues(alpha: 0.5),
        ),
        errorBorder: _buildBorder(_errorColor),
        focusedErrorBorder: _buildBorder(_errorColor, width: 1.8),
        errorStyle: const TextStyle(color: _errorColor, fontSize: 12),
      ),
    );
  }
}
