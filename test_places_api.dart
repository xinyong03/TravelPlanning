import 'dart:convert';
import 'package:http/http.dart' as http;

Future<void> main() async {
  const String apiKey = 'AIzaSyDrnz9nY8A5TdJqAioxSd2VyrHKtVNz0rc';
  const String url = 'https://places.googleapis.com/v1/places:autocomplete';
  
  try {
    final response = await http.post(
      Uri.parse(url),
      headers: {
        'Content-Type': 'application/json',
        'X-Goog-Api-Key': apiKey,
      },
      body: json.encode({
        'input': 'mala',
      }),
    );
    print('Status: ${response.statusCode}');
    print('Body: ${response.body}');
  } catch (e) {
    print('Error: $e');
  }
}
