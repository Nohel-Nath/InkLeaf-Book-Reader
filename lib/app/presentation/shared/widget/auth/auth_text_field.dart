import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/presentation/shared/widget/stroke_icon/stroke_icon.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// Labelled input with a leading icon, as used by the login, sign up and
/// password forms. Password fields get a show/hide eye button.
class AuthTextField extends StatefulWidget {
  final String label;
  final String placeholder;
  final StrokeIcons icon;
  final bool isPassword;
  final String? hint;
  final String? errorText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextEditingController? controller;
  final bool autofocus;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onSubmitted;

  const AuthTextField({
    required this.label,
    required this.placeholder,
    required this.icon,
    this.isPassword = false,
    this.hint,
    this.errorText,
    this.keyboardType,
    this.textInputAction,
    this.controller,
    this.autofocus = false,
    this.inputFormatters,
    this.onSubmitted,
    super.key,
  });

  @override
  State<AuthTextField> createState() => _AuthTextFieldState();
}

class _AuthTextFieldState extends State<AuthTextField> {
  final FocusNode _focusNode = FocusNode();
  late final MutableState<bool> _obscuredState =
      MutableState<bool>(initialValue: widget.isPassword);

  @override
  void dispose() {
    _focusNode.dispose();
    _obscuredState.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Rebuilds when the box gains or loses focus, or the eye is tapped.
    return ListenableBuilder(
      listenable: Listenable.merge([_focusNode, _obscuredState]),
      builder: (context, _) => _buildField(
        focused: _focusNode.hasFocus,
        obscured: _obscuredState.value,
      ),
    );
  }

  Widget _buildField({required bool focused, required bool obscured}) {
    final hasError = widget.errorText != null;
    return Padding(
      padding: const EdgeInsets.only(bottom: dimen_14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.label, style: fieldLabel),
          const SizedBox(height: dimen_7),
          Container(
            height: dimen_54,
            padding: const EdgeInsets.symmetric(horizontal: dimen_16),
            decoration: BoxDecoration(
              color: surfaceWhite,
              borderRadius: BorderRadius.circular(dimen_16),
              border: Border.all(
                color: hasError
                    ? dangerColor
                    : (focused ? brandAccent : Colors.transparent),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: shadowTint.withValues(alpha: 0.2),
                  offset: const Offset(0, 4),
                  blurRadius: 14,
                  spreadRadius: -6,
                ),
              ],
            ),
            child: Row(
              children: [
                StrokeIcon(
                  widget.icon,
                  size: dimen_19,
                  color: focused ? brandPrimary : inkTertiary,
                ),
                const SizedBox(width: dimen_10),
                Expanded(
                  child: TextField(
                    controller: widget.controller,
                    focusNode: _focusNode,
                    autofocus: widget.autofocus,
                    obscureText: obscured,
                    keyboardType: widget.keyboardType,
                    textInputAction: widget.textInputAction,
                    inputFormatters: widget.inputFormatters,
                    onSubmitted: widget.onSubmitted,
                    cursorColor: brandPrimary,
                    style: fieldInput,
                    decoration: InputDecoration(
                      isCollapsed: true,
                      border: InputBorder.none,
                      hintText: widget.placeholder,
                      hintStyle: fieldPlaceholder,
                    ),
                  ),
                ),
                if (widget.isPassword)
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _obscuredState.value = !obscured,
                    child: Padding(
                      padding: const EdgeInsets.only(left: dimen_10),
                      child: StrokeIcon(
                        obscured ? StrokeIcons.eye : StrokeIcons.eyeOff,
                        size: dimen_19,
                        color: inkTertiary,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (hasError) ...[
            const SizedBox(height: dimen_7),
            Text(widget.errorText!, style: fieldError),
          ] else if (widget.hint != null) ...[
            const SizedBox(height: dimen_7),
            Text(widget.hint!, style: fieldHint),
          ],
        ],
      ),
    );
  }
}
