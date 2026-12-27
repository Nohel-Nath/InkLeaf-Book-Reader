import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// The box at the bottom of a chat: the question and a send button.
class ChatComposer extends StatelessWidget {
  final TextEditingController controller;
  final bool enabled;
  final VoidCallback onSend;

  const ChatComposer({
    required this.controller,
    required this.enabled,
    required this.onSend,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding:
            const EdgeInsets.fromLTRB(dimen_18, dimen_8, dimen_18, dimen_10),
        child: Container(
          padding: const EdgeInsets.only(left: dimen_16, right: dimen_6),
          decoration: BoxDecoration(
            color: surfaceWhite,
            borderRadius: BorderRadius.circular(dimen_22),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: TextField(
                  controller: controller,
                  enabled: enabled,
                  minLines: 1,
                  maxLines: 4,
                  textInputAction: TextInputAction.newline,
                  cursorColor: brandPrimary,
                  style: searchInput,
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    hintText: 'Ask anything about this book',
                    hintStyle: searchPlaceholder,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Send',
                onPressed: enabled ? onSend : null,
                icon: Icon(
                  Icons.send_rounded,
                  color: enabled ? brandPrimary : inkTertiary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
