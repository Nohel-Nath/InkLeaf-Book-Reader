import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/core/constants/app_constants.dart';
import 'package:inkleaf/app/presentation/base/screen_state.dart';
import 'package:inkleaf/app/presentation/modules/help/model/faq_item.dart';
import 'package:inkleaf/app/presentation/modules/help/widget/faq_tile.dart';
import 'package:inkleaf/app/presentation/modules/profile/widget/profile_group.dart';
import 'package:inkleaf/app/presentation/modules/profile/widget/profile_list_item.dart';
import 'package:inkleaf/app/presentation/shared/widget/screen_app_bar.dart';
import 'package:inkleaf/app/presentation/shared/widget/stroke_icon/stroke_icon.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// Answers to common questions, with a search box, and a way to reach support.
class HelpSupportScreen extends StatefulWidget {
  const HelpSupportScreen({super.key});

  @override
  State<HelpSupportScreen> createState() => _HelpSupportScreenState();
}

class _HelpSupportScreenState extends ScreenState<HelpSupportScreen> {
  final TextEditingController _search = TextEditingController();
  final MutableState<String> _query = MutableState<String>(initialValue: '');

  @override
  void dispose() {
    _search.dispose();
    _query.dispose();
    super.dispose();
  }

  Future<void> _copyEmail() async {
    await Clipboard.setData(
      const ClipboardData(text: AppConstants.supportEmail),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Email address copied'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  /// The sections to show: all of them, or only the questions that match.
  List<FaqSection> _sectionsFor(String text) {
    final query = text.trim();
    if (query.isEmpty) return faqSections;
    return [
      for (final section in faqSections)
        if (section.items.any((item) => item.matches(query)))
          FaqSection(
            title: section.title,
            items: [
              for (final item in section.items)
                if (item.matches(query)) item,
            ],
          ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            ScreenAppBar(
              title: 'Help & Support',
              subtitle: 'Answers to common questions',
              onBack: () => context.pop(),
            ),
            Expanded(
              child: StateBuilder<String>(
                state: _query,
                builder: (context, query, _) => _buildList(query),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildList(String query) {
    final sections = _sectionsFor(query);
    final hasEmail = AppConstants.supportEmail.isNotEmpty;

    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.fromLTRB(
        dimen_18,
        dimen_4,
        dimen_18,
        dimen_24 + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        _SearchField(
          controller: _search,
          onChanged: (value) => _query.value = value,
        ),
        if (sections.isEmpty)
          _NoResults(query: query.trim(), hasEmail: hasEmail)
        else
          for (var i = 0; i < sections.length; i++)
            ProfileGroup(
              label: sections[i].title,
              children: [
                for (final item in sections[i].items)
                  FaqTile(key: ValueKey(item.question), item: item),
              ],
            ),
        if (hasEmail && sections.isNotEmpty)
          ProfileGroup(
            label: 'Still need help?',
            children: [
              ProfileListItem(
                icon: StrokeIcons.mail,
                label: 'Contact support',
                onTap: _copyEmail,
                trailing: const Text(
                  AppConstants.supportEmail,
                  style: fieldHint,
                ),
              ),
            ],
          ),
      ],
    );
  }
}

class _SearchField extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  const _SearchField({required this.controller, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: dimen_20),
      padding: const EdgeInsets.symmetric(horizontal: dimen_16),
      decoration: BoxDecoration(
        color: surfaceWhite,
        borderRadius: BorderRadius.circular(dimen_22),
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
          const StrokeIcon(StrokeIcons.search, size: 18, color: inkTertiary),
          const SizedBox(width: dimen_10),
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              textInputAction: TextInputAction.search,
              style: searchInput,
              decoration: const InputDecoration(
                hintText: 'Search help',
                hintStyle: searchPlaceholder,
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.symmetric(vertical: dimen_16),
              ),
            ),
          ),
          if (controller.text.isNotEmpty)
            GestureDetector(
              onTap: () {
                controller.clear();
                onChanged('');
              },
              child: const Padding(
                padding: EdgeInsets.all(dimen_4),
                child: Icon(Icons.close_rounded, size: 18, color: inkTertiary),
              ),
            ),
        ],
      ),
    );
  }
}

class _NoResults extends StatelessWidget {
  final String query;
  final bool hasEmail;

  const _NoResults({required this.query, required this.hasEmail});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: dimen_40),
      child: Column(
        children: [
          const StrokeIcon(StrokeIcons.search, size: 32, color: inkTertiary),
          const SizedBox(height: dimen_12),
          Text('No answers for "$query"', style: cardTitle),
          const SizedBox(height: dimen_6),
          Text(
            hasEmail
                ? 'Try other words, or write to ${AppConstants.supportEmail}.'
                : 'Try other words.',
            textAlign: TextAlign.center,
            style: sheetLead,
          ),
        ],
      ),
    );
  }
}
