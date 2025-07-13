import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/feedback.dart';

class ScreenReviews extends StatelessWidget {
  final List<FeedbackModel> reviews;
  final int cartCount;
  final VoidCallback? onBack;
  final VoidCallback? onCart;
  final VoidCallback? onCatchSkill;
  final VoidCallback? onRequestSession;
  final VoidCallback? onChat;

  const ScreenReviews({
    Key? key,
    required this.reviews,
    this.cartCount = 0,
    this.onBack,
    this.onCart,
    this.onCatchSkill,
    this.onRequestSession,
    this.onChat,
  }) : super(key: key);

  String _obfuscateName(String name) {
    if (name.length <= 2) return name;
    return name[0] + '*' * (name.length - 2) + name[name.length - 1];
  }

  @override
  Widget build(BuildContext context) {
    final sortedReviews = List<FeedbackModel>.from(reviews)
      ..sort((a, b) => b.helpfulCount.compareTo(a.helpfulCount));
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // Top Bar
            Container(
              color: Colors.yellow[700],
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(
                      Icons.arrow_back,
                      color: Colors.black,
                      size: 28,
                    ),
                    onPressed: onBack ?? () => Navigator.of(context).pop(),
                  ),
                  Expanded(
                    child: Center(
                      child: Text(
                        'Reviews(${reviews.length})',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 20,
                          color: Colors.black,
                        ),
                      ),
                    ),
                  ),
                  Stack(
                    children: [
                      IconButton(
                        icon: const Icon(
                          Icons.shopping_cart,
                          color: Colors.black,
                          size: 28,
                        ),
                        onPressed: onCart,
                      ),
                      if (cartCount > 0)
                        Positioned(
                          right: 6,
                          top: 6,
                          child: Container(
                            padding: const EdgeInsets.all(2),
                            decoration: BoxDecoration(
                              color: Colors.red,
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              cartCount.toString(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const Divider(height: 1, thickness: 1),
            // Reviews List
            Expanded(
              child: ListView.builder(
                padding: EdgeInsets.zero,
                itemCount: sortedReviews.length,
                itemBuilder: (context, index) {
                  final review = sortedReviews[index];
                  return _ReviewCard(
                    review: review,
                    obfuscatedName: _obfuscateName(review.name),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _BottomBar(
        onCatchSkill: onCatchSkill,
        onRequestSession: onRequestSession,
        onChat: onChat,
      ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  final FeedbackModel review;
  final String obfuscatedName;

  const _ReviewCard({
    Key? key,
    required this.review,
    required this.obfuscatedName,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final weekYear = DateFormat('ww-yy').format(review.date);
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Profile Pic
            CircleAvatar(
              radius: 22,
              backgroundColor: Colors.yellow[100],
              backgroundImage:
                  review.profileUrl.isNotEmpty
                      ? NetworkImage(review.profileUrl)
                      : null,
              child:
                  review.profileUrl.isEmpty
                      ? const Icon(
                        Icons.person,
                        color: Colors.black54,
                        size: 28,
                      )
                      : null,
            ),
            const SizedBox(width: 12),
            // Review Content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          obfuscatedName,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 15,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Row(
                        children: List.generate(
                          review.rating,
                          (index) => const Icon(
                            Icons.hive,
                            color: Colors.amber,
                            size: 18,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    review.comment,
                    style: const TextStyle(fontSize: 14, color: Colors.black87),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Text(
                        weekYear,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.black54,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(
                          Icons.more_horiz,
                          size: 20,
                          color: Colors.black54,
                        ),
                        onPressed: () {
                          showModalBottomSheet(
                            context: context,
                            builder:
                                (context) => SafeArea(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      ListTile(
                                        leading: const Icon(
                                          Icons.report,
                                          color: Colors.red,
                                        ),
                                        title: const Text('Report'),
                                        onTap: () {
                                          Navigator.pop(context);
                                          // TODO: Handle report
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                          );
                        },
                      ),
                      IconButton(
                        icon: Icon(
                          review.isHelpful
                              ? Icons.thumb_up
                              : Icons.thumb_up_alt_outlined,
                          color:
                              review.isHelpful ? Colors.green : Colors.black54,
                          size: 20,
                        ),
                        onPressed: () {
                          // TODO: Mark as helpful
                        },
                      ),
                      Text(
                        review.helpfulCount.toString(),
                        style: const TextStyle(
                          fontSize: 13,
                          color: Colors.black54,
                        ),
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

class _BottomBar extends StatelessWidget {
  final VoidCallback? onCatchSkill;
  final VoidCallback? onRequestSession;
  final VoidCallback? onChat;

  const _BottomBar({
    Key? key,
    this.onCatchSkill,
    this.onRequestSession,
    this.onChat,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      elevation: 8,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Row(
          children: [
            IconButton(
              icon: const Icon(Icons.person, color: Colors.black87, size: 28),
              onPressed: onChat,
            ),
            IconButton(
              icon: const Icon(Icons.chat, color: Colors.black87, size: 26),
              onPressed: onChat,
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: ElevatedButton(
                  onPressed: onCatchSkill,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.grey[200],
                    foregroundColor: Colors.black,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text('Catch the Skill'),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: ElevatedButton(
                  onPressed: onRequestSession,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange[700],
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text('Request Session'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
