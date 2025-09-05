import 'package:flutter/material.dart';
import 'package:skillhive/models/tutor.dart';

/// Lightweight preview screen for tutors used in quick navigation flows.
class TutorProfilePreviewScreen extends StatelessWidget {
  final Tutor? tutor;

  const TutorProfilePreviewScreen({Key? key, this.tutor}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final name = tutor?.fullname ?? 'Tutor Profile';
    final course = tutor?.course ?? '';
    final rating = tutor?.totalRating ?? 0.0;

    return Scaffold(
      appBar: AppBar(
        title: Text(name),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 32,
                  backgroundImage:
                      tutor != null && tutor!.profileUrl.isNotEmpty
                          ? NetworkImage(tutor!.profileUrl)
                          : null,
                  child:
                      (tutor == null || tutor!.profileUrl.isEmpty)
                          ? Text(name.isNotEmpty ? name[0].toUpperCase() : '?')
                          : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (course.isNotEmpty)
                        Text(
                          course,
                          style: const TextStyle(color: Colors.grey),
                        ),
                    ],
                  ),
                ),
                Text(rating.toStringAsFixed(1)),
              ],
            ),
            const SizedBox(height: 20),
            const Text(
              'About',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              (tutor?.chatResponse.isNotEmpty == true)
                  ? tutor!.chatResponse
                  : 'No profile description available.',
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.arrow_back),
              label: const Text('Back'),
            ),
          ],
        ),
      ),
    );
  }
}
