# Reader feature: implementation plan

Status: **plan only. No code has been written or changed for the Reader.**
Written: 2026-10-28. Sources reviewed: the SRS (`Smart_Book_Reader_App_SRS_English.md`, sections 5, 6, 10, 11, 12), the prototype (`smart-book-reader-prototype.html`: Reader, Go to page, Pages, Search screens and their CSS), and the current project (Flutter app, `packages/smart_book_reader`, `supabase/*.sql`).

Standing rules for whoever implements this (from the project owner):
- No `setState`. Use `ViewModel` + `MutableState` / `CommandState` + `StateBuilder`.
- Do not run `flutter analyze` or `flutter test`. Tests are still written, and the final report must say they were not run.
- Follow Clean Architecture and the existing folder layout. Avoid unrelated changes.

---

## 1. Scope

### 1.1 What "Reader" means here
SRS Phase 1, section 5: **Reader and resume reading**. It covers opening a book from Home or Library, downloading and caching its PDF, showing it, remembering where the reader stopped, and the navigation tools around it.

**In scope**

| Area | Requirement IDs |
|---|---|
| Resume reading (page, position inside the page, zoom) | RES01 to RES11 |
| Reader features | RD01 to RD11 |
| File loading and cache | FILE01 to FILE05 |
| Reading mode (Swipe / Scroll) saved in `user_settings` | RD09 (and AUTH08, the Profile toggle) |
| Bookmarks (the ribbon icon and the Bookmarks tab) | RD08 |

**Screens in scope (from the prototype):** Reader (read mode), Go to page (sheet), Pages / Contents / Bookmarks screen, Search in book.

**Out of scope for this feature (later phases)**
- Annotation tools, the text-selection menu (Highlight, Underline, Strike, Note, Copy), Draw mode, the Marks and notes screen, sticky-note icons. These are Phase 2.
- Ask AI and chat. These are Phase 4.
- DOCX conversion and server-side processing (page text, covers, page counts). These are Phase 3 and 4.
- Explore items. The Reader must work for them later, but the entry points are not built.

The reader panel in the design shows Marks, Draw and Ask AI. See decision D1.

### 1.2 Requirement traceability

| ID | Requirement (short) | Where it is handled in this plan |
|---|---|---|
| RES01 | One `reading_progress` row per user and book: `last_page`, `page_offset`, `zoom`, `is_finished`, `updated_at` | Section 8 (table exists), 6.4 |
| RES02 | Save 2 s after a page, scroll or zoom change (debounce) | 6.4 `ProgressSaver` |
| RES03 | Save immediately when the app goes to background or the reader is left | 6.4, 4.3 |
| RES04 | Save by upsert, one row per book | 6.3 data source |
| RES05 | Load progress before the book opens; open at that page, position and zoom | 4.1 |
| RES06 | Snackbar "Back on page N" with "Start from page 1" and a close button | 5.1 |
| RES07 | No progress means open at page 1 | 4.1 |
| RES08 | Saved page above the page count opens at the last page | 6.2 use case |
| RES09 | Reaching the last page sets `is_finished = true` | 6.2 use case |
| RES10 | Across devices the latest save wins | 8.1 (plain upsert, no merge) |
| RES11 | If saving fails keep the position in memory and resend later | 6.4 |
| RD01 | Previous and next buttons, and swipe | 5.1 |
| RD02 | Pinch, double-tap, and a zoom button cycling 100, 125, 150 % | 5.1 |
| RD03 | Tap the page indicator to open the Go to page sheet | 5.2 |
| RD04 | Page slider in the bottom panel | 5.1 |
| RD05 | Pages screen: Pages (thumbnails), Contents, Bookmarks | 5.3 |
| RD06 | Contents from the PDF outline, current section marked | 5.3 |
| RD07 | Search with match count, results list, "Show more" | 5.4 |
| RD08 | Bookmark per book and per user | 5.1, 5.3, 8.2 |
| RD09 | Swipe or Scroll, saved in `user_settings` | 6.1, 8.3 |
| RD10 | One tap hides or shows all bars | 5.1 |
| RD11 | Keep the screen on while reading | 6.5 |
| FILE01 | First open downloads through a short-lived signed URL, with progress | 4.2 |
| FILE02 | Store in the cache folder under `book_id`; later opens use it | 4.2 |
| FILE03 | If the cache was cleared, download again | 4.2 |
| FILE04 | Check access on every open; delete the cache if access is lost | 4.2, 4.4 |
| FILE05 | The cache holds only PDF files | 6.5 |
| NFR | Cached book opens instantly, smooth paging and zoom, debounced saves | 9, 10 |

---

## 2. Current state of the project (what exists, what is missing)

**Exists and can be reused**
- `public.books` with `file_path` (generated as `{owner_id}/{book_id}.pdf`), `status`, `visibility`, `page_count`, `file_size`; RLS lets a reader see their own rows and every public row.
- Private `books` Storage bucket (50 MB, PDF only). The select policy already lets the owner, an admin, or anyone (for public + ready books) read the file, so signed URLs for classics and own books work without new policy.
- `public.reading_progress` (`supabase/reading_progress.sql`): primary key `(user_id, book_id)`, `last_page`, `total_pages`, `page_offset`, `zoom`, `is_finished`, `updated_at` (kept honest by a trigger), RLS with the "can the reader see this book" check, `on delete cascade` from books.
- Home and Library already read progress (`BookRemoteDataSourceImpl._withProgress`) and show "Page N of M", a bar, "Finished", "Continue / Start reading / Read again". So the moment the Reader writes progress, Home and Library light up with no extra work.
- `BookItem` / `BookEntity` carry `id`, `currentPage`, `pageCount`, `isFinished`, `lastReadAt`.
- Patterns to copy: `Result` + use cases, data source `_guard` error mapping, `ViewModel` + `CommandState`, `ScreenState`, `BottomSheet` / dialog widgets, `StatusBadge`, `BookCover`, `ProgressBar`, `ArcSpinner`, `SoftButton`, `LoadFailedView`.
- Route helper `ScreenBuilder` and `ViewModelRouteObserver` (already attached to `appRouter`), plus `SharedViewModelStore` / `createSharedViewModel` in `packages/smart_book_reader` for sharing one view model between routes.
- `FilePickerService` and `BookUploadService` as examples of core services behind DI.

**Missing**
- **No PDF rendering library** (SRS names `pdfrx`).
- No HTTP download with progress, no cache-directory access (`path_provider`), no wakelock.
- Tapping a book on Home (`FeaturedBookCard`, `BookGridItem` `onTap`) or Library does nothing yet.
- No `bookmarks` table and no `user_settings` table.
- The Profile Swipe / Scroll toggle is UI only: `ProfileViewModel.readingMode` is a `MutableState<ReadingMode>` that is not saved anywhere. The `ReadingMode` enum lives inside `profile_view_model.dart`.
- `books.page_count` is always null today (no server processing yet), and readers cannot write it (the guard trigger blocks it).
- No reader routes, no reader-specific icons (bookmark, grid, note, pen, zoom, spark, x), no reader colours or text styles.

---

## 3. Decisions and open questions

### 3.1 Decisions taken (defaults, change if you disagree)

| # | Decision | Why |
|---|---|---|
| D1 | The panel shows **Pages**, **Zoom** working; **Marks**, **Draw**, **Ask AI** are shown **disabled** (tap gives a "coming soon" message). | Keeps the design intact and avoids a second panel redesign in Phase 2 and 4. |
| D2 | Use **`pdfrx`** for rendering, text search, outline and thumbnails. | Named in the SRS; PDFium based. Exact API must be confirmed in the spike (section 11, step 0). |
| D3 | Wrap pdfrx behind a small core service (`ReaderDocumentService`) for **open file, page count, outline, text search, page thumbnails**. The viewer widget itself is used directly in the screen. | Keeps the plugin out of the domain and lets view models be unit tested with a fake. |
| D4 | Download with the **`http`** package (streamed, progress computed from `content-length`), written to a `.part` file, renamed when complete. | `http` is already in the dependency graph through Supabase. No extra heavy package. |
| D5 | Page state (current page, zoom, offset) lives in **its own `MutableState`s**, separate from loading state. | Page turns must not rebuild the whole viewer. |
| D6 | Pages and Search are **pushed routes that return a page number** (`context.pop(page)`), sharing one **reader session view model** through `SharedViewModelStore`. | They need the same open document, bookmarks and outline. |
| D7 | `is_finished` stays `true` once set. "Read again" starts at page 1 but does not clear it. | The SRS only defines setting it. Library keeps showing "Finished". |
| D8 | Reading mode is read **when the book opens**. | Changing it needs the Profile tab, which cannot be open at the same time. |
| D9 | Reader is **portrait only** (the app already locks orientation in `main.dart`). | Matches the design. |
| D10 | `total_pages` is written into `reading_progress` on every save. `books.page_count` is not written by the app in this phase. | Readers cannot write `page_count`. `total_pages` is enough for "Page N of M". |
| D11 | Bookmark label defaults to the current section title from the outline, else "Page N". | Matches the prototype's Bookmarks tab. |

### 3.2 Questions for you before implementation starts

1. **Offline behaviour** (SRS conflict): the NFR says a cached book opens instantly without internet, but RES05 / FILE04 say progress and access are checked on every open. Proposed default: with no internet and a cached file, open at **page 1** with a small "You're offline" notice and keep saves in memory. OK?
2. **D7**: should restarting a finished book clear `is_finished`? Default: no.
3. **`reader_count`** (Explore "Most read"): increment it with a database trigger when a reader's first progress row is created? Default: **leave it for the Explore phase**.
4. **Page count write-back**: add an owner-only database function so the first open stores the real page count in `books.page_count`? Default: no (D10).
5. **Auto-hide** the "Back on page N" snackbar after about 6 seconds, or keep it until dismissed as the prototype does? Default: auto-hide after 6 s, still dismissible.
6. **Bookmark removal**: the design has no delete control in the Bookmarks tab. Default: long-press (or swipe) a row to remove it, plus the ribbon toggle in the reader.

---

## 4. Behaviour in detail

### 4.1 Opening a book
Entry points: Home featured card and grid, Library grid (not for books still preparing, HOME05). Route: `/reader/:bookId`.

1. The screen shows a loading state at once (cover, spinner) and asks the view model to **open** the book.
2. **Access check** (FILE04): read the `books` row for this id. No row, not ready, or an error means "This book isn't available" and any cached file for it is deleted.
3. **Progress**: read this reader's `reading_progress` row (RES05). None means page 1, offset 0, zoom 1.0 (RES07).
4. **File**: ensure the PDF is on the device (4.2).
5. **Open** the PDF through `ReaderDocumentService`. Read the page count. Clamp the saved page into `1..pageCount` (RES08).
6. **Show** the viewer at the saved page, offset and zoom. If the saved page is above 1, show the resume snackbar (RES06).
7. Load the reader's **bookmarks** for the book in one request (kept in the session view model).
8. Read the reader's **reading mode** (D8) before building the viewer, so the first frame uses the right layout.

Steps 2, 3, 7, 8 are independent requests and run in parallel; only 4 and 5 are sequential.

### 4.2 File download and cache (FILE01 to FILE05)
- Cache path: `<app cache dir>/books/<book_id>.pdf`. Nothing else is stored there (FILE05).
- A cache hit needs the file to exist and be non-empty. If the `books.file_size` is known and differs, treat the file as damaged and download again.
- Download: ask Storage for a **signed URL** (about 5 minutes; storage policies decide who may), stream it to `<book_id>.pdf.part`, report `received / total`, rename to `.pdf` only when complete. A cancelled or failed download deletes the `.part` file.
- The loading screen shows a ring or bar with a percent and the file size, and a Cancel / Back button.
- If the cache folder was cleared by the system, the next open simply downloads again (FILE03).
- Errors: no connection, server problem, signed URL refused (no access), disk full, corrupted download. Each has a clear message and a Try again button.
- Retry reuses nothing from a failed `.part` (no resume of partial downloads in this phase).

### 4.3 Saving progress (RES01 to RES04, RES11)
What is saved: `last_page`, `page_offset` (0..1 inside the page), `zoom`, `total_pages`, `is_finished`.

- A `ProgressSaver` (plain Dart class owned by the reader view model) keeps the **latest** position and a 2 s debounce timer. Every page, scroll or zoom change replaces the pending position and restarts the timer, so quick page flipping sends only the last one (RES02).
- **Immediate save** when the app goes to the background (lifecycle `paused` / `inactive` / `hidden`) and when the reader is left (back button, system back, route pop) (RES03). `dispose` cannot await, so the flush is started in `PopScope` / the back handler and from the lifecycle observer; `dispose` fires a last best-effort flush.
- Save is one **upsert** on `(user_id, book_id)` (RES04). The row is set to the latest values every time, so the most recent save wins across devices (RES10).
- **Failure** (RES11): keep the failed position in memory as "pending". Retry on the next change, when the app resumes, and on a timer with backoff (5 s, 15 s, 30 s, then every 30 s) while the reader is open. No new connectivity package needed. If the app is fully closed while offline, that position is lost (accepted by the SRS).
- Skip saving when nothing changed since the last successful save.
- **Finished** (RES09): when the current page equals the page count, `is_finished = true` is sent with that save.
- "Start from page 1" in the snackbar jumps the viewer to page 1; the normal save then stores page 1.

### 4.4 Access lost while a book is cached (FILE04)
Checked at every open (4.1 step 2). If the book was deleted or stopped being public, delete the cached file and show "This book isn't available any more". While already reading, nothing is re-checked (no polling).

### 4.5 Navigation and tools
- **Previous / Next buttons and swipe** (RD01). In Swipe mode a swipe flips one page; in Scroll mode pages scroll vertically.
- **Page slider** (RD04): dragging moves a "preview" page number; the page actually changes on release.
- **Page pill** (RD03): "30 / 70", tap opens the Go to page sheet.
- **Zoom** (RD02): pinch and double-tap inside the viewer; the Zoom button cycles 100 %, 125 %, 150 % and back. Zoom 1.0 means "fit to width". The button label always shows the current zoom rounded to those steps (or the actual percent after a pinch).
- **Fullscreen** (RD10): a single tap on the page hides or shows the top bar and the bottom panel, and the system status bar (immersive mode).
- **Bookmark** (RD08): ribbon in the top bar toggles a bookmark on the current page. Optimistic UI; a failure reverts it and shows a message.
- **Search** icon opens the Search screen; **Pages** opens the Pages screen.

---

## 5. UI specification (from the prototype)

All values below come from the prototype CSS. Use the existing tokens (`screenBackground`, `brandPrimary`, `brandSoft`, `inkPrimary` and so on); new ones are listed in 5.6.

### 5.1 Reader screen
- Page background `#E7EDEE`.
- **Top bar** (padding 0 16 10): back circle button (40 px, same as other screens), centred title (14.5 px, weight 600, one line) with a 12 px subtitle (current section from the outline, hidden if the PDF has none), then two circle buttons: **Search** and **Bookmark**. The bookmark button shows an active state when the page is bookmarked.
- **Stage**: the PDF page(s) on a paper-coloured card (`#FFFDF8`), 8 px radius, soft shadow, 16 px side padding and 12 px bottom padding. The page number is also shown small at the bottom of the card in the prototype; with a real PDF the number comes from the panel, so the in-page number is optional.
- **Bottom panel**: white card, 26 px radius, margin 12 / 18, padding 12 12 10, soft shadow.
  - Nav row: previous (34 px circle, `#EAF3F3`), slider (5 px track, brand-gradient fill, 18 px white thumb with a 3 px primary border), page pill (13 px, weight 600, `brandSoft` background, "30 / 70"), next.
  - Tools row (space between): **Pages**, **Marks**, **Draw**, **Zoom 100%** as icon + 11.5 px label, 50 px wide; then the **Ask AI** gradient pill (40 px tall). Marks, Draw, Ask AI are disabled in this phase (D1).
- **Resume snackbar**: dark (`inkPrimary`) rounded bar (16 px radius) 24 px from the sides and bottom, text "Back on page 30", a mint "Start from page 1" action and a close (x) button. Shown over the stage above the panel.
- **Fullscreen**: top bar and panel fade and slide out; the page uses the whole screen.
- **Loading state**: cover of the book (or a spinner), "Opening your book" and, while downloading, a progress ring with a percentage and the downloaded size; Cancel returns to the previous screen.
- **Error states**: use `LoadFailedView` style: a title, a clear message, **Try again**, and **Back**. Variants: no internet, not available, download failed, cannot open this PDF (damaged or password protected).
- **Empty / no text layer**: Search shows "This book has no searchable text" (see 5.4).

### 5.2 Go to page (bottom sheet)
Grab handle, centred title "Go to page", a big number box (104 x 66, `brandSoft` background, 34 px weight 700, centred, numeric keyboard) with "of 70" beside it, a slider with "1" and "70" labels underneath, and a primary **Go to page** button. The box and the slider stay in sync. Out-of-range input is clamped to `1..pageCount`; an empty box disables the button. The sheet closes and the viewer jumps.

### 5.3 Pages screen (pushed, returns a page number)
- App bar: back, title "Pages", subtitle = book title.
- Segmented control (white, 18 px radius, three equal tabs): **Pages**, **Contents**, **Bookmarks**; selected tab is primary with white text.
- **Pages tab**: three-column thumbnail grid (gap 18 / 14). Each thumbnail is a page image with its number under it; the current page has a 3 px primary outline; a bookmarked page shows a small ribbon. Thumbnails render **lazily** only for visible cells and are kept in an in-memory LRU cache (no disk, no database).
- **Contents tab**: rows with the section title and page number, nested sections indented, the current section shown in a white card with primary text. If the PDF has no outline: a short empty message ("This book has no table of contents").
- **Bookmarks tab**: rows with a ribbon icon, the label (D11) and "Page N" on the right; footer hint "Tap the bookmark icon in the reader to save a page." Empty state when there are none. Removal by long-press or swipe (open question 6).
- Tapping a thumbnail, section or bookmark pops with that page number.

### 5.4 Search in book (pushed, returns a page number)
- Top: back circle button and a search field (white, 18 px radius) with a clear (x) button; no title.
- Under it: "9 matches on 7 pages" (13.5 px, secondary colour).
- Results: white cards with "Page N" (12 px, primary, weight 600) and a snippet in which the matched word is highlighted. The prototype shows 6 results and a soft button "Show 3 more"; use a page size of 20 results and "Show N more".
- Behaviour: search runs on the PDF text layer. Start after 2 or more characters, with a 300 ms debounce, and cancel the previous search when the text changes. Show a progress indicator while a long book is being scanned (results appear as they are found). Tapping a result closes the screen and goes to the page; the match is highlighted in the viewer if the plugin supports it (spike).
- A PDF with no text layer (scanned) shows "This book has no searchable text." (SRS 6.5 / AI11).

### 5.5 Home and Library changes
- `FeaturedBookCard` and `BookGridItem` get a real `onTap` that opens the Reader (disabled for books still preparing, as now).
- On returning from the Reader, Home and Library already reload when their tab is shown. A reload on pop from the Reader is added where the list is on screen, so "Page N of M" is fresh.

### 5.6 New design tokens and icons
- Colours: `readerBackground #E7EDEE`, `paper #FFFDF8`, `sliderTrack #E1ECEE` (same value as the existing progress track), snackbar uses `inkPrimary`, mint action `#8FE3CC`.
- Text styles: reader title 14.5 / 600, subtitle 12, panel tool label 11.5, page pill 13 / 600, search snippet 13.5, jump number 34 / 700.
- Icons to add to `StrokeIcons`: `bookmark`, `grid`, `note`, `pen`, `zoom`, `spark`, `x`, and a chevron-right exists already. (`note`, `pen`, `spark` are for the disabled tools.)
- Literata (the prototype's page font) is **not needed**: pages are rendered from the PDF itself.

---

## 6. Architecture

Layers follow the existing project: `presentation` -> `domain` <- `data`, plus `core` services. Dependency injection through `get_it` initializers (Core, DataSource, Repository, UseCase).

### 6.1 Domain
**Entities**
- `ReaderBook`: `id`, `title`, `pageCount?`, `fileSizeBytes?`, `filePath` (storage path), `isClassic`, `visibility`, `status`.
- `ReadingProgress`: `bookId`, `lastPage`, `totalPages?`, `pageOffset`, `zoom`, `isFinished`, `updatedAt?`.
- `Bookmark`: `id`, `bookId`, `page`, `label`, `createdAt`.
- `ReadingMode` (`swipe`, `scroll`): move the existing presentation enum to the domain; Profile and Reader both use it.
- `BookDownloadProgress`: `receivedBytes`, `totalBytes?`, plus a `done` flag carrying the local file path.
- `ReaderFailure` (in `core/exceptions`, like `BookFailure`): `notSignedIn`, `notAvailable`, `network`, `serverError`, `downloadFailed`, `diskFull`, `invalidPdf`, `unknown`, with a message mapper in `utils`.

**Repositories (interfaces)**
- `ReaderRepository`: `getReadableBook(id)`, `getProgress(bookId)`, `saveProgress(ReadingProgress)`.
- `BookFileRepository`: `ensureLocalFile(book) -> Stream<BookDownloadProgress>`, `deleteLocalFile(bookId)`.
- `BookmarkRepository`: `getBookmarks(bookId)`, `addBookmark(bookId, page, label)`, `removeBookmark(id)`.
- `UserSettingsRepository`: `getReadingMode()`, `setReadingMode(mode)`.

**Use cases**
- `OpenBookUseCase`: runs 4.1 steps 2 and 3 in parallel and returns book + progress, or a failure (deleting the cached file when access is lost).
- `PrepareBookFileUseCase`: wraps `ensureLocalFile`, exposes progress.
- `SaveReadingProgressUseCase`: clamps page to `1..total`, keeps offset in `0..1`, sets `isFinished` when the page is the last page (RES08, RES09), then saves.
- `GetBookmarksUseCase`, `ToggleBookmarkUseCase` (adds or removes for a page), `RemoveBookmarkUseCase`.
- `GetReadingModeUseCase`, `SetReadingModeUseCase`.

### 6.2 Data
- `ReaderRemoteDataSource(+Impl)`: select one `books` row by id; select `reading_progress` by book (own row, enforced by RLS); **upsert** progress with `onConflict: 'user_id,book_id'`.
- `BookFileRemoteDataSource(+Impl)`: `createSignedUrl(path, 300)` from the `books` bucket.
- `BookmarkRemoteDataSource(+Impl)`: select by book ordered by page; insert; delete.
- `UserSettingsRemoteDataSource(+Impl)`: select, upsert `reading_mode`.
- Each uses the same `_guard` pattern for error mapping (`PostgrestException`, `StorageException`, `SocketException`, connection text matching).
- Repository implementations wrap data source calls in `Result`.

### 6.3 Core services (behind DI)
- `BookCacheService`: cache directory lookup (`path_provider`), path for a book, exists / size / delete, write temp file and rename. Only PDFs (FILE05).
- `BookDownloadService`: streamed HTTP download with progress and cancel.
- `ReaderDocumentService` (D3): open a local PDF, page count, outline tree, text search stream with snippets, thumbnail rendering with an in-memory LRU, close.
- `ScreenAwakeService`: wraps `wakelock_plus` (RD11); enable on reader open, disable on leave and when the app pauses.
- `ReaderSystemUiService` (or an extension): immersive mode on / off for fullscreen (RD10).

### 6.4 Presentation
**Module** `modules/reader/` (names mirror existing modules):
```
reader/
  reader_screen.dart            viewer + bars; owns the PdfViewerController
  pages_screen.dart             tabs: thumbnails, contents, bookmarks
  search_screen.dart
  model/
    reader_open_state.dart      loading / downloading(progress) / ready / failed
    outline_item.dart
    search_hit.dart
  view_model/
    reader_session_view_model.dart   shared across Reader, Pages, Search
    reader_view_model.dart           page, zoom, fullscreen, snackbar, panel
    progress_saver.dart              debounce + pending retry (plain class)
    pages_view_model.dart
    search_view_model.dart
    go_to_page_view_model.dart
  widget/
    reader_top_bar.dart
    reader_panel.dart
    resume_snackbar.dart
    go_to_page_sheet.dart
    reader_loading_view.dart
    thumbnail_grid.dart
    outline_list.dart
    bookmark_list.dart
    search_result_tile.dart
```
**State (no `setState`)**
- `ReaderSessionViewModel` (shared via `SharedViewModelStore`, disposed by `ViewModelRouteObserver` when the reader route pops): holds `openState` (a `CommandState`-style state), the `ReaderBook`, page count, outline, bookmarks, reading mode, and the document handle. Pages and Search read it.
- `ReaderViewModel` (per Reader screen): `currentPage`, `zoom`, `pageOffset`, `isFullscreen`, `showResumeSnackbar`, `isBookmarked` (derived from the session's bookmarks), `sliderPreviewPage`. Each is its own `MutableState`, so only the widgets that show them rebuild (D5).
- `ProgressSaver`: described in 4.3. It is a plain class with an injectable clock / timer so it can be tested with fake time.
- Lifecycle: `WidgetsBindingObserver` is registered by the screen state (not a `setState` use) to call the flush on pause and the wakelock off / on.
- Back handling: `PopScope` calls flush before popping.

**Routes** (`AppRoutes`, `app_router.dart`)
- `reader` `/reader/:bookId` (path parameter `bookId`).
- `readerPages` `/reader/:bookId/pages`, `readerSearch` `/reader/:bookId/search`, both returning `int?` (the chosen page).
- No change to the shell or tab structure. The Reader is pushed over it, so the floating bottom bar is not shown (as for Add a book).

**Existing files that change**
- `home/widget/featured_book_card.dart`, `home/widget/book_grid_item.dart` callers (`home_screen.dart`, `library_screen.dart`): pass `onTap` that pushes the reader route.
- `profile/view_model/profile_view_model.dart`: `readingMode` uses the domain enum, loads from `user_settings` on open and saves on change (with an error message if it fails); the toggle widget stays.
- `core_initializer.dart`, `data_source_initializer.dart`, `repository_initializer.dart`, `use_case_initializer.dart`: register the new services, data sources, repositories, use cases.
- `app_routes.dart`, `app_router.dart`: new routes.
- `stroke_icon.dart`, `colors.dart`, `text_styles.dart`: tokens listed in 5.6.
- `test/helpers/fake_auth_repository.dart` (`setUpDiWithFakeAuth`): register fakes for the new repositories and services, so existing shell tests do not reach Supabase.

### 6.5 Data flow (open + save)
```
HomeScreen / LibraryScreen
   | tap
   v
ReaderScreen ---------------------> ReaderSessionViewModel.open()
                                       | OpenBookUseCase ----> ReaderRepository (books row, progress)
                                       | PrepareBookFileUseCase -> BookFileRepository
                                       |      BookCacheService / BookDownloadService (+ signed URL)
                                       | ReaderDocumentService.open(path)  -> pageCount, outline
                                       v
PdfViewer shows page/offset/zoom <-- ReaderViewModel (MutableStates)
   | page / zoom / scroll events
   v
ProgressSaver (2 s debounce, flush on pause/leave, retry pending)
   v
SaveReadingProgressUseCase -> ReaderRepository.upsert(reading_progress)
```

---

## 7. Packages and platform configuration

| Package | Use | Notes |
|---|---|---|
| `pdfrx` | render, search, outline, thumbnails | Confirm version and platform requirements in the spike (Android min SDK, iOS deployment target is 13.0 today, build needs to fetch PDFium binaries). |
| `path_provider` | cache folder | No permissions. |
| `wakelock_plus` | keep screen on | No extra permissions needed by the app itself. |
| `http` | streamed download | Already a transitive dependency; add it explicitly. |

- Android: `INTERNET` is already declared. No storage permission needed (cache dir is private).
- iOS: no new Info.plist keys expected.
- No local database package may be added (SRS 2.3).

---

## 8. Database and storage changes

Nothing changes for `books` or the storage bucket policies in this phase.

### 8.1 Already in place
- `reading_progress` table, trigger and RLS (`supabase/reading_progress.sql`). The Reader only needs it **run in the project**. If it was not run yet, run it first.
- `books_files_select` Storage policy covers signed URLs for own books, public ready books and admin.
- Upsert needs both insert and update policies on `reading_progress`: both exist.

### 8.2 New: `bookmarks` (needed for RD08)
Draft (to be turned into `supabase/bookmarks.sql` at implementation):
```sql
create table if not exists public.bookmarks (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null references auth.users (id) on delete cascade,
  book_id    uuid not null references public.books (id) on delete cascade,
  page       integer not null check (page >= 1),
  label      text check (label is null or char_length(label) <= 200),
  created_at timestamptz not null default now(),
  unique (user_id, book_id, page)
);
create index if not exists bookmarks_user_book_idx
  on public.bookmarks (user_id, book_id, page);

alter table public.bookmarks enable row level security;
-- select / delete: user_id = auth.uid()
-- insert: user_id = auth.uid() and the book is readable by the user
--         (exists (select 1 from public.books b where b.id = book_id))
-- no update policy needed (label is set when created)
```
One bookmark per page, separate per user and per book (RD08). Deleting the book or the account removes them (cascade).

### 8.3 New: `user_settings` (needed for RD09)
```sql
create table if not exists public.user_settings (
  user_id      uuid primary key references auth.users (id) on delete cascade,
  reading_mode text not null default 'swipe'
                 check (reading_mode in ('swipe', 'scroll')),
  updated_at   timestamptz not null default now()
);
alter table public.user_settings enable row level security;
-- select / insert / update: user_id = auth.uid()   (own row only)
```
A missing row means the default (Swipe). The app upserts when the reader changes the toggle in Profile.

### 8.4 Optional, deferred (see open questions 3 and 4)
- Trigger on `reading_progress` insert that increments `books.reader_count` for books owned by someone else (security definer, passes the existing guard trigger because it runs as the function owner). Needed when Explore shows reader counts.
- Owner-only function `set_book_page_count(book_id, count)` that sets `page_count` only if null. Not needed while `total_pages` is stored in `reading_progress`.

### 8.5 What to run in Supabase (at implementation)
1. `supabase/reading_progress.sql` (if not already run).
2. New `supabase/bookmarks.sql`.
3. New `supabase/user_settings.sql`.
Each file will be idempotent and explain itself, like the existing ones. The final implementation report will say exactly which to run.

---

## 9. Performance and quality requirements
- Cached book opens with no network wait for the file itself.
- Page turns, pinch zoom and scroll must not rebuild unrelated widgets (D5). Panels use small `StateBuilder`s.
- Thumbnails and search are lazy and cancellable; no work for off-screen cells.
- Memory: render only pages near the viewport; large PDFs (hundreds of pages, 50 MB) must not hold every page bitmap.
- Saving is debounced and skipped when unchanged.
- Reduced-motion setting is respected for the panel and snackbar transitions (SRS motion requirement).
- Accessibility: semantic labels on icon buttons, the slider has a label and value, touch targets at least 40 px.

---

## 10. Testing plan (tests are written but **not run by the assistant**)
Unit tests (fakes for repositories and services, `fake_async` for time):
- `SaveReadingProgressUseCase`: page above the total opens at the last page; last page sets finished; offset clamped.
- `OpenBookUseCase`: no progress -> page 1; book not available -> failure and cached file deleted.
- `ProgressSaver`: only the last position is sent after rapid changes; flush sends immediately; failure keeps pending and retries; no send when unchanged.
- `ReaderViewModel`: page / zoom state changes; zoom button cycles 100, 125, 150; fullscreen toggle; resume snackbar shown only when the saved page is above 1; "Start from page 1".
- `ReaderSessionViewModel`: open state sequence (loading, downloading, ready, failed); bookmarks toggle (optimistic, revert on failure).
- `BookCacheService` logic that does not touch the plugin (path building, `.part` handling) behind a small interface.
- `GoToPageViewModel`: clamping, sync between box and slider.
- `SearchViewModel`: debounce, minimum length, paging with "Show more", no-text-layer message.
- `ProfileViewModel`: reading mode loads and saves.
Widget tests (with a fake `ReaderDocumentService`): the reader panel, the Go to page sheet, the Pages tabs, the Search results list. The existing shell tests keep passing because `setUpDiWithFakeAuth` registers the fakes.

---

## 11. Implementation order

Work in small steps; each step ends in something that compiles and can be checked by hand on a device.

0. **Spike (small, throwaway, in a scratch screen):** with the chosen `pdfrx` version confirm: open from a file path; horizontal one-page paging with zoom; reading and applying page + offset + zoom; page and zoom change callbacks; outline; text search with snippets and match highlighting; thumbnail rendering speed on a 300-page PDF; memory on a 50 MB PDF; Android and iOS build settings. **Output:** a short note appended to this file with the verified API and any plan changes. Nothing from the spike is kept unless it is cleaned up.
1. **Database:** `bookmarks.sql` and `user_settings.sql` drafted and reviewed; confirm `reading_progress.sql` has been run.
2. **Foundations:** packages, core services (`BookCacheService`, `BookDownloadService`, `ScreenAwakeService`, `ReaderDocumentService` wrapper), `ReaderFailure` and messages, tokens and icons.
3. **Domain + data:** entities, repositories, use cases, data sources, DI registration, test helper fakes.
4. **Open flow:** reader route, loading and download UI, error states, open at saved page / offset / zoom, no panel yet beyond Back. **Check:** a book opens from Home and Library, a second open uses the cache.
5. **Reader chrome:** top bar, bottom panel (prev, next, slider, page pill, Zoom, Pages disabled until step 7), fullscreen, resume snackbar, wakelock.
6. **Progress saving:** `ProgressSaver`, lifecycle and back flush, retry, finished flag. **Check:** Home and Library show "Page N of M" and "Finished" after reading.
7. **Go to page sheet, Pages screen** (thumbnails, contents, bookmarks tab) **and bookmark toggle**.
8. **Search screen.**
9. **Reading mode:** persist in Profile, apply in the reader.
10. **Polish and hardening:** offline path, access-lost path, big-PDF memory, accessibility, reduced motion, final regression pass over existing screens.

---

## 12. Risks and mitigations

| Risk | Impact | Mitigation |
|---|---|---|
| pdfrx cannot do one-page horizontal paging with zoom, or restoring an in-page offset and zoom | Resume and Swipe mode do not match the spec | Spike first (step 0); custom page layout function or a paging wrapper; fall back to page-level resume (offset ignored) and tell the owner. |
| Search snippets are not available from the plugin | RD07 results cannot show context | Extract the page text and cut the snippet around the match ourselves; spike confirms cost. |
| Thumbnails on very long books are slow or memory heavy | Pages tab janks | Lazy grid, small render size, LRU cache limit, cancel off-screen renders. |
| Large downloads fail on mobile networks | Book cannot open | Clear errors, Try again, `.part` file cleanup; resumable download is a later improvement. |
| Offline conflict in the SRS (NFR vs RES05 / FILE04) | Behaviour surprises users | Open question 1; default documented in 3.2. |
| Scanned or password-protected PDFs | Blank page or crash | Detect on open; "cannot open this PDF" state; search shows the no-text message. |
| Saving on `dispose` is not reliable | Lost last position | Flush from `PopScope`, lifecycle and the back handler; `dispose` is only a last attempt. |
| Page count is unknown to the rest of the app until a book is opened | Library shows no "of M" for unopened books | Accepted (D10); server processing in Phase 3 / 4 fills `books.page_count`. |
| Many writes to `reading_progress` | Load and cost | 2 s debounce, skip unchanged, one upsert per save. |

---

## 13. Definition of done
- A reader can open any of their own ready books, and later the admin's classics, from Home and Library. First open downloads with progress; later opens use the cache.
- The book reopens at the saved page, position and zoom; the snackbar appears when resuming past page 1.
- Progress is saved by the rules in 4.3, survives leaving and backgrounding, retries after failures, and Home and Library show it.
- Go to page, page slider, previous / next, zoom (pinch, double-tap, button), fullscreen, keep-screen-on all work.
- Pages screen (thumbnails, contents, bookmarks) and Search work and return the chosen page.
- Bookmarks are saved per user and per book.
- Swipe / Scroll is saved in `user_settings` and applied.
- Errors are clear and recoverable; no crash on missing, deleted, damaged or protected files.
- The SQL files are provided, with exact steps for what to run in Supabase.
- Tests are added for the logic in section 10 and the final report states they were not run.
- No unrelated code was modified.

---

## 14. Appendix: spike results
_To be filled in after step 0._
