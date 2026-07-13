import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'add_post_screen.dart';
import 'post_details_screen.dart';
import '../services/supabase_service.dart';

class DestinationPost {
  final String imageUrl;
  final String title;
  final String description;
  final String authorName;
  final String authorAvatarUrl;
  final int likes;
  final double imageHeight;

  DestinationPost({
    required this.imageUrl,
    required this.title,
    required this.description,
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
  List<DestinationPost> _posts = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPosts();
  }

  Future<void> _loadPosts() async {
    try {
      final data = await SupabaseService.getCommunityPosts();
      
      final currentUser = Supabase.instance.client.auth.currentUser;

      final loadedPosts = data.map((postData) {
        final profile = postData['profiles'] as Map<String, dynamic>? ?? {};
        final photos = List<String>.from(postData['photo_urls'] ?? []);
        
        // Use a random image height for the masonry effect if we want, or alternate
        final height = 150.0 + (postData.hashCode % 100);

        String? authorName = profile['full_name'];
        String? avatarUrl = profile['avatar_url'];

        // If database profile join failed/is empty, but it's the current user's post, 
        // fallback to their active session metadata!
        if ((authorName == null || authorName.isEmpty) && postData['user_id'] == currentUser?.id) {
          authorName = currentUser?.userMetadata?['full_name'];
          avatarUrl = currentUser?.userMetadata?['avatar_url'];
        }

        return DestinationPost(
          imageUrl: photos.isNotEmpty ? photos.first : 'https://picsum.photos/seed/travel/600/400',
          title: postData['title'] ?? 'Untitled',
          description: postData['description'] ?? '',
          authorName: authorName ?? 'Traveler',
          authorAvatarUrl: avatarUrl ?? 'https://i.pravatar.cc/150?img=1',
          likes: 0, // Mock likes for now until likes table exists
          imageHeight: height,
        );
      }).toList();

      if (mounted) {
        setState(() {
          _posts = loadedPosts;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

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
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: IconButton(
                      icon: const Icon(
                        Icons.add_circle_outline,
                        size: 28,
                        color: Color(0xFF222222),
                      ),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const AddPostScreen()),
                        ).then((_) => _loadPosts()); // Refresh when coming back
                      },
                    ),
                  ),
                  Text(
                    'Discover',
                    style: Theme.of(
                      context,
                    ).textTheme.displayMedium?.copyWith(fontSize: 28),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: IconButton(
                      icon: const Icon(
                        Icons.search,
                        size: 28,
                        color: Color(0xFF222222),
                      ),
                      onPressed: () {},
                    ),
                  ),
                ],
              ),
            ),

            // Waterfall Layout (Masonry Grid) or Empty State
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator(color: Color(0xFF0F766E)))
                  : _posts.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.explore_off_outlined, size: 64, color: Colors.grey[400]),
                              const SizedBox(height: 16),
                              Text(
                                'No posts yet',
                                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.grey[800]),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Be the first to share your travel experience!',
                                style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                              ),
                              const SizedBox(height: 24),
                              ElevatedButton.icon(
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (context) => const AddPostScreen()),
                                  ).then((_) => _loadPosts());
                                },
                                icon: const Icon(Icons.add, color: Colors.white),
                                label: const Text('Add Post', style: TextStyle(color: Colors.white)),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF0F766E),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                                ),
                              ),
                            ],
                          ),
                        )
                      : MasonryGridView.count(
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
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => PostDetailsScreen(post: post)),
        );
      },
      child: Container(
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
      ),
    );
  }
}
