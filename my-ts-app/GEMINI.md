# GEMINI Project Context

This file provides context for the Gemini AI assistant to understand the project structure, technologies, and conventions.

## Project Overview

This is a full-stack web application with a React/TypeScript frontend and a C# .NET backend. The application appears to be an **agricultural management platform**, possibly for diagnosing plant diseases and managing treatments. The project is divided into a frontend single-page application (SPA) and a backend web API.

- **Frontend:** A React application built with Vite and TypeScript, using Tailwind CSS for styling and Radix UI for components. It serves as an admin dashboard for managing the application's content and features.
- **Backend:** A .NET 9 Web API that provides data and services to the frontend. It uses Entity Framework Core to interact with a SQL Server database.

## Backend (.NET API)

- **Project File:** `DOGD/DOGD_API/DOGD_API.csproj`
- **Framework:** .NET 9
- **Database:** SQL Server (using Entity Framework Core)
- **Authentication:** JWT Bearer
- **Key Features:**
    - User management and authentication.
    - API endpoints for managing a library of content, diseases, treatments, and user notifications.
    - Background job processing with Hangfire.
    - Firebase integration for push notifications.

### Running the Backend

To run the backend development server:

```bash
cd DOGD/DOGD_API
dotnet run
```

The API will be available at `http://localhost:5067`.

## Frontend (React App)

- **Project Root:** The root of this repository.
- **Framework:** React with TypeScript.
- **Build Tool:** Vite.
- **Styling:** Tailwind CSS with Radix UI components.

### Frontend Scripts

- **`npm run dev`**: Starts the development server.
- **`npm run build`**: Builds the application for production.
- **`npm run lint`**: Lints the codebase using ESLint.
- **`npm run preview`**: Serves the production build locally.

### Running the Frontend

To run the frontend development server:

```bash
npm install
npm run dev
```

The application will be available at `http://localhost:5173` by default.

## Key Files

- **`GEMINI.md`**: This file. Provides context to the AI assistant.
- **`package.json`**: Defines the frontend dependencies and scripts.
- **`vite.config.ts`**: Configuration for the Vite development server and build process.
- **`src/App.tsx`**: The main React component that acts as the entry point and router for the admin dashboard.
- **`src/services/api.ts`**: The central module for frontend API communication with the backend. It defines the API base URL and all the functions for interacting with the various API endpoints.
- **`DOGD/DOGD_API/DOGD_API.csproj`**: The project file for the .NET backend, defining its dependencies and properties.
- **`DOGD/DOGD_API/Data/AppDbContext.cs`**: The Entity Framework database context, defining the database schema.
- **`DOGD/DOGD_API/Controllers/`**: Contains the API controllers that handle incoming HTTP requests for the backend.

## Development Conventions

- The frontend seems to follow standard React/TypeScript practices.
- The code is organized by features (e.g., `src/features/auth`, `src/features/library`).
- API communication is centralized in `src/services/api.ts`.
- The backend follows the standard .NET Web API structure.
