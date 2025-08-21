import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:skillhive/screens/messenger/_messenger_screen.dart';

void main() {
  testWidgets('sending a message triggers persist POST', (tester) async {
    // mock SharedPreferences values
    SharedPreferences.setMockInitialValues({
      'jwt_token': 'fake-token',
      'user_id': '42',
    });

    Uri? lastPostUri;
    Map<String, dynamic>? lastPostBody;

    final mockClient = MockClient((request) async {
      if (request.method == 'POST' &&
          request.url.path.contains('/api/conversation')) {
        // respond with conversation id
        return http.Response(
          jsonEncode({'conversation_id': 99}),
          200,
          headers: {'content-type': 'application/json'},
        );
      }

      if (request.method == 'POST' &&
          request.url.path.contains('/api/message')) {
        lastPostUri = request.url;
        try {
          lastPostBody = jsonDecode(request.body) as Map<String, dynamic>;
        } catch (_) {
          lastPostBody = null;
        }
        return http.Response(
          jsonEncode({'ok': true}),
          200,
          headers: {'content-type': 'application/json'},
        );
      }

      // default
      return http.Response(
        '[]',
        200,
        headers: {'content-type': 'application/json'},
      );
    });

    final chatScreen = ChatScreen(
      chatTitle: 'Test Chat',
      profilePic: '',
      initialMessages: [],
      recipientId: 7,
      httpClient: mockClient,
    );

    await tester.pumpWidget(MaterialApp(home: chatScreen));
    await tester.pumpAndSettle();

    // enter text into the message field and tap send
    final messageText = 'Persist me';
    await tester.enterText(find.byType(TextField).first, messageText);
    await tester.pumpAndSettle();

    // tap the send FAB (icon send)
    await tester.tap(find.byIcon(Icons.send));
    await tester.pumpAndSettle();

    // verify a POST to /api/message was made and contained the message
    expect(
      lastPostUri,
      isNotNull,
      reason: 'No POST to /api/message was observed',
    );
    expect(lastPostUri!.path, contains('/api/message'));
    expect(lastPostBody, isNotNull, reason: 'POST body could not be decoded');
    expect(
      lastPostBody!['content'] ??
          lastPostBody!['text'] ??
          lastPostBody!['message'],
      isNotNull,
    );

    // assert the content included our message text
    final contentVal =
        lastPostBody!['content'] ??
        lastPostBody!['text'] ??
        lastPostBody!['message'];
    expect(contentVal.toString(), contains(messageText));

    // conversation id should have been included (we returned 99 earlier)
    expect(
      lastPostBody!['conversation_id']?.toString(),
      anyOf('99', 99.toString()),
    );
  });
}
