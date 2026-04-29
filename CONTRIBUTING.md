# Contributing to DOGD

Thanks for your interest in improving this project! This is a multi-stack repository (ASP.NET Core, FastAPI, Flutter, React), so please read the section relevant to the part you're touching.

## Getting Started

1. Fork the repository and clone your fork.
2. Create a branch off `main` using a descriptive name:
   - `feature/<short-description>` for new functionality
   - `fix/<short-description>` for bug fixes
   - `docs/<short-description>` for documentation-only changes
3. Set up the component(s) you're working on using the relevant README:
   - [`DOGD_API/README.md`](DOGD_API/README.md)
   - [`grape-ai-service/README.md`](grape-ai-service/README.md)
   - [`flutter_application_55555/README.md`](flutter_application_55555/README.md)
   - [`my-ts-app/README.md`](my-ts-app/README.md)

## Commit Messages

Please use [Conventional Commits](https://www.conventionalcommits.org/) style where practical:

```
feat(api): add pagination to library items endpoint
fix(mobile): correct dose reminder timezone offset
docs: update AI service confidence thresholds
```

## Code Style

| Component | Convention |
|---|---|
| `DOGD_API` (C#) | Standard .NET naming conventions; keep controllers thin, put logic in `Application/Services` |
| `grape-ai-service` (Python) | PEP 8; keep model-loading and inference logic separate from the FastAPI route handlers |
| `flutter_application_55555` (Dart) | Follow `flutter_lints`; keep features isolated under `lib/features/<feature>/{data,domain,presentation}` |
| `my-ts-app` (TypeScript) | ESLint config in the repo; colocate tests as `*.test.tsx` next to the file under test |

## Pull Requests

- Keep PRs focused — one feature/fix per PR is easier to review than a large mixed change.
- Include a short description of **what** changed and **why**.
- If your change affects an API contract (request/response shape), update the relevant README's endpoint table.
- If your change affects the database schema in `DOGD_API`, include the generated EF Core migration.
- Add or update tests where the stack already has a test setup (`my-ts-app` uses Vitest; `flutter_application_55555` uses `flutter_test`).

## Reporting Issues

When filing an issue, please include:

- Which component is affected (mobile app, API, AI service, or admin panel)
- Steps to reproduce
- Expected vs. actual behavior
- Logs, stack traces, or screenshots if available

## Security

Do not commit secrets (API keys, JWT signing keys, Firebase credentials, connection strings). Use the provided `*.example.*` files (`appsettings.Local.example.json`, `.env.example`, `dart_defines.example.json`) as templates and keep your local copies out of version control (they're already git-ignored).

If you discover a security vulnerability, please report it privately rather than opening a public issue.
