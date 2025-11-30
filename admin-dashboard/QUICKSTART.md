# Quick Start Guide

## Step 1: Navigate to the Admin Dashboard Directory

Open your terminal/command prompt and navigate to the admin-dashboard folder:

```bash
cd admin-dashboard
```

## Step 2: Install Dependencies

Install all required packages:

```bash
npm install
```

This will install:
- Vue 3
- Vue Router
- Pinia
- Bootstrap 5
- ApexCharts
- Supabase client
- FontAwesome
- And other dependencies

## Step 3: Start the Development Server

Run the development server:

```bash
npm run dev
```

You should see output like:
```
  VITE v5.x.x  ready in xxx ms

  ➜  Local:   http://localhost:3000/
  ➜  Network: use --host to expose
```

## Step 4: Open in Browser

Open your browser and go to:
```
http://localhost:3000
```

## Step 5: Login

- You'll see the login page
- Use an admin account (user must have `is_admin: true` in your Supabase users table)
- Enter email and password

## Troubleshooting

### If npm install fails:
- Make sure you have Node.js 18+ installed
- Check: `node --version`
- If needed, install Node.js from https://nodejs.org/

### If port 3000 is already in use:
- The server will automatically try the next available port
- Or change the port in `vite.config.js`

### If you see authentication errors:
- Verify your Supabase credentials in `src/api/supabase.js`
- Make sure the user has `is_admin: true` in the database
- Check Supabase dashboard for any RLS (Row Level Security) policies

### If charts don't display:
- Check browser console for errors
- Make sure all dependencies installed correctly
- Try clearing browser cache

## Building for Production

When ready to deploy:

```bash
npm run build
```

This creates optimized files in the `dist` folder that you can deploy to any static hosting service.

