import '../models/session_info.dart';
import '../models/feedback.dart';
import '../models/tutor.dart';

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
  availableDays: ['T', 'TH', 'F'], // <-- Added field
);

final mockStudentDb = {'20231234': 'Juan Dela Cruz', '20239876': 'Maria Clara'};

final mockUsedUsernames = {'juanbee', 'mariabee'};

// Add other mock data as needed for your app.
