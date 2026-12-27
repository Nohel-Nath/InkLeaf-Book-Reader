import 'package:flutter/material.dart';
import 'package:inkleaf/app/domain/entities/chat_message_entity.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// One message of a chat. The reader's are on the right, the AI's on the left
/// with tappable page numbers under them.
class ChatBubble extends StatelessWidget {
  final ChatMessageEntity message;
  final ValueChanged<int>? onPageTap;

  const ChatBubble({required this.message, this.onPageTap, super.key});

  static final RegExp _outsideLabel = RegExp(r'^\s*Not from the book\.?\s*');

  @override
  Widget build(BuildContext context) {
    final isUser = message.role == ChatRole.user;
    final outside = !isUser && _outsideLabel.hasMatch(message.content);
    final text = outside
        ? message.content.replaceFirst(_outsideLabel, '')
        : message.content;

    return Padding(
      padding: const EdgeInsets.only(bottom: dimen_12),
      child: Align(
        alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.sizeOf(context).width * 0.82,
          ),
          child: Column(
            crossAxisAlignment:
                isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: dimen_14,
                  vertical: dimen_12,
                ),
                decoration: BoxDecoration(
                  color: isUser ? brandPrimary : surfaceWhite,
                  borderRadius: BorderRadius.circular(dimen_18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (outside) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: dimen_8,
                          vertical: dimen_2,
                        ),
                        decoration: BoxDecoration(
                          color: warnSoft,
                          borderRadius: BorderRadius.circular(dimen_8),
                        ),
                        child: Text(
                          'Not from the book',
                          style: fieldHint.copyWith(
                            fontWeight: FontWeight.w600,
                            color: inkPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(height: dimen_6),
                    ],
                    SelectableText(
                      text,
                      style: noteText.copyWith(
                        height: 1.4,
                        color: isUser ? Colors.white : inkPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              if (!isUser && message.pageRefs.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: dimen_6),
                  child: Wrap(
                    spacing: dimen_8,
                    runSpacing: dimen_6,
                    children: [
                      for (final page in message.pageRefs)
                        ActionChip(
                          label: Text('Page $page', style: linkText),
                          backgroundColor: brandSoft,
                          side: BorderSide.none,
                          onPressed:
                              onPageTap == null ? null : () => onPageTap!(page),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
