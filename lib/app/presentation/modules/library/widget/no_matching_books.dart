import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// Shown in place of the grid when no book's title matches the search.
class NoMatchingBooks extends StatelessWidget {
  final String query;

  const NoMatchingBooks({required this.query, super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: dimen_12, vertical: 40),
      child: Column(
        children: [
          const Text(
            'No books found',
            textAlign: TextAlign.center,
            style: dialogTitle,
          ),
          const SizedBox(height: dimen_8),
          Text(
            'No book in your library has "${query.trim()}" in its title.',
            textAlign: TextAlign.center,
            style: dialogBody,
          ),
        ],
      ),
    );
  }
}
