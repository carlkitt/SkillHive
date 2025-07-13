import '../models/session_info.dart';
import '../models/feedback.dart';
import '../models/tutor.dart';

final mockSessionInfo = SessionInfo(
  id: 'session1',
  price: '₱100',
  title: 'Graphic Design (Canva, Photoshop)',
  successfulSessions: 8,
  rating: 4.3,
  ratingCount: 10,
);

final mockSessionInfo2 = SessionInfo(
  id: 'session2',
  price: '₱100',
  title: 'Java Fundamentals',
  successfulSessions: 12,
  rating: 4.7,
  ratingCount: 15,
);

final mockSessionInfo3 = SessionInfo(
  id: 'session3',
  price: '₱100',
  title: 'SQL and Database Development',
  successfulSessions: 6,
  rating: 4.5,
  ratingCount: 8,
);

final mockSessionInfo4 = SessionInfo(
  id: 'session4',
  price: '₱100',
  title: 'PHP Backend Development',
  successfulSessions: 10,
  rating: 4.6,
  ratingCount: 11,
);
final mockFeedbacks = [
  // tutor1
  FeedbackModel(
    profileUrl: '',
    name: 'Angelo',
    helpfulCount: 16,
    rating: 5,
    comment: 'Great tutor! Very helpful and knowledgeable.',
    date: DateTime(2025, 6, 23),
    isHelpful: true,
    tutorId: 'tutor1',
    sessionId: 'session1',
  ),
  FeedbackModel(
    profileUrl: '',
    name: 'Jong',
    helpfulCount: 12,
    rating: 4,
    comment: 'Explains concepts clearly. Would recommend!',
    date: DateTime(2025, 6, 20),
    isHelpful: false,
    tutorId: 'tutor1',
    sessionId: 'session1',
  ),
  FeedbackModel(
    profileUrl: '',
    name: 'Sam',
    helpfulCount: 8,
    rating: 5,
    comment: 'Awesome session, learned a lot!',
    date: DateTime(2025, 6, 15),
    isHelpful: true,
    tutorId: 'tutor1',
    sessionId: 'session3',
  ),
  // tutor2
  FeedbackModel(
    profileUrl: '',
    name: 'Other Reviewer',
    helpfulCount: 5,
    rating: 3,
    comment: 'Not bad, but could improve.',
    date: DateTime(2025, 6, 18),
    isHelpful: false,
    tutorId: 'tutor2',
    sessionId: 'session2',
  ),
  FeedbackModel(
    profileUrl: '',
    name: 'Maria',
    helpfulCount: 10,
    rating: 4,
    comment: 'Very patient and clear explanations.',
    date: DateTime(2025, 6, 17),
    isHelpful: true,
    tutorId: 'tutor2',
    sessionId: 'session2',
  ),
  FeedbackModel(
    profileUrl: '',
    name: 'Leo',
    helpfulCount: 7,
    rating: 5,
    comment: 'Helped me pass my exam!',
    date: DateTime(2025, 6, 14),
    isHelpful: true,
    tutorId: 'tutor2',
    sessionId: 'session5',
  ),
  // tutor3
  FeedbackModel(
    profileUrl: '',
    name: 'Anna',
    helpfulCount: 9,
    rating: 4,
    comment: 'Good teaching style.',
    date: DateTime(2025, 6, 13),
    isHelpful: true,
    tutorId: 'tutor3',
    sessionId: 'session6',
  ),
  FeedbackModel(
    profileUrl: '',
    name: 'Ben',
    helpfulCount: 6,
    rating: 3,
    comment: 'Session was okay.',
    date: DateTime(2025, 6, 12),
    isHelpful: false,
    tutorId: 'tutor3',
    sessionId: 'session7',
  ),
  // tutor4
  FeedbackModel(
    profileUrl: '',
    name: 'Chris',
    helpfulCount: 11,
    rating: 5,
    comment: 'Superb explanations and friendly.',
    date: DateTime(2025, 6, 11),
    isHelpful: true,
    tutorId: 'tutor4',
    sessionId: 'session8',
  ),
  FeedbackModel(
    profileUrl: '',
    name: 'Dana',
    helpfulCount: 4,
    rating: 4,
    comment: 'Enjoyed the session!',
    date: DateTime(2025, 6, 10),
    isHelpful: true,
    tutorId: 'tutor4',
    sessionId: 'session9',
  ),
];

final mockTutor = Tutor(
  id: 'tutor1',
  profileUrl: '',
  status: 'IN SESSION',
  fullname: 'Jenna Tangogo',
  course: 'BS Information Technology, 3rd Year',
  totalRating: 4.4,
  totalSessions: 8,
  chatResponse: '80%',
  availableDays: ['T', 'TH', 'F'],
);

final mockTutor2 = Tutor(
  id: 'tutor2',
  profileUrl: '',
  status: 'AVAILABLE',
  fullname: 'Miguel Santos',
  course: 'BS Computer Science, 2nd Year',
  totalRating: 4.7,
  totalSessions: 12,
  chatResponse: '90%',
  availableDays: ['M', 'W', 'F'],
);

final mockTutor3 = Tutor(
  id: 'tutor3',
  profileUrl: '',
  status: 'OFFLINE',
  fullname: 'Maria Lopez',
  course: 'BS Mathematics, 4th Year',
  totalRating: 4.2,
  totalSessions: 15,
  chatResponse: '75%',
  availableDays: ['T', 'TH', 'SAT'],
);

final mockTutor4 = Tutor(
  id: 'tutor4',
  profileUrl: '',
  status: 'IN SESSION',
  fullname: 'Carlos Reyes',
  course: 'BS Physics, 1st Year',
  totalRating: 4.8,
  totalSessions: 6,
  chatResponse: '85%',
  availableDays: ['M', 'W', 'F', 'SUN'],
);

final mockStudentDb = {'20231234': 'Juan Dela Cruz', '20239876': 'Maria Clara'};

final mockUsedUsernames = {'juanbee', 'mariabee'};

// Add other mock data as needed for your app.
