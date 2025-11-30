import { createClient } from '@supabase/supabase-js'

// Supabase configuration from supabase_client.dart
const supabaseUrl = 'https://dinrtzqmwrrcardgzhkl.supabase.co'
const supabaseAnonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImRpbnJ0enFtd3JyY2FyZGd6aGtsIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NDIzNjUwOTMsImV4cCI6MjA1Nzk0MTA5M30.drXNFT3qXgPIcusnIxmvrfwGkA-iMrR2iWM26JoWPgo'

// Create and export Supabase client
export const supabase = createClient(supabaseUrl, supabaseAnonKey)

