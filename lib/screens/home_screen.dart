import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// Mock Data Model
class DestinationPost {
  final String imageUrl;
  final String title;
  final String authorName;
  final String authorAvatarUrl;
  final int likes;
  final double imageHeight;

  DestinationPost({
    required this.imageUrl,
    required this.title,
    required this.authorName,
    required this.authorAvatarUrl,
    required this.likes,
    required this.imageHeight,
  });
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // Generate some realistic mock data
  final List<DestinationPost> _posts = [
    DestinationPost(
      imageUrl:
          'https://images.unsplash.com/photo-1542051812871-7575058aa0eb?q=80&w=600&auto=format&fit=crop', // Kyoto
      title: 'A peaceful morning in Kyoto, Japan 🌸',
      authorName: 'Traveler Jane',
      authorAvatarUrl: 'https://i.pravatar.cc/150?img=1',
      likes: 342,
      imageHeight: 120, // Short image
    ),
    DestinationPost(
      imageUrl:
          'https://images.unsplash.com/photo-1537996194471-e657df975ab4?q=80&w=600&auto=format&fit=crop', // Bali
      title: 'Hidden beaches in Bali you must visit!',
      authorName: 'Ocean Explorer',
      authorAvatarUrl: 'https://i.pravatar.cc/150?img=3',
      likes: 89,
      imageHeight: 220, // Tall image
    ),
    DestinationPost(
      imageUrl:
          'https://images.unsplash.com/photo-1499856871958-5b9627545d1a?q=80&w=600&auto=format&fit=crop', // Paris
      title: 'The perfect spot to see the Eiffel Tower',
      authorName: 'Café Lover',
      authorAvatarUrl: 'https://i.pravatar.cc/150?img=5',
      likes: 1205,
      imageHeight: 180,
    ),
    DestinationPost(
      imageUrl:
          'https://images.unsplash.com/photo-1513635269975-59663e0ac1ad?q=80&w=600&auto=format&fit=crop', // London
      title: 'Rainy days in London have their own charm ☔️',
      authorName: 'City Wanderer',
      authorAvatarUrl: 'https://i.pravatar.cc/150?img=8',
      likes: 56,
      imageHeight: 150,
    ),
    DestinationPost(
      imageUrl:
          'https://images.unsplash.com/photo-1506973035872-a4ec16b8e8d9?q=80&w=600&auto=format&fit=crop', // Switzerland
      title: 'Hiking the Swiss Alps is a dream come true.',
      authorName: 'Mountain Goat',
      authorAvatarUrl: 'https://i.pravatar.cc/150?img=11',
      likes: 412,
      imageHeight: 250, // Very tall image
    ),
    DestinationPost(
      imageUrl:
          'https://images.unsplash.com/photo-1523906834658-6e24ef2386f9?q=80&w=600&auto=format&fit=crop', // Venice
      title: 'Lost in the beautiful canals of Venice.',
      authorName: 'Pasta Queen',
      authorAvatarUrl: 'https://i.pravatar.cc/150?img=16',
      likes: 275,
      imageHeight: 160,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FA), // Clean light background
      body: SafeArea(
        child: Column(
          children: [
            // Custom Header
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Discover',
                    style: Theme.of(
                      context,
                    ).textTheme.displayMedium?.copyWith(fontSize: 28),
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.search,
                      size: 28,
                      color: Color(0xFF222222),
                    ),
                    onPressed: () {},
                  ),
                ],
              ),
            ),

            // Waterfall Layout (Masonry Grid)
            Expanded(
              child: MasonryGridView.count(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                itemCount: _posts.length,
                itemBuilder: (context, index) {
                  return DestinationCard(post: _posts[index]);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class DestinationCard extends StatelessWidget {
  final DestinationPost post;

  const DestinationCard({Key? key, required this.post}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Image
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
            child: Container(
              height: post.imageHeight,
              width: double.infinity,
              color: Colors.grey.shade200,
              child: Image.network(
                post.imageUrl,
                fit: BoxFit.cover,
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  return const Center(child: CircularProgressIndicator());
                },
              ),
            ),
          ),

          // Bottom Content
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Title
                Text(
                  post.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF222222),
                  ),
                ),
                const SizedBox(height: 12),

                // Author and Likes Row
                Row(
                  children: [
                    // Avatar
                    CircleAvatar(
                      radius: 10,
                      backgroundImage: NetworkImage(post.authorAvatarUrl),
                    ),
                    const SizedBox(width: 6),
                    // Author Name
                    Expanded(
                      child: Text(
                        post.authorName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF717171),
                        ),
                      ),
                    ),
                    // Likes
                    Row(
                      children: [
                        const Icon(
                          Icons.favorite_border,
                          size: 14,
                          color: Color(0xFF717171),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          post.likes.toString(),
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF717171),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
