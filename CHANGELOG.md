# Changelog

All notable changes to JMora are documented here.

## [0.4.0] - 2026-12-05

### Added

- Windows and macOS platform targets, including desktop icons, window sizing, sandbox network access, and Windows `video_player` support.
- Adaptive navigation: a Dramora-style native bottom bar on phones and a Blogstream/Xiaohongshu-style side rail on web and desktop.
- Desktop discovery feed with horizontal editorial picks and a responsive masonry comic grid.
- Cover, detail, and adjacent manga-page prefetching; album and chapter responses use short-lived memory caches.

### Changed

- Comic, search, category, library, movie, and related grids now adapt from two columns on phones to multi-column desktop layouts.
- Page transitions, press feedback, hover states, and scroll physics are tuned for each form factor.
- Release packaging now targets Web, Android, Windows, macOS, and iOS from GitHub Actions.

## [0.3.0] - 2026-12-04

### Changed

- CI now builds a release-mode Android APK on every pull request and `main` push.
- Dependabot updates are grouped by ecosystem and guarded against dependency versions that require a newer Dart SDK than the pinned Flutter baseline.
- Dependency Graph is enabled for repository dependency review; release artifacts include build metadata and aggregate checksums.
- The Web build can use a Cloudflare CORS relay configured by `JM_WEB_RELAY_URL`.

### Fixed

- Web covers and manga pages now use a browser-native `<img>` surface, so image CDNs no longer need CORS headers.
- Web route probing validates and decrypts the `setting` payload before selecting a line, retries quickly, and pins the first working host.
- Browser requests no longer expose raw Dio/CORS errors to the user; route failures are shown as a concise retry message.
- Release workflow now reads the documented `ANDROID_STORE_PASSWORD` secret and fails clearly when only part of the signing configuration is present.

### Added

- Remote GitHub announcement feed with local cache, unread state, today snooze and acknowledgement.
- In-app update check against GitHub Releases with release notes and platform download links.
- Movie/video discovery, detail pages and a custom video player surface with web HLS support.
- Immersive manga reader with vertical/paged modes, progress, fit-width/fit-height, zoom and reader settings.

## [0.2.0] - 2026-12-04

### Added

- Search sorting by latest, views, likes and score; time filters for today, week, month and all time.
- Long-press removal from the favorites shelf.
- Local reading position restore and remote watch-history recording.
- In-app notification center with unread count.
- Android release signing through `android/key.properties` and GitHub Secrets.
- GitHub Actions CI, Pages deployment, tagged releases, dependency review and Dependabot.
- Issue templates, PR template, CODEOWNERS, security and contributor policies.
- Model and crypto tests.

### Changed

- Detail-page favorite button now toggles add/remove using the server response type.
- Version metadata is centralized in `JmAppMetadata` and bumped to `0.2.0+2`.
- README now documents architecture, build/release flow, repository setup and security boundaries.

### Fixed

- Reader fallback now treats an empty APP image list as a failed route instead of a successful empty chapter.
- Route probing uses the selected setting timestamp for response decryption.
- CI test execution avoids proxy environment interfering with the local Flutter test websocket.

## [0.1.0] - 2026-12-04

### Added

- Initial Flutter Android/iOS/Web client.
- APP route manifest decryption and automatic route probing.
- Login, browsing, search, categories, detail, reader, favorites, watch history and daily check-in UI.
- AES response decryption and JM image slice reconstruction.
