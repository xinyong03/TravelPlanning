import 'package:flutter/material.dart';
import 'home_screen.dart'; // To import DestinationPost model

class PostDetailsScreen extends StatefulWidget {
  final DestinationPost post;

  const PostDetailsScreen({Key? key, required this.post}) : super(key: key);

  @override
  State<PostDetailsScreen> createState() => _PostDetailsScreenState();
}

class _PostDetailsScreenState extends State<PostDetailsScreen> {
  bool isLiked = false;
  int localLikes = 0;

  @override
  void initState() {
    super.initState();
    localLikes = widget.post.likes; 
  }

  @override
  Widget build(BuildContext context) {
    const Color darkText = Color(0xFF222222);
    
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: darkText),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          children: [
            CircleAvatar(
              radius: 16,
              backgroundImage: NetworkImage(widget.post.authorAvatarUrl),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                widget.post.authorName,
                style: const TextStyle(
                  color: darkText,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        titleSpacing: 0,
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Image and Content (Scrollable)
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Post Image
                    Image.network(
                      widget.post.imageUrl,
                      width: double.infinity,
                      fit: BoxFit.contain,
                    ),
                    
                    // Post Text Details
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.post.title,
                            style: const TextStyle(
                              color: darkText,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            widget.post.description.isNotEmpty ? widget.post.description : "No description provided.",
                            style: TextStyle(
                              color: Colors.grey.shade800,
                              fontSize: 15,
                              height: 1.5,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            "Edited today",
                            style: TextStyle(
                              color: Colors.grey.shade500,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            
            // Bottom Interaction Bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: Colors.grey.shade200)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  // Love Button
                  GestureDetector(
                    onTap: () {
                      setState(() {
                        isLiked = !isLiked;
                        isLiked ? localLikes++ : localLikes--;
                      });
                    },
                    child: Row(
                      children: [
                        Icon(
                          isLiked ? Icons.favorite : Icons.favorite_border,
                          color: isLiked ? Colors.redAccent : darkText,
                          size: 26,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          localLikes.toString(),
                          style: const TextStyle(
                            color: darkText, 
                            fontSize: 14, 
                            fontWeight: FontWeight.w600
                          ),
                        ),
                      ],
                    ),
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
