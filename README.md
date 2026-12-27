# InkLeaf

InkLeaf is a Flutter app for reading PDFs. You upload a book, read it with
swipe or scroll page turning, mark it up, and ask an AI questions about it.

## What it does

- **Library and Home.** Upload a PDF (up to 50 MB), see recent books, resume
  where you stopped, rename, share or delete a book.
- **Reader.** Swipe (page curl) or scroll mode, zoom, go to page, search the
  book's text, bookmarks, a page grid and contents list.
- **Marks.** Highlight, underline and strike text; draw with pen, marker,
  shapes, text boxes and sticky notes; record voice notes pinned to a page.
- **Ask AI.** Chats saved per book, started from a page or a selected quote.
  Answers link back to pages.
- **Explore.** Free classics added by the admin, and readers' notes shared
  after review. Items can be reported.
- **Accounts.** Email sign up with a 6-digit code, password reset, delete
  account.
- **Admin.** Review share requests, handle reports, add classic books.

## Stack

- Flutter, Dart `>=3.2.6 <4.0.0`
- Supabase for auth, database and file storage
- `pdfrx` for PDF rendering and text search
- `go_router` for navigation, `get_it` for dependency injection
- `just_audio` and `record` for voice notes, `lottie` for animations

## Getting started

```bash
flutter pub get

# The app reads its Supabase settings from a .env file in the project root.
# Put only these two keys in it (the file is bundled into the app):
#   SUPABASE_URL=...
#   SUPABASE_ANON_KEY=...

flutter run
```

Never put a secret such as an AI key in `.env`: anyone can unzip the app and
read it. Secrets belong in the Supabase function secrets.

```bash
flutter analyze
flutter test                                       # app tests
cd packages/smart_book_reader && flutter test      # state package tests
```

Releasing for Android and iOS is covered in [docs/RELEASE.md](docs/RELEASE.md).

## Architecture

MVVM with Clean Architecture, on a small state package that wraps Flutter's
`ChangeNotifier` (no Bloc, Riverpod or Provider).

```
presentation  Screens -> StateBuilder -> ViewModel (MutableState, CommandState)
domain        UseCase -> Result<T> -> Repository (interface)
data          RepositoryImpl -> RemoteDataSource -> Supabase
```

Data flows down and events flow up. The UI never touches the data layer.

### Folder structure

```
lib/
  main.dart                  Env, Supabase, DI start-up
  l10n/                      English and Spanish strings
  app/
    app.dart                 MaterialApp.router
    core/                    Constants, exceptions, services (cache, upload,
                             covers, voice, file picker, incoming PDFs)
    data/                    Data sources and repository implementations
    di/                      get_it setup, one initializer per layer
    domain/                  Entities, repository contracts, use cases
    presentation/
      base/                  ScreenState (error and loading helpers)
      modules/               One folder per feature: screen, view_model, widget
      shared/                Reusable widgets
      styles/                Colours, text styles, theme, motion
    routes/                  go_router config and route names
    utils/                   Failure-to-message helpers, formatters
packages/smart_book_reader/  State, ViewModel, Result and UseCase primitives
test/                        App tests with fake repositories in test/helpers
docs/                        Release guide and feature specs
```

### Conventions

- **No `setState`.** State lives in a `ViewModel` (or, for purely visual state
  inside a widget, a `MutableState` field) and is read with `StateBuilder`,
  `MultiStateBuilder` or `CommandBuilder`. Use `ListenableBuilder` for focus
  nodes and text controllers.
- A screen extends `ScreenState` and creates its view model with
  `factoryViewModel(MyViewModel.new)`; it is disposed with the screen.
- Use cases return `Result<T>`. View models unwrap it and turn failures into
  messages with the helpers in `lib/app/utils`.
- Dependencies are registered in layer order: core, network, data sources,
  repositories, use cases (see `lib/app/di/initializer`).

### The state package

| Type | Purpose |
|------|---------|
| `MutableState<T>` | Observable value |
| `MutableListState`, `MutableMapState`, `MutableSetState` | Observable collections |
| `CommandState<T>` | An async action with loading, error and success |
| `PagingCommandState<T>` | Paged lists |
| `StreamState<T>` | State fed by a stream |
| `ViewModel` | Creates states and disposes them together |
| `Result<T>` | `Ok` or `Error`, so failures do not leak as exceptions |

## Design

The screens follow a clickable prototype (colours, fonts, copy and screen
flow). Fonts are Outfit, Literata and Caveat; the animations are Lottie files
in `assets/lottie`.

## Specs

- [In-book search](docs/superpowers/specs/2026-11-03-in-book-search-design.md)

## License

MIT, see [LICENSE](LICENSE).
