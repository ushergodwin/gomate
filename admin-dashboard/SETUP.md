# Setup Guide

## Prerequisites

- Node.js 18+ and npm
- Supabase account (already configured)

## Installation Steps

1. **Navigate to the admin-dashboard directory:**
   ```bash
   cd admin-dashboard
   ```

2. **Install dependencies:**
   ```bash
   npm install
   ```

3. **Start the development server:**
   ```bash
   npm run dev
   ```

4. **Access the dashboard:**
   - Open http://localhost:3000 in your browser
   - Login with an admin account (user must have `is_admin: true` in the users table)

## Building for Production

```bash
npm run build
```

The built files will be in the `dist` directory.

## Project Structure

```
admin-dashboard/
├── src/
│   ├── api/              # Supabase API services
│   │   ├── supabase.js   # Supabase client
│   │   ├── drivers.js
│   │   ├── passengers.js
│   │   ├── trips.js
│   │   ├── payments.js
│   │   ├── ratings.js
│   │   └── users.js
│   ├── components/       # Reusable components
│   │   ├── ChartCard.vue
│   │   ├── DataTable.vue
│   │   ├── LoadingSpinner.vue
│   │   ├── Pagination.vue
│   │   └── StatCard.vue
│   ├── layouts/          # Layout components
│   │   └── AdminLayout.vue
│   ├── pages/            # Page components
│   │   ├── Dashboard/
│   │   ├── Users/
│   │   ├── Drivers/
│   │   ├── Passengers/
│   │   ├── Trips/
│   │   ├── Payments/
│   │   ├── Ratings/
│   │   ├── Settings/
│   │   └── Login/
│   ├── router/           # Vue Router
│   │   └── index.js
│   ├── store/            # Pinia stores
│   │   ├── auth.js
│   │   └── dashboard.js
│   ├── types/            # TypeScript interfaces
│   │   └── models.ts
│   ├── utils/            # Utility functions
│   │   └── formatters.js
│   ├── App.vue
│   └── main.js
├── index.html
├── package.json
├── vite.config.js
└── README.md
```

## Features Overview

### Dashboard
- Revenue summaries (today, week, month, total)
- Revenue growth chart
- Trips per day chart
- Trip status distribution
- User activity pie chart
- Latest trips and payments tables

### Users Management
- List all users with pagination
- Search functionality
- View user details
- Toggle admin status
- View user roles (driver/passenger)

### Drivers Management
- List all drivers
- View driver details and statistics
- Completed trips count
- Average rating
- Total earnings

### Passengers Management
- List all passengers
- View passenger details
- Wallet balance
- Payment history

### Trips Management
- List all trips with filters
- Filter by status, date range, driver, passenger
- View trip details
- Map preview (placeholder - can be enhanced with Leaflet/Mapbox)

### Payments & Revenue
- Revenue charts
- Payment success ratio
- Wallet top-up growth
- Filter payments by status and type
- Export to CSV

### Ratings
- Driver ratings list
- Passenger ratings list
- Average ratings
- Ratings trends
- Top rated drivers

### Settings
- Admin profile view
- System configuration
- Service fee percentage
- Driver commission

## Authentication

The dashboard uses Supabase authentication. Users must:
1. Have an account in the `users` table
2. Have `is_admin: true` to access the dashboard
3. Login with email and password

## Database Schema

The dashboard expects the following Supabase tables:
- `users`
- `drivers`
- `passengers`
- `trips`
- `trip_passengers`
- `payments`
- `driver_ratings`
- `passenger_ratings`
- `driver_vehicles`
- `wallets`
- `service_fee_config`

## Customization

### Adding New Charts

1. Import ApexCharts in your component
2. Use the `apexchart` component with data and options
3. Wrap in `ChartCard` component for consistent styling

### Adding New Pages

1. Create a new Vue component in `src/pages/`
2. Add route in `src/router/index.js`
3. Add menu item in `src/layouts/AdminLayout.vue`

### Styling

The project uses Bootstrap 5. You can:
- Override Bootstrap variables
- Add custom CSS in component `<style>` blocks
- Use Bootstrap utility classes

## Troubleshooting

### Charts not displaying
- Ensure ApexCharts is properly installed: `npm install vue3-apexcharts apexcharts`
- Check browser console for errors
- Verify data is being fetched correctly

### Authentication issues
- Verify Supabase credentials in `src/api/supabase.js`
- Check user has `is_admin: true` in database
- Clear browser cache and cookies

### API errors
- Check Supabase table names match your schema
- Verify RLS (Row Level Security) policies allow access
- Check browser console for detailed error messages

## Support

For issues or questions, check:
- Vue 3 documentation: https://vuejs.org/
- Bootstrap 5 documentation: https://getbootstrap.com/
- ApexCharts documentation: https://apexcharts.com/
- Supabase documentation: https://supabase.com/docs

