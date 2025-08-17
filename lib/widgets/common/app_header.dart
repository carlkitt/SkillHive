import 'package:flutter/material.dart';
import 'package:skillhive/data/learner_profile.dart'; // <-- Add this import

class AppHeader extends StatelessWidget {
  final TextEditingController? searchController;
  final bool isSearchScreen;
  final VoidCallback? onCartTap;
  final VoidCallback? onSearchTap;
  final VoidCallback? onSearchSubmitted;
  final String? profileUrl;
  final String? borderUrl;
  final String? badgeUrl;

  const AppHeader({
    Key? key,
    this.searchController,
    this.isSearchScreen = false,
    this.onCartTap,
    this.onSearchTap,
    this.onSearchSubmitted,
    this.profileUrl,
    this.borderUrl,
    this.badgeUrl,
  }) : super(key: key);

  // Replace simple network check with a helper that mirrors ProfileScreen logic
  ImageProvider _imageProvider(String? s, String fallback) {
    if (s != null && s.isNotEmpty && s != 'NULL') {
      if (s.startsWith('http')) return NetworkImage(s);
      return AssetImage(s) as ImageProvider;
    }
    return AssetImage(fallback) as ImageProvider;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.yellow[400],
        border: Border.all(color: Colors.grey[800]!),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Profile Picture with Border and Badge
          Stack(
            children: [
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  image: DecorationImage(
                    image: _imageProvider(borderUrl, learnerProfileBorder),
                    fit: BoxFit.cover,
                  ),
                ),
                child: CircleAvatar(
                  radius: 24,
                  backgroundImage: _imageProvider(
                    profileUrl,
                    learnerProfilePicture,
                  ),
                  backgroundColor: Colors.yellow,
                ),
              ),
              Positioned(
                top: 0,
                right: 0,
                child: Builder(
                  builder: (context) {
                    final s = badgeUrl;
                    if (s != null && s.isNotEmpty && s != 'NULL') {
                      if (s.startsWith('http')) {
                        return Image.network(
                          s,
                          width: 16,
                          height: 16,
                          errorBuilder:
                              (context, error, stackTrace) => Image.asset(
                                learnerBadge,
                                width: 16,
                                height: 16,
                              ),
                        );
                      }
                      return Image.asset(s, width: 16, height: 16);
                    }
                    return Image.asset(learnerBadge, width: 16, height: 16);
                  },
                ),
              ),
            ],
          ),

          // Search Bar
          Expanded(
            child:
                isSearchScreen
                    ? _buildWritableSearchBar() // Writable search bar for SearchScreen
                    : _buildTappableSearchBar(), // Tappable search bar for other screens
          ),
        ],
      ),
    );
  }

  Widget _buildTappableSearchBar() {
    return GestureDetector(
      onTap: onSearchTap, // Trigger the callback when tapped
      child: Container(
        margin: const EdgeInsets.only(left: 16),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(30),
          boxShadow: [
            BoxShadow(
              color: Colors.black12,
              blurRadius: 4,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: const [
            Icon(Icons.search, color: Colors.grey),
            SizedBox(width: 10),
            Expanded(
              child: Text('Search...', style: TextStyle(color: Colors.grey)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWritableSearchBar() {
    return Container(
      margin: const EdgeInsets.only(left: 16),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2)),
        ],
      ),
      child: Row(
        children: [
          const Icon(Icons.search, color: Colors.grey),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: searchController,
              decoration: const InputDecoration(
                hintText: 'Search...',
                border: InputBorder.none,
              ),
              onSubmitted: (_) {
                if (onSearchSubmitted != null) {
                  onSearchSubmitted!();
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}
