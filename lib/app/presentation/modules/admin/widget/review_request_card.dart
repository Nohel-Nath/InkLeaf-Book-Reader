import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/modules/admin/model/review_request_item.dart';
import 'package:inkleaf/app/presentation/modules/admin/widget/admin_small_button.dart';
import 'package:inkleaf/app/presentation/modules/admin/widget/icon_stat.dart';
import 'package:inkleaf/app/presentation/shared/widget/book/book_cover.dart';
import 'package:inkleaf/app/presentation/shared/widget/stroke_icon/stroke_icon.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// A sharing request waiting for the admin: cover, who sent it, the reader's
/// description and the Open / Reject / Approve buttons. Once approved the
/// buttons give way to a confirmation line.
class ReviewRequestCard extends StatelessWidget {
  final ReviewRequestItem request;
  final bool isApproved;
  final VoidCallback? onOpen;
  final VoidCallback? onReject;
  final VoidCallback? onApprove;

  const ReviewRequestCard({
    required this.request,
    required this.isApproved,
    this.onOpen,
    this.onReject,
    this.onApprove,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: dimen_12),
      padding: const EdgeInsets.all(dimen_14),
      decoration: BoxDecoration(
        color: surfaceWhite,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: shadowTint.withValues(alpha: 0.2),
            offset: const Offset(0, 4),
            blurRadius: 14,
            spreadRadius: -6,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BookCover(
                bookId: request.bookId,
                title: request.title,
                colorStart: request.coverStart,
                colorEnd: request.coverEnd,
                width: 52,
              ),
              const SizedBox(width: dimen_12),
              Expanded(child: _buildMeta()),
            ],
          ),
          if (request.bookDetails != null)
            Container(
              margin: const EdgeInsets.only(top: dimen_10),
              padding: const EdgeInsets.symmetric(
                horizontal: dimen_12,
                vertical: dimen_10,
              ),
              decoration: BoxDecoration(
                color: warnSoft,
                borderRadius: BorderRadius.circular(dimen_12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(request.bookDetails!, style: tipText),
                  const SizedBox(height: dimen_6),
                  const Text(
                    'A published book: check that its copyright has ended or '
                    'that the reader has permission, for this edition.',
                    style: tipText,
                  ),
                ],
              ),
            ),
          if (request.description.isNotEmpty)
            Container(
              margin: const EdgeInsets.only(top: dimen_10),
              padding: const EdgeInsets.symmetric(
                horizontal: dimen_12,
                vertical: dimen_10,
              ),
              decoration: BoxDecoration(
                color: softSurface,
                borderRadius: BorderRadius.circular(dimen_12),
              ),
              child: Text(request.description, style: requestDescription),
            ),
          if (isApproved) _buildDoneLine() else _buildActions(),
        ],
      ),
    );
  }

  Widget _buildMeta() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(request.title, style: requestTitle),
        const SizedBox(height: 5),
        Row(
          children: [
            Container(
              width: dimen_20,
              height: dimen_20,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: brandSoft,
              ),
              child: Text(request.sharerInitials, style: requestAvatarInitials),
            ),
            const SizedBox(width: dimen_6),
            Flexible(
              child: Text(
                '${request.kind} by ${request.sharer}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: requestByline,
              ),
            ),
          ],
        ),
        const SizedBox(height: dimen_7),
        Wrap(
          spacing: dimen_12,
          runSpacing: dimen_4,
          children: [
            if (request.pages != null)
              IconStat(icon: StrokeIcons.file, label: '${request.pages} pages'),
            IconStat(icon: StrokeIcons.clock, label: request.sentAgo),
          ],
        ),
      ],
    );
  }

  Widget _buildDoneLine() {
    return const Padding(
      padding: EdgeInsets.only(top: dimen_12),
      child: Row(
        children: [
          StrokeIcon(
            StrokeIcons.check,
            size: dimen_16,
            color: successInk,
            strokeWidth: 2.4,
          ),
          SizedBox(width: dimen_6),
          Flexible(
            child: Text('Approved and live in Explore', style: doneLine),
          ),
        ],
      ),
    );
  }

  Widget _buildActions() {
    return Padding(
      padding: const EdgeInsets.only(top: dimen_12),
      child: Row(
        children: [
          Expanded(
            child: AdminSmallButton(
              label: 'Open',
              icon: StrokeIcons.eye,
              background: brandSoft,
              foreground: brandPrimary,
              onPressed: onOpen,
            ),
          ),
          const SizedBox(width: dimen_8),
          Expanded(
            child: AdminSmallButton(
              label: 'Reject',
              background: dangerSoft,
              foreground: dangerColor,
              onPressed: onReject,
            ),
          ),
          const SizedBox(width: dimen_8),
          Expanded(
            // A published book is added as a classic, not published as it
            // is, so its button says so and has room for it.
            flex: request.isPublishedBook ? 2 : 1,
            child: AdminSmallButton(
              label:
                  request.isPublishedBook ? 'Approve as a classic' : 'Approve',
              background: brandPrimary,
              foreground: surfaceWhite,
              onPressed: onApprove,
            ),
          ),
        ],
      ),
    );
  }
}
