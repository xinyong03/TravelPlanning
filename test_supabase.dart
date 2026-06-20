import 'package:supabase_flutter/supabase_flutter.dart';
import 'lib/config.dart';

void main() async {
  await Supabase.initialize(
    url: AppConfig.supabaseUrl,
    anonKey: AppConfig.supabaseAnonKey,
  );
  final client = Supabase.instance.client;

  try {
    // try to get 1 trip just to see the data
    final trips = await client.from('trips').select().limit(10);
    print(trips);
  } catch (e) {
    print('Error: $e');
  }
}
