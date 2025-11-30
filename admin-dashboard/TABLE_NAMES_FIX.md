# Table Names Fix

Updated all table names to match the Flutter app's Supabase schema:

## Changes Made

- `users` → `user` (singular)
- `drivers` → `driver` (singular)
- `passengers` → `passenger` (singular)
- `trips` → `trip` (singular)
- `driver_vehicles` → `driver_vehicle` (singular)
- `trip_passengers` → `trip_passenger` (singular)
- `driver_ratings` → `driver_rating` (singular)
- `passenger_ratings` → `passenger_rating` (singular)

## Files Updated

- `src/store/auth.js` - Authentication queries
- `src/api/users.js` - User management
- `src/api/drivers.js` - Driver queries
- `src/api/passengers.js` - Passenger queries
- `src/api/trips.js` - Trip queries
- `src/api/ratings.js` - Rating queries

All foreign key relationships have also been updated to match the singular table names.

