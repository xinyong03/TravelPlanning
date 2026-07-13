import 'package:supabase/supabase.dart';
import 'dart:convert';
import 'dart:io';

void main() async {
  final client = SupabaseClient(
    'https://pmnjjghqrahmwekqqhez.supabase.co',
    'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InBtbmpqZ2hxcmFobXdla3FxaGV6Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzYxNzI4ODksImV4cCI6MjA5MTc0ODg4OX0.tF4f_tsdbWWeSCk8_93pN5Q2O0L7BqAdzgIM5USSkbM',
  );
  
  final res = await client.from('trips').select().ilike('title', '%perak%').order('created_at', ascending: false).limit(1);
  if (res.isNotEmpty) {
    print("Trip found! Title: \${res.first['title']}");
    final itinerary = res.first['ai_itinerary'];
    print("AI Itinerary Length: \${itinerary?.length}");
    
    String cleanJson = itinerary?.toString().trim() ?? '';
    if (cleanJson.startsWith('\`\`\`')) {
      cleanJson = cleanJson.replaceAll(RegExp(r'^\`\`\`(json)?\n?', multiLine: true), '');
      cleanJson = cleanJson.replaceAll(RegExp(r'\n?\`\`\`$'), '');
    }
    
    try {
      dynamic data = jsonDecode(cleanJson);
      
      if (data is List && data.isNotEmpty && data.first is Map) {
        print("Data is a list! Using the first element.");
        data = data.first;
      }
      
      final budgetBreakdown = data['budget_breakdown'];
      print("budget_breakdown exists: \${budgetBreakdown != null}");
      if (budgetBreakdown != null) {
        print("Total Budget: \${budgetBreakdown['total_budget']}");
      } else {
        print("Keys available: \${data.keys}");
      }
    } catch (e) {
      print("Failed to decode JSON: \$e");
      print("First 100 chars: \${cleanJson.substring(0, 100)}");
      print("Last 100 chars: \${cleanJson.substring(cleanJson.length > 100 ? cleanJson.length - 100 : 0)}");
    }
  } else {
    print("No perak trip found.");
  }
}
