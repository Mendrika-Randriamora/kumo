# AGENTS.md

Tiny PySide6/Qt Quick desktop web browser. Python hosts the app; all UI and browser behavior live in QML.

## Run

```sh
python -m venv .venv
.venv/bin/pip install -r requirements.txt
.venv/bin/python main.py
```

- Needs PySide6 >= 6.7 with QtWebEngine (Qt 6 QML imports have no version numbers).
- No test suite, linter, or build step; verify changes by launching the app (requires a graphical display).
- `main.py` sets `QT_QUICK_CONTROLS_STYLE=Basic` and calls `QtWebEngineQuick.initialize()` before creating `QGuiApplication` — keep that order, it is required by QtWebEngine.
- All paths are resolved from `Path(__file__).parent`, so the app can be launched from any cwd.

## Structure & wiring

- `main.py`: loads `bookmarks.json` (legacy array or `{bookmarks, folders, personal}` object), exposes `bookmarks`/`folders`/`personal` as QML context properties, then loads `qml/Main.qml`. Also exposes `webTheme` (`WebThemeBridge`) which syncs `prefers-color-scheme` of each `WebEngineView` (attached/detached via `devToolsId`) with Kumo's dark mode through the DevTools protocol on a localhost remote-debugging port.
- `qml/Main.qml`: window, tab model (`ListModel`), one `BrowserTab` per tab via `Repeater`, `resolve()` (uses settings search engine), sidebar mouse-over logic, shortcuts, frameless window resize, app-level `pinned`/`showTabs` synced with settings.
- `qml/BrowserTab.qml`: wraps `WebEngineView` plus a `Loader` for internal `kumo://` pages; exposes `url`/`title`/`icon`/navigation methods. Main's `view` is a `BrowserTab`, not a raw `WebEngineView`.
- `qml/internal/kumoRouter.js`: maps `kumo://` URLs to internal QML pages (`kumo://settings` → `settings/SettingsPage.qml`, unknown → `internal/NotFoundPage.qml`). Internal page roots get a `browser` property.
- `qml/settings/`: `SettingsStore.qml` (persisted `QtCore.Settings`, only scalar properties — keep option lists/functions in `settingsCatalog.js` so they aren't saved), `settingsCatalog.js` (themes/search engines/nav sections), `SettingsPage.qml` (Chrome-style left nav + search + section loader), `sections/*.qml` (one page per nav section; import `".."` and inherit `SettingsSection`), and reusable `SettingsSection`/`SettingsRow`/`SettingsNavItem`/`SettingsChoice`/`SettingsToggle`/`SettingsText`.
- `qml/Sidebar.qml`: window/nav toolbar, address field, bookmark grid, Personal folders/links, tabs list and bottom tab dots. Expects `browser` property pointing at the root `Main.qml` item.
- `qml/SearchPalette.qml`: Ctrl+T/Ctrl+L command palette and Ctrl+T new-tab behavior. Expects `browser` property.
- `bookmarks.json`: `bookmarks` (grid tiles), `folders` (`{title, items}`), and `personal` entries, each item `{title, url, color}`. Icons are site favicons resolved from each URL (`Favicon` in `Sidebar.qml`, DuckDuckGo/Google fallback); `color` + first letter are only the loading/error fallback.

## Conventions / gotchas

- QML root properties (`dark`, `accent`, `bg`, `side`, `pop`, `hi`, `fg`, `dim`, `current`, `view`, `pinned`, `showTabs`, `tabs`, `settings`, and functions `newTab`, `closeTab`, `resolve`, `go`) are the shared API components rely on via their `browser` property. Renaming them breaks sibling QML files.
- `resolve(text)` turns scheme-less input into `https://` URLs, `localhost` into `http://`, and everything else into a search using the configured search engine. Keep this as the single place that normalizes navigation input.
- Create the shared web profile with `WebEngineProfilePrototype` (`instance()` called once in `Main.onCompleted`) and pass it to tabs — plain `WebEngineProfile` triggers Qt 6.9+ deprecation/storage warnings.
- UI strings/comments are in English; match that style for new user-visible text.
