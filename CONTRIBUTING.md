# Contributing

## Workflow

1. Fork or branch from `main`; use a `codex/` prefix for agent-authored branches.
2. Keep changes focused and do not rewrite unrelated generated or reference files.
3. Preserve the existing API boundary: APP JSON endpoints are preferred over webpage scraping.
4. Add a test for parsers, crypto, persistence or state transitions when practical.
5. Run the checks below before opening a pull request.

```bash
flutter pub get
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
flutter build web --release
```

Android changes additionally require:

```bash
flutter build apk --release
```

## Network and secrets

- Do not commit credentials, test accounts, cookies, JWT values or proxy passwords.
- Use `--dart-define=JM_PROXY=...` for local proxy testing.
- Do not add a live account test to CI. Use fixture-based tests.
- Do not log request bodies that can contain login credentials.

## Pull requests

Use the PR template. Include the exact verification commands and any unverified platform. For reader changes, describe the tested album/flow without uploading copyrighted page images.

## Code of conduct

Be direct and technical. Harassment, credential theft, doxxing and content redistribution are not accepted.
