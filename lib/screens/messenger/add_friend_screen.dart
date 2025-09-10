import 'dart:convert';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:skillhive/utils/profile_notifier.dart';
import '_messenger_screen.dart';

class AddFriendScreen extends StatefulWidget {
  const AddFriendScreen({Key? key}) : super(key: key);

  @override
  _AddFriendScreenState createState() => _AddFriendScreenState();
}

class _AddFriendScreenState extends State<AddFriendScreen> {
  final TextEditingController _searchController = TextEditingController();
  bool _loading = false;
  List<Map<String, dynamic>> _results = [];
  String _rawSearchResponse = '';
  String _errorMessage = '';
  Timer? _debounce;

  Future<void> _search() async {
    final q = _searchController.text.trim();
    if (q.isEmpty) return;
    setState(() => _loading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('jwt_token');
      String apiBase = '';
      try {
        apiBase = dotenv.env['API_BASE_URL'] ?? '';
      } catch (_) {
        apiBase = '';
      }
      final uri =
          apiBase.isNotEmpty
              ? Uri.parse(
                '$apiBase/api/user/search?q=${Uri.encodeComponent(q)}',
              )
              : Uri.parse(
                'http://localhost:3000/api/user/search?q=${Uri.encodeComponent(q)}',
              );
      final headers = <String, String>{
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };
      final resp = await http
          .get(uri, headers: headers)
          .timeout(const Duration(seconds: 5));
      // Save raw response for debugging (kept internal) and extract error/message
      _rawSearchResponse = resp.body.toString();
      _errorMessage = '';
      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        // If server returns a list of users, use it.
        if (data is List) {
          _results =
              data
                  .map<Map<String, dynamic>>(
                    (e) => Map<String, dynamic>.from(e),
                  )
                  .toList();
        } else if (data is Map) {
          // If the server returned an error object like { error: 'User not found' }
          if (data.containsKey('error') || data.containsKey('message')) {
            _errorMessage =
                (data['error'] ?? data['message'] ?? 'No users found')
                    .toString();
            _results = [];
            // clear raw response to avoid raw JSON display
            _rawSearchResponse = '';
          } else {
            // unexpected object shape
            _results = [];
          }
        } else {
          _results = [];
        }
      } else if (resp.statusCode == 401) {
        Navigator.of(context).pop();
      } else {
        // Try to parse a structured error message from the server
        try {
          final obj = jsonDecode(resp.body);
          if (obj is Map && obj.containsKey('error')) {
            _errorMessage = obj['error'].toString();
          } else if (obj is Map && obj.containsKey('message')) {
            _errorMessage = obj['message'].toString();
          } else {
            _errorMessage = 'Server returned status ${resp.statusCode}';
          }
        } catch (_) {
          _errorMessage = 'Server returned status ${resp.statusCode}';
        }
        _results = [];
      }
    } catch (e) {
      _rawSearchResponse = e.toString();
      _errorMessage = 'Error searching users: ${e.toString()}';
      _results = [];
    }
    setState(() => _loading = false);
  }

  void _onTextChanged() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) _search();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.removeListener(_onTextChanged);
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _startConversation(int userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('jwt_token');
      String apiBase = '';
      try {
        apiBase = dotenv.env['API_BASE_URL'] ?? '';
      } catch (_) {
        apiBase = '';
      }
      final uri =
          apiBase.isNotEmpty
              ? Uri.parse('$apiBase/api/conversation')
              : Uri.parse('http://localhost:3000/api/conversation');
      final headers = <String, String>{
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };
      final body = jsonEncode({'type': 'direct', 'recipient_id': userId});
      final resp = await http
          .post(uri, headers: headers, body: body)
          .timeout(const Duration(seconds: 5));
      if (resp.statusCode == 200 || resp.statusCode == 201) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder:
                (_) => ChatScreen(
                  chatTitle:
                      _results.firstWhere(
                        (r) =>
                            (r['user_id'] ?? r['id']).toString() ==
                            userId.toString(),
                      )['full_name'] ??
                      'Chat',
                  profilePic: '',
                  initialMessages: [],
                  recipientId: userId,
                ),
          ),
        );
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    _searchController.removeListener(_onTextChanged);
    _searchController.addListener(_onTextChanged);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.amber[700],
        title: const Text('Add friend'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    decoration: const InputDecoration(
                      hintText: 'Search by id, username or full name',
                    ),
                    onSubmitted: (_) => _search(),
                  ),
                ),
                IconButton(icon: const Icon(Icons.search), onPressed: _search),
              ],
            ),
          ),
          if (_loading) const LinearProgressIndicator(),
          Expanded(
            child: ListView.separated(
              itemCount: _results.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final r = _results[index];
                final uid = (r['user_id'] ?? r['id']).toString();
                final name =
                    (r['full_name'] ?? r['username'] ?? 'User').toString();
                final subtitle = r['username']?.toString() ?? '';
                return ListTile(
                  leading: FutureBuilder<String?>(
                    future: SharedPreferences.getInstance().then(
                      (p) => p.getString('user_id'),
                    ),
                    builder: (ctx, sp) {
                      final currentUserId = sp.data?.toString() ?? '';
                      final uid = (r['user_id'] ?? r['id']).toString();
                      if (currentUserId.isNotEmpty && uid == currentUserId) {
                        return ValueListenableBuilder<String?>(
                          valueListenable: ProfileNotifier.profilePic,
                          builder: (c, pic, _) {
                            if (pic != null && pic.isNotEmpty) {
                              return CircleAvatar(
                                backgroundImage: NetworkImage(pic),
                              );
                            }
                            if (r['profile_pic_url'] != null &&
                                r['profile_pic_url'].toString().isNotEmpty) {
                              return CircleAvatar(
                                backgroundImage: NetworkImage(
                                  r['profile_pic_url'].toString(),
                                ),
                              );
                            }
                            return const CircleAvatar();
                          },
                        );
                      }
                      // Other user: keep original behavior
                      if (r['profile_pic_url'] != null &&
                          r['profile_pic_url'].toString().isNotEmpty) {
                        return CircleAvatar(
                          backgroundImage: NetworkImage(
                            r['profile_pic_url'].toString(),
                          ),
                        );
                      }
                      return const CircleAvatar();
                    },
                  ),
                  title: Text(name),
                  subtitle: Text(
                    '#$uid ${subtitle.isNotEmpty ? ' • $subtitle' : ''}',
                  ),
                  trailing: ElevatedButton(
                    onPressed: () => _startConversation(int.parse(uid)),
                    child: const Text('Chat'),
                  ),
                );
              },
            ),
          ),
          // Show error message (friendly) or debug info only when needed
          if (!_loading && _errorMessage.isNotEmpty)
            Container(
              width: double.infinity,
              color: Colors.red[50],
              padding: const EdgeInsets.all(12.0),
              child: Text(
                _errorMessage,
                style: TextStyle(fontSize: 13, color: Colors.red[800]),
              ),
            ),
          // Optional lightweight debug info (kept small)
          if (!_loading &&
              _rawSearchResponse.isNotEmpty &&
              _errorMessage.isEmpty)
            Container(
              width: double.infinity,
              color: Colors.grey[100],
              padding: const EdgeInsets.all(8.0),
              child: Text(
                'Debug: server responded',
                style: TextStyle(fontSize: 12, color: Colors.grey[800]),
              ),
            ),
          if (!_loading && _results.isEmpty && _errorMessage.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12.0),
              child: Text(
                'No users found. Try searching by username, id, or full name.',
                style: TextStyle(color: Colors.grey[600]),
              ),
            ),
        ],
      ),
    );
  }
}
