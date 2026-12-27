# In-book search (RD07): design

Status: approved by the project owner on 2026-11-03.

## Goal
Make the reader's Search button work. The reader searches the open book's text layer, lists the matches with page numbers and snippets, and jumps to the page of the tapped match. Library and Explore search already work and are not changed.

## Decisions
- Approach: scan each page's text on the phone with `pdfrx` (`page.loadStructuredText().fullText`), using the document the reader already has open (`PdfDocumentRefFile(path)`). No server work.
- After a jump the match is not highlighted on the page. Matches are highlighted only in the results list.
- The guest reader is unchanged: its Search button stays locked.
- Follows the project rules: no `setState` (`ViewModel` + `MutableState` + `StateBuilder`), Clean Architecture layout, no unrelated changes. `flutter analyze` and `flutter test` are not run; tests are written and the report says they were not run.

## Screen
- A pushed route `readerSearch` (`/reader-search`), like `readerPages`. Args: book title, local file path, page count, current page. It pops with `int?` (the chosen page); the reader calls `vm.goToPage(page)`.
- Top: back button and a search field with a clear (x) button. Below: the match count ("9 matches on 7 pages") and the results list.
- Result tile: "Page N" and a snippet (about 40 characters either side) with the matched text in bold.
- The first 10 results show; "Show N more" reveals the next 10.
- Matching: case-insensitive, whitespace collapsed, starts at 2 or more characters after a 300 ms pause. A new query cancels the scan in progress. Every match is a separate result.
- States: empty ("Type at least 2 letters"); scanning ("Searching page X of N", results appear as found); no matches; no text layer ("This book has no searchable text"); error with retry.

## Units
- `BookTextSearch` (pure Dart): page text and query in, matches (snippet, match range) out.
- `ReaderSearchViewModel`: query, status, results, scan progress, visible count. Page text comes from an injected loader function, so tests do not need `pdfrx`. Scans pages in order, updates results in batches, keeps loaded page text in memory for the life of the screen. "No text layer" means no page had any text.
- Widgets: a search field with a clear button (new, so the shared `LibrarySearchField` is untouched) and a result tile.
- Wiring: `AppRoutes.readerSearch`, a route in `app_router.dart`, `ReaderSearchArgs`, `_openSearch` in `reader_screen.dart`, and `onSearch` on `ReaderTopBar`.

## Tests (written, not run)
- `BookTextSearch`: case, spacing, several matches on a page, snippet edges.
- `ReaderSearchViewModel`: debounce, minimum length, cancelling a scan, no text layer, "Show more".
- Widget test of the results list with a fake loader.

## Out of scope and risks
- Out of scope: highlighting on the page, server search, guest reader search, Bangla/Bijoy fonts.
- Unmeasured: scan time on a large PDF (for example 300 pages or 50 MB). Results stream in, so the screen stays responsive, but the speed is not verified.
