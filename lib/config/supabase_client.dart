import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/foundation.dart';

Future initSupabase() async {
  try {
    await Supabase.initialize(
      url: 'https://dinrtzqmwrrcardgzhkl.supabase.co',
      anonKey:
          'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImRpbnJ0enFtd3JyY2FyZGd6aGtsIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NDIzNjUwOTMsImV4cCI6MjA1Nzk0MTA5M30.drXNFT3qXgPIcusnIxmvrfwGkA-iMrR2iWM26JoWPgo',
      debug: kDebugMode,
    );
  } catch (e) {
    debugPrint('Exception during Supabase initialization: $e');
    rethrow; // Rethrow to handle in the UI
  }
}

// Export the Supabase client instance
final supabase = Supabase.instance.client;
