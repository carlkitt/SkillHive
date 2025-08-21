import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:skillhive/screens/messenger/_messenger_screen.dart';

void main() {
  testWidgets('loads conversation messages and displays them', (tester) async {
    // mock SharedPreferences values
    SharedPreferences.setMockInitialValues({
      'jwt_token': 'fake-token',
      'user_id': '42',
    });

    // prepare mock HTTP client that returns a list of messages
    final mockClient = MockClient((request) async {
      // return a JSON array similar to backend GET /api/message
      final body = jsonEncode([
        {
          'id': 1,
          'from_user_id': 42,
          'to_user_id': 7,
          'content': 'Hello from 42',
          'created_at': DateTime.now().toIso8601String(),
        },
        {
          'id': 2,
          'from_user_id': 7,
          'to_user_id': 42,
          'content': 'Reply from 7',
          'created_at':
              DateTime.now().subtract(Duration(minutes: 1)).toIso8601String(),
        },
      ]);
      return http.Response(
        body,
        200,
        headers: {'content-type': 'application/json'},
      );
    });

    // initialMessages must be provided; we'll pass empty to force loading
    final chatScreen = ChatScreen(
      chatTitle: 'Test Chat',
      profilePic: '',
      initialMessages: [],
      recipientId: 7,
      httpClient: mockClient,
    );

    await tester.pumpWidget(MaterialApp(home: chatScreen));

    // allow initState async operations to run
    await tester.pumpAndSettle();

    // verify that the messages from mockClient are displayed
    expect(find.text('Hello from 42'), findsOneWidget);
    expect(find.text('Reply from 7'), findsOneWidget);
  });
}
