import 'package:cinevo/core/theme/app_colors.dart';
import 'package:flutter/material.dart';

class CinevoTextField extends StatefulWidget {
  const CinevoTextField({
    super.key,
    required this.controller,
    required this.hintText,
    required this.prefixIcon,
    this.validator,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.suffixIcon,
    this.onChanged,
    this.showSuccessIcon = true,
    this.maxLines = 1,
    this.enabled = true,
  });

  final TextEditingController controller;
  final String hintText;
  final IconData prefixIcon;
  final String? Function(String?)? validator;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Widget? suffixIcon;
  final ValueChanged<String>? onChanged;
  final bool showSuccessIcon;
  final int maxLines;
  final bool enabled;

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
      widget.controller.text.isNotEmpty &&
      widget.validator != null;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocusChange);
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChange);
    _focusNode.dispose();
    super.dispose();
  }

  void _onFocusChange() {
    setState(() => _isFocused = _focusNode.hasFocus);
  }

  void _runValidation(String value) {
    final result = widget.validator?.call(value);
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

    // Priority: Error (red) -> Success (green) -> Focused (neonPurple) -> Default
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
      maxLines: widget.maxLines,
      enabled: widget.enabled,
      style: textTheme.bodyLarge,
      onChanged: (value) {
        _runValidation(value);
        widget.onChanged?.call(value);
      },
      validator: (value) {
        final result = widget.validator?.call(value);
        // Sync state when Form.validate() is called on button press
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
        hintText: widget.hintText,
        hintStyle: const TextStyle(color: AppColors.hintText),
        prefixIcon: Icon(widget.prefixIcon, color: prefixIconColor, size: 20),
        suffixIcon: resolvedSuffix,
        enabledBorder: _buildBorder(activeBorderColor),
        focusedBorder: _buildBorder(activeBorderColor, width: 1.8),
        errorBorder: _buildBorder(_errorColor),
        focusedErrorBorder: _buildBorder(_errorColor, width: 1.8),
        errorStyle: const TextStyle(color: _errorColor, fontSize: 12),
      ),
    );
  }
}
