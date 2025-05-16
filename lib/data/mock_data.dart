import '../models/session_info.dart';
import '../models/feedback.dart';
import '../models/tutor.dart';

// ...existing code...

final mockSessionInfo = SessionInfo(
  price: '₱100',
  title: 'Graphic Design (Canva, Photoshop)',
  successfulSessions: 8,
  rating: 4.3,
  ratingCount: 10,
);

final mockFeedbacks = [
  FeedbackModel(
    profileUrl: '',
    name: 'Angelo',
    helpfulCount: 16,
    rating: 5,
    comment: 'Great tutor! Very helpful and knowledgeable.',
  ),
  FeedbackModel(
    profileUrl: '',
    name: 'Jong',
    helpfulCount: 12,
    rating: 4,
    comment: 'Explains concepts clearly. Would recommend!',
  ),
];

final mockTutor = Tutor(
  profileUrl: '',
  status: 'IN SESSION',
  fullname: 'Jenna Tangogo',
  course: 'BS Information Technology, 3rd Year',
  totalRating: 4.4,
  totalSessions: 8,
  chatResponse: '80%',
);
