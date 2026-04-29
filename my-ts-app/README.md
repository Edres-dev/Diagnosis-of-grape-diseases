# DOGD Admin Panel

A **React + TypeScript** web console for agronomists and administrators to manage the DOGD platform's disease catalog, treatment protocols, and educational content — without touching the mobile app or backend code.

## Features

- 🔐 **Admin authentication** — JWT-based login against `DOGD_API`, with protected routes
- 📚 **Library management** — create, edit, search, filter, and delete educational content, organized by category
- 💊 **Treatment plan management** — build treatment plans per disease, add/edit/reorder ordered steps (dosage, pesticide, safety notes), and delete plans
- 🌗 Component-driven UI built on **Radix UI** primitives with Tailwind styling (shadcn-style components)
- ✅ Unit-tested hooks, services, and components with **Vitest** + **Testing Library**

## Tech Stack

| Concern | Library |
|---|---|
| Framework | React 19 + TypeScript, bundled with Vite |
| Routing | `react-router-dom` |
| State management | `zustand` |
| Styling | Tailwind CSS, Radix UI primitives, `class-variance-authority` |
| Forms | `react-hook-form` |
| HTTP | `axios` |
| Content rendering | `react-markdown`, `remark-gfm`, `rehype-sanitize` |
| Charts | `recharts` |
| Testing | `vitest`, `@testing-library/react`, `jsdom` |

## Project Structure

```
src/
├── components/          # Shared layout, error boundary, shadcn-style UI primitives
├── features/
│   ├── auth/              # Admin login screen
│   ├── library/            # Library CRUD: api, components, hooks, mappers, pages
│   └── treatment/          # Treatment plan CRUD: components, hooks, services
├── services/            # Shared Axios instance / API helpers
├── stores/              # Zustand stores (auth, library)
└── types/                # Shared TypeScript types
```

Routing (`src/App.tsx`) is code-split with `React.lazy`:

| Route | Screen |
|---|---|
| `/login` | Admin login |
| `/admin/library` | Library content management |
| `/admin/library/add` | Add library content |
| `/admin/library/edit` | Edit library content |
| `/admin/treatment` | Treatment plan management |

## Getting Started

### Prerequisites

- Node.js 18+
- A running instance of [`DOGD_API`](../DOGD_API/README.md)

### Setup

1. Copy the environment template:
   ```bash
   cp .env.example .env
   ```
   Set `VITE_API_URL` to your backend's base URL (e.g. `http://localhost:5067`).

2. Install dependencies:
   ```bash
   npm install
   ```

3. Start the dev server:
   ```bash
   npm run dev
   ```

## Scripts

| Command | Description |
|---|---|
| `npm run dev` | Start the Vite dev server |
| `npm run build` | Type-check and build for production |
| `npm run preview` | Preview a production build locally |
| `npm run lint` | Run ESLint |
| `npm run typecheck` | Run the TypeScript compiler in check-only mode |
| `npm run test` | Run the test suite once |
| `npm run test:watch` | Run tests in watch mode |
| `npm run test:coverage` | Run tests with a coverage report |

## Notes

- The admin JWT is stored client-side and attached to requests via the shared Axios instance; unauthenticated requests are redirected to `/login` by `ProtectedRoute`.
- `.env` is git-ignored — never commit real API URLs or secrets there.
