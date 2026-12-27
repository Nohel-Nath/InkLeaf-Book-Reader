import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// Large screen title with the supporting line underneath.
///
/// Pass [lead] for plain text, or [leadSpans] when part of the line needs
/// emphasis (for example the email address).
class AuthHeading extends StatelessWidget {
  final String title;
  final String? lead;
  final List<InlineSpan>? leadSpans;

  const AuthHeading({
    required this.title,
    this.lead,
    this.leadSpans,
    super.key,
  }) : assert(lead != null || leadSpans != null);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: authTitle),
        const SizedBox(height: dimen_8),
        Text.rich(
          TextSpan(text: lead, children: leadSpans),
          style: authLead,
        ),
      ],
    );
  }
}
