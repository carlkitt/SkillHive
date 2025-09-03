import 'package:flutter/material.dart';
import 'package:skillhive/models/feedback.dart';
import 'package:skillhive/utils/image_helper.dart';

class ScreenReviews extends StatelessWidget {
  final List<FeedbackModel> reviews;
  final Map<String, String>? sessionTitles;
  const ScreenReviews({Key? key, required this.reviews, this.sessionTitles})
    : super(key: key);
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Reviews')),
      body: ListView.builder(
        itemCount: reviews.length,
        itemBuilder: (context, index) {
          final review = reviews[index];
          return ListTile(
            leading: CircleAvatar(
              backgroundImage: profileImageProvider(review.profileUrl),
              child:
                  review.profileUrl.isEmpty ? const Icon(Icons.person) : null,
            ),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(review.name),
                if (review.sessionId.isNotEmpty)
                  Text(
                    sessionTitles != null &&
                            sessionTitles!.containsKey(review.sessionId)
                        ? sessionTitles![review.sessionId]!
                        : 'Session: ${review.sessionId}',
                    style: const TextStyle(fontSize: 12, color: Colors.black54),
                  ),
              ],
            ),
            subtitle: Text(review.comment),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(
                review.rating.floor(),
                (i) => const Icon(Icons.hive, color: Colors.amber, size: 28),
              ),
            ),
          );
        },
      ),
    );
  }
}
