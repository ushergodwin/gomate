# Gomate Dashboard

A complete, professional admin dashboard for the GoMate ride-sharing application built with Vue 3, Bootstrap 5, and Supabase.

## Features

- **Dashboard Overview**: Revenue summaries, charts, and latest activity
- **Users Management**: View, search, and manage all users
- **Drivers Management**: Driver profiles, statistics, and approval
- **Passengers Management**: Passenger profiles and wallet information
- **Trips Management**: View all trips with filters and map preview
- **Payments & Revenue**: Payment tracking, revenue charts, and CSV export
- **Ratings**: Driver and passenger ratings with trends
- **Settings**: System configuration and admin profile

## Tech Stack

- **Vue 3** (Composition API)
- **Vue Router** for navigation
- **Pinia** for state management
- **Bootstrap 5** for styling
- **FontAwesome** for icons
- **ApexCharts** (vue3-apexcharts) for data visualization
- **Supabase** for backend/database

## Installation

1. Install dependencies:
```bash
npm install
```

2. Start development server:
```bash
npm run dev
```

3. Build for production:
```bash
npm run build
```

## Project Structure

```
src/
  api/              # Supabase API services
  components/       # Reusable Vue components
  layouts/          # Layout components
  pages/            # Page components
  router/           # Vue Router configuration
  store/            # Pinia stores
  types/            # TypeScript interfaces
  utils/            # Utility functions
```

## Configuration

The Supabase configuration is already set up in `src/api/supabase.js` using the credentials from your Flutter app.

## Authentication

The dashboard requires admin authentication. Users must have `is_admin: true` in the users table to access the dashboard.

## License

MIT

