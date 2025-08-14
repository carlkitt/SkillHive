import 'package:flutter/material.dart';
import 'package:skillhive/models/feedback.dart';

class ScreenReviews extends StatelessWidget {
  final List<FeedbackModel> reviews;
  const ScreenReviews({Key? key, required this.reviews}) : super(key: key);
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
              backgroundImage:
                  review.profileUrl.isNotEmpty
                      ? NetworkImage(review.profileUrl)
                      : null,
              child:
                  review.profileUrl.isEmpty ? const Icon(Icons.person) : null,
            ),
            title: Text(review.name),
            subtitle: Text(review.comment),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(
                review.rating.floor(),
                (i) => const Icon(Icons.hive, color: Colors.amber, size: 18),
              ),
            ),
          );
        },
      ),
    );
  }
}
