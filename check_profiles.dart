import 'package:supabase_flutter/supabase_flutter.dart';

void main() async {
  await Supabase.initialize(
    url: 'https://pmnjjghqrahmwekqqhez.supabase.co',
    anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InBtbmpqZ2hxcmFobXdla3FxaGV6Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzYxNzI4ODksImV4cCI6MjA5MTc0ODg4OX0.tF4f_tsdbWWeSCk8_93pN5Q2O0L7BqAdzgIM5USSkbM',
  );

  final client = Supabase.instance.client;
  
  // Fetch all posts with their profiles
  final response = await client
      .from('community_posts')
      .select('*, profiles(full_name, avatar_url)');
      
  print('Total posts: ${response.length}');
  for (var post in response) {
    final profile = post['profiles'];
    print('Post ID: ${post['id']}, User ID: ${post['user_id']}, Profile: $profile');
  }
}
