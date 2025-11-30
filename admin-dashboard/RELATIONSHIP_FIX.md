# Relationship Queries Fix

Fixed all Supabase relationship queries to match the Flutter app's syntax.

## Relationship Syntax

### From `user` table joining `driver` or `passenger`:
```javascript
driver:driver!user_id (*)  // !user_id specifies the foreign key column
passenger:passenger!user_id (*)
```

### From `driver` table joining `user`:
```javascript
user:user_id (*)  // user_id is the foreign key column in driver table
```

### From `trip` table joining `driver`:
```javascript
driver:driver_id (*)  // driver_id is the foreign key column in trip table
```

### From `driver` (inside trip) joining `user`:
```javascript
driver:driver_id (
  *,
  user:user_id (*)  // Nested relationship
)
```

## Changes Made

1. **Drivers API** - Changed `user:user!driver_user_id_fkey` to `user:user_id`
2. **Passengers API** - Changed `user:user!passenger_user_id_fkey` to `user:user_id`
3. **Users API** - Changed `driver:driver (*)` to `driver:driver!user_id (*)`
4. **Trips API** - Changed `driver:driver` to `driver:driver_id` and nested `user:user_id`
5. **Ratings API** - Fixed all relationship queries to use correct foreign key syntax

## Table Names (All Singular)

- ✅ `user` (not `users`)
- ✅ `driver` (not `drivers`)
- ✅ `passenger` (not `passengers`)
- ✅ `trip` (not `trips`)
- ✅ `trip_passenger` (not `trip_passengers`)
- ✅ `driver_vehicle` (not `driver_vehicles`)
- ✅ `driver_rating` (not `driver_ratings`)
- ✅ `passenger_rating` (not `passenger_ratings`)
- ✅ `transaction` (not `transactions`)
- ✅ `admins` (plural - as specified)

