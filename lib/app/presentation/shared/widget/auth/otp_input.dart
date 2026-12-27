import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// Six separate one-digit boxes for entering an emailed code. Focus moves to
/// the next box after a digit and back one box on backspace in an empty box.
class OtpInput extends StatefulWidget {
  static const int length = 6;

  /// Called with everything typed so far (0 to 6 digits) on every change.
  final ValueChanged<String>? onChanged;

  /// Outlines the boxes in red, for a wrong or expired code.
  final bool hasError;

  const OtpInput({this.onChanged, this.hasError = false, super.key});

  @override
  State<OtpInput> createState() => OtpInputState();
}

class OtpInputState extends State<OtpInput> {
  final List<TextEditingController> _controllers = List.generate(
    OtpInput.length,
    (_) => TextEditingController(),
  );
  final List<FocusNode> _focusNodes = List.generate(
    OtpInput.length,
    (_) => FocusNode(),
  );

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    for (final node in _focusNodes) {
      node.dispose();
    }
    super.dispose();
  }

  /// Empties every box and puts the cursor back in the first one.
  void clear() {
    for (final controller in _controllers) {
      controller.clear();
    }
    _focusNodes.first.requestFocus();
    widget.onChanged?.call('');
  }

  void _onChanged(int index, String value) {
    if (value.isNotEmpty && index < OtpInput.length - 1) {
      _focusNodes[index + 1].requestFocus();
    }
    widget.onChanged?.call(_controllers.map((c) => c.text).join());
  }

  KeyEventResult _onKey(int index, KeyEvent event) {
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.backspace &&
        _controllers[index].text.isEmpty &&
        index > 0) {
      _focusNodes[index - 1].requestFocus();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(OtpInput.length, (index) {
        return _OtpBox(
          controller: _controllers[index],
          focusNode: _focusNodes[index],
          semanticLabel: 'Digit ${index + 1}',
          hasError: widget.hasError,
          onChanged: (value) => _onChanged(index, value),
          onKeyEvent: (event) => _onKey(index, event),
        );
      }),
    );
  }
}

class _OtpBox extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final String semanticLabel;
  final bool hasError;
  final ValueChanged<String> onChanged;
  final KeyEventResult Function(KeyEvent event) onKeyEvent;

  const _OtpBox({
    required this.controller,
    required this.focusNode,
    required this.semanticLabel,
    required this.hasError,
    required this.onChanged,
    required this.onKeyEvent,
  });

  @override
  Widget build(BuildContext context) {
    // Rebuilds when the box gains or loses focus.
    return ListenableBuilder(
      listenable: focusNode,
      builder: (context, _) => _buildBox(focused: focusNode.hasFocus),
    );
  }

  Widget _buildBox({required bool focused}) {
    return Container(
      width: dimen_46,
      height: dimen_58,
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
      child: Focus(
        onKeyEvent: (_, event) => onKeyEvent(event),
        child: Semantics(
          label: semanticLabel,
          child: TextField(
            controller: controller,
            focusNode: focusNode,
            textAlign: TextAlign.center,
            keyboardType: TextInputType.number,
            cursorColor: brandPrimary,
            style: otpDigit,
            maxLength: 1,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onChanged: onChanged,
            decoration: const InputDecoration(
              counterText: '',
              border: InputBorder.none,
              contentPadding: EdgeInsets.zero,
            ),
          ),
        ),
      ),
    );
  }
}
