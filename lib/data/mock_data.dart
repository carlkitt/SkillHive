import '../models/session_info.dart';
import '../models/feedback.dart';
import '../models/tutor.dart';

final mockFeedbacks = [
  FeedbackModel.fromJson({
    'profileUrl': '',
    'name': 'Angelo',
    'helpfulCount': 16,
    'rating': 5.0,
    'comment': 'Great tutor! Very helpful and knowledgeable.',
    'date': '2025-06-23',
    'isHelpful': true,
    'tutorId': 'tutor1',
    'sessionId': 'session1',
  }),
  FeedbackModel.fromJson({
    'profileUrl': '',
    'name': 'Jong',
    'helpfulCount': 12,
    'rating': 4.0,
    'comment': 'Explains concepts clearly. Would recommend!',
    'date': '2025-06-20',
    'isHelpful': false,
    'tutorId': 'tutor1',
    'sessionId': 'session1',
  }),
  FeedbackModel.fromJson({
    'profileUrl': '',
    'name': 'Sam',
    'helpfulCount': 8,
    'rating': 5.0,
    'comment': 'Awesome session, learned a lot!',
    'date': '2025-06-15',
    'isHelpful': true,
    'tutorId': 'tutor1',
    'sessionId': 'session3',
  }),
  FeedbackModel.fromJson({
    'profileUrl': '',
    'name': 'Other Reviewer',
    'helpfulCount': 5,
    'rating': 3.0,
    'comment': 'Not bad, but could improve.',
    'date': '2025-06-18',
    'isHelpful': false,
    'tutorId': 'tutor2',
    'sessionId': 'session2',
  }),
  FeedbackModel.fromJson({
    'profileUrl': '',
    'name': 'Maria',
    'helpfulCount': 10,
    'rating': 4.0,
    'comment': 'Very patient and clear explanations.',
    'date': '2025-06-17',
    'isHelpful': true,
    'tutorId': 'tutor2',
    'sessionId': 'session2',
  }),
  FeedbackModel.fromJson({
    'profileUrl': '',
    'name': 'Leo',
    'helpfulCount': 7,
    'rating': 5.0,
    'comment': 'Helped me pass my exam!',
    'date': '2025-06-14',
    'isHelpful': true,
    'tutorId': 'tutor2',
    'sessionId': 'session5',
  }),
  FeedbackModel.fromJson({
    'profileUrl': '',
    'name': 'Anna',
    'helpfulCount': 9,
    'rating': 4.0,
    'comment': 'Good teaching style.',
    'date': '2025-06-13',
    'isHelpful': true,
    'tutorId': 'tutor3',
    'sessionId': 'session6',
  }),
  FeedbackModel.fromJson({
    'profileUrl': '',
    'name': 'Ben',
    'helpfulCount': 6,
    'rating': 3.0,
    'comment': 'Session was okay.',
    'date': '2025-06-12',
    'isHelpful': false,
    'tutorId': 'tutor3',
    'sessionId': 'session7',
  }),
  FeedbackModel.fromJson({
    'profileUrl': '',
    'name': 'Chris',
    'helpfulCount': 11,
    'rating': 5.0,
    'comment': 'Superb explanations and friendly.',
    'date': '2025-06-11',
    'isHelpful': true,
    'tutorId': 'tutor4',
    'sessionId': 'session8',
  }),
  FeedbackModel.fromJson({
    'profileUrl': '',
    'name': 'Dana',
    'helpfulCount': 4,
    'rating': 4.0,
    'comment': 'Enjoyed the session!',
    'date': '2025-06-10',
    'isHelpful': true,
    'tutorId': 'tutor4',
    'sessionId': 'session9',
  }),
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
