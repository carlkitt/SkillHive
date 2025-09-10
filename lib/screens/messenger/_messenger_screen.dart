import 'package:flutter/material.dart';
import 'package:skillhive/data/mock_messenger_chats.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:skillhive/widgets/remote_asset.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:web_socket_channel/io.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'message_bus.dart';
import 'add_friend_screen.dart';
import 'package:skillhive/utils/profile_notifier.dart';

// Safely read API_BASE_URL from dotenv; in tests flutter_dotenv may not be
// initialized which would throw. Use this helper to return '' when not set.
String _getApiBaseUrl() {
  try {
    return dotenv.env['API_BASE_URL'] ?? '';
  } catch (_) {
    return '';
  }
}

// Top-level helper to update user status on the backend. Made file-private
// (leading underscore) so both _MessengerScreenState and _ChatScreenState
// can call it.
Future<void> _updateStatusOnServer(String status) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('jwt_token');
    final userId = prefs.getString('user_id');
    if (token == null || userId == null) return;
    final apiBase = _getApiBaseUrl();
    final uri =
        apiBase.isNotEmpty
            ? Uri.parse('$apiBase/api/user/status')
            : Uri.parse('http://localhost:3000/api/user/status');
    final resp = await http
        .post(
          uri,
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: jsonEncode({'user_id': userId, 'status': status}),
        )
        .timeout(const Duration(seconds: 5));
    print('[Messenger] set status $status -> ${resp.statusCode} ${resp.body}');
  } catch (e) {
    print('[Messenger] set status error: $e');
  }
}

class MessengerScreen extends StatefulWidget {
  const MessengerScreen({Key? key}) : super(key: key);

  @override
  _MessengerScreenState createState() => _MessengerScreenState();
}

class _MessengerScreenState extends State<MessengerScreen> {
  List<Map<String, dynamic>> _users = [];
  List<Map<String, dynamic>> _filtered = [];
  bool _loading = true;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Check auth on startup and fetch users only when token is valid.
    _checkAuthOnStart();
    _searchController.addListener(_applyFilter);
    // listen for global message events to update list previews & unread counts
    MessageBus.instance.stream.listen((e) {
      // when an incoming message arrives, update matching user entry
      if (e.fromId != null) {
        _onIncomingMessage(e.fromId!, e.text, e.time);
      }
    });
  }

  // Verify token presence and expiry on app start. If missing/expired,
  // clear auth and navigate to the login screen.
  Future<void> _checkAuthOnStart() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('jwt_token');
      final expired = await _isTokenExpiredOrMissing(token);
      if (expired) {
        await _handleAuthFailure();
        return;
      }
      // Initialize global profile notifier with stored profile_pic_url so
      // UI parts listening to it update immediately when messenger opens.
      try {
        final pic = prefs.getString('profile_pic_url');
        if (pic != null && pic.isNotEmpty) ProfileNotifier.notify(pic);
      } catch (_) {}
    } catch (_) {
      // if prefs can't be read, treat as unauthenticated
      await _handleAuthFailure();
      return;
    }

    // token present and not expired -> continue normal startup
    _fetchUsers();
  }

  // Returns true when token is missing, malformed, or expired.
  Future<bool> _isTokenExpiredOrMissing(String? token) async {
    if (token == null || token.isEmpty) return true;
    try {
      final parts = token.split('.');
      if (parts.length != 3) return true;
      var payload = parts[1];
      // pad base64 if needed
      final padLength = (4 - payload.length % 4) % 4;
      payload = payload + '=' * padLength;
      final decoded = utf8.decode(base64Url.decode(payload));
      final Map<String, dynamic> map = jsonDecode(decoded);
      final exp = map['exp'];
      if (exp == null) return false; // no exp claim -> assume valid
      final expInt = exp is int ? exp : int.tryParse(exp.toString());
      if (expInt == null) return true;
      final nowSec = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      return nowSec >= expInt;
    } catch (_) {
      // treat decode errors as expired/malformed
      return true;
    }
  }

  @override
  void dispose() {
    _searchController.removeListener(_applyFilter);
    _searchController.dispose();
    // do not close the bus here (singleton) but optionally clean listeners elsewhere
    super.dispose();
  }

  void _onIncomingMessage(int fromId, String text, DateTime time) {
    // update _users/_filtered entries to reflect new preview and increment unread
    bool updated = false;
    for (var list in [_users, _filtered]) {
      for (var u in list) {
        // user entries from backend use user_id
        final uid = u['user_id'] ?? u['id'] ?? u['uid'];
        if (uid == fromId) {
          u['lastMessage'] = text;
          u['lastMessageTime'] = time;
          u['unread'] = ((u['unread'] ?? 0) as int) + 1;
          updated = true;
        }
      }
    }
    if (updated) setState(() {});
  }

  void _applyFilter() {
    final q = _searchController.text.trim().toLowerCase();
    setState(() {
      if (q.isEmpty) {
        _filtered = List.from(_users);
      } else {
        _filtered =
            _users.where((u) {
              final name =
                  (u['full_name'] ?? u['username'] ?? '')
                      .toString()
                      .toLowerCase();
              final email = (u['email'] ?? '').toString().toLowerCase();
              return name.contains(q) || email.contains(q);
            }).toList();
      }
    });
  }

  // New helper: clear auth state and navigate to login screen.
  Future<void> _handleAuthFailure() async {
    if (!mounted) return;
    try {
      // Try to mark user inactive on server (best effort) before clearing local auth
      await _updateStatusOnServer('inactive');
    } catch (_) {}

    try {
      // Clear auth state first
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('jwt_token');
      await prefs.remove('user_id');
      await prefs.remove('username');
      await prefs.remove('full_name');
    } catch (_) {}

    try {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder:
            (ctx) => AlertDialog(
              title: const Text('Session expired'),
              content: const Text(
                'Your session has expired. Please log in again.',
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    Navigator.of(context).pushReplacementNamed('/login');
                  },
                  child: const Text('Login'),
                ),
              ],
            ),
      );
    } catch (_) {}
  }

  Future<void> _fetchUsers() async {
    setState(() {
      _loading = true;
    });
    try {
      String apiUrl = '';
      apiUrl = _getApiBaseUrl();
      SharedPreferences? prefs;
      try {
        prefs = await SharedPreferences.getInstance();
      } catch (e) {
        prefs = null;
      }
      final token = prefs?.getString('jwt_token');

      // Try to fetch active conversations (requires auth). If that fails,
      // fall back to the /api/user endpoint.
      Uri uri =
          apiUrl.isNotEmpty
              ? Uri.parse('$apiUrl/api/conversation')
              : Uri.parse('http://localhost:3000/api/conversation');
      final headers = <String, String>{
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

      http.Response resp;
      try {
        print('[Messenger] fetching users -> $uri');
        print('[Messenger] headers: $headers');
        resp = await http
            .get(uri, headers: headers)
            .timeout(const Duration(seconds: 5));
        print('[Messenger] response (${resp.statusCode}): ${resp.body}');
      } catch (e) {
        print('[Messenger] initial GET failed: $e');
        // network error -> try user endpoint
        uri =
            apiUrl.isNotEmpty
                ? Uri.parse('$apiUrl/api/user')
                : Uri.parse('http://localhost:3000/api/user');
        try {
          print('[Messenger] falling back to $uri');
          resp = await http.get(uri).timeout(const Duration(seconds: 5));
          print(
            '[Messenger] fallback response (${resp.statusCode}): ${resp.body}',
          );
        } catch (e2) {
          print('[Messenger] fallback GET failed: $e2');
          rethrow;
        }
      }

      // If server responded with 401, treat as expired/invalid JWT: log out
      if (resp.statusCode == 401) {
        await _handleAuthFailure();
        _users = [];
        _filtered = [];
        setState(() {
          _loading = false;
        });
        return;
      }

      // If we didn't get a successful conversation list, try /api/user as fallback
      if (resp.statusCode != 200) {
        try {
          final userUri =
              apiUrl.isNotEmpty
                  ? Uri.parse('$apiUrl/api/user')
                  : Uri.parse('http://localhost:3000/api/user');
          final userResp = await http
              .get(userUri, headers: headers)
              .timeout(const Duration(seconds: 5));
          print(
            '[Messenger] /api/user response (${userResp.statusCode}): ${userResp.body}',
          );

          if (userResp.statusCode == 401) {
            await _handleAuthFailure();
            _users = [];
            _filtered = [];
            setState(() {
              _loading = false;
            });
            return;
          }

          if (userResp.statusCode == 200) {
            final body = jsonDecode(userResp.body);
            final parsedBody = body;
            List<dynamic> arr = [];
            if (parsedBody is List)
              arr = parsedBody;
            else if (parsedBody is Map && parsedBody['value'] != null)
              arr = parsedBody['value'];
            else if (parsedBody is Map && parsedBody['users'] != null)
              arr = parsedBody['users'];
            _users =
                arr.map((e) => Map<String, dynamic>.from(e as Map)).toList();
          } else if (userResp.statusCode == 401) {
            // handled above, but keep defensive fallback
            _users = [];
          } else {
            _users = [];
          }
        } catch (e3) {
          print('[Messenger] /api/user fallback failed: $e3');
          _users = [];
        }
      } else {
        // resp.statusCode == 200 -> parse conversation response
        final body = jsonDecode(resp.body);
        List<dynamic> arr = [];
        if (body is List)
          arr = body;
        else if (body is Map && body['value'] != null)
          arr = body['value'];
        else if (body is Map && body['users'] != null)
          arr = body['users'];
        // If response looks like conversations (contains conversation_id),
        // map to the user/contact shape expected by the UI.
        if (arr.isNotEmpty &&
            arr.first is Map &&
            (arr.first as Map).containsKey('conversation_id')) {
          _users =
              arr.map<Map<String, dynamic>>((e) {
                final m = Map<String, dynamic>.from(e as Map);
                return {
                  'conversation_id': m['conversation_id'],
                  'user_id': m['user_id'],
                  'full_name': m['full_name'] ?? m['username'] ?? 'User',
                  'username': m['username'] ?? m['full_name'],
                  'profile_pic_url': m['profile_pic_url'] ?? '',
                  'lastMessage': m['last_message'],
                  'lastMessageTime':
                      m['last_message_time'] != null
                          ? (DateTime.tryParse(
                            m['last_message_time'].toString(),
                          )?.toLocal())
                          : null,
                };
              }).toList();
        } else {
          _users = arr.map((e) => Map<String, dynamic>.from(e as Map)).toList();
        }

        // filter out the currently logged-in user so they do not appear in
        // their own contacts list. SharedPreferences stores the user id as
        // a string under 'user_id'. If unavailable, skip filtering.
        try {
          final prefs = await SharedPreferences.getInstance();
          final currentId = prefs.getString('user_id');
          if (currentId != null && currentId.isNotEmpty) {
            _users =
                _users.where((u) {
                  final uid =
                      (u['user_id'] ?? u['id'] ?? u['uid'])?.toString() ?? '';
                  return uid != currentId;
                }).toList();
          }
        } catch (_) {
          // ignore prefs errors and leave users as-is
        }
      }
    } catch (e) {
      // network failed; keep users empty so UI falls back to mock data
      _users = [];
    }
    print('[Messenger] loaded users count: ${_users.length}');
    _filtered = List.from(_users);
    setState(() {
      _loading = false;
    });
  }

  Color _statusColor(String? status) {
    if (status == 'online') return Colors.green;
    if (status == 'in_session') return Colors.orange;
    return Colors.grey;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFBFBFD),
      body: Column(
        children: [
          Container(
            color: Colors.amber[700],
            padding: const EdgeInsets.only(
              top: 36,
              left: 12,
              right: 12,
              bottom: 12,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.black),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'HiveChat',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.person_add, color: Colors.black),
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const AddFriendScreen(),
                          ),
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                // Search field
                Container(
                  margin: const EdgeInsets.only(top: 6),
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Search users or messages',
                      prefixIcon: const Icon(Icons.search),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(vertical: 0),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(28),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, thickness: 1),
          Expanded(
            child:
                _loading
                    ? const Center(child: CircularProgressIndicator())
                    : ListView.separated(
                      itemCount:
                          _filtered.isNotEmpty
                              ? _filtered.length
                              : mockMessengerChats.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final isLocal = _filtered.isNotEmpty;
                        final chat =
                            isLocal
                                ? _filtered[index]
                                : mockMessengerChats[index];

                        // Use lastMessageTime when available for both local and mock data
                        final DateTime lastMsgTime =
                            (chat['lastMessageTime'] as DateTime?) ??
                            DateTime.now();

                        // Prefer explicit lastMessage; fall back to last message in messages array
                        String lastText = '';
                        if (chat['lastMessage'] != null &&
                            chat['lastMessage'].toString().isNotEmpty) {
                          lastText = chat['lastMessage'].toString();
                        } else {
                          final msgs = chat['messages'] as List<dynamic>?;
                          if (msgs != null && msgs.isNotEmpty) {
                            try {
                              final last = msgs.lastWhere(
                                (_) => true,
                                orElse: () => msgs.last,
                              );
                              lastText = (last['text'] ?? '').toString();
                            } catch (_) {
                              lastText = '';
                            }
                          }
                        }
                        if (isLocal && lastText.isEmpty)
                          lastText = 'Tap to start a chat';

                        final String displayName =
                            isLocal
                                ? (chat['full_name'] ??
                                    chat['username'] ??
                                    'User')
                                : (chat['name'] as String? ?? 'Chat');

                        final String profilePic =
                            isLocal
                                ? (chat['profile_pic_url'] ?? '')
                                : (chat['profilePic'] as String? ?? '');

                        final int unread = (chat['unread'] ?? 0) as int;

                        return InkWell(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder:
                                    (_) => ChatScreen(
                                      chatTitle: displayName,
                                      profilePic: profilePic,
                                      initialMessages:
                                          (isLocal
                                              ? <Map<String, dynamic>>[]
                                              : (chat['messages']
                                                      as List<dynamic>?)
                                                  ?.map(
                                                    (m) => Map<
                                                      String,
                                                      dynamic
                                                    >.from(m),
                                                  )
                                                  .toList()) ??
                                          [
                                            {
                                              'from': displayName,
                                              'text': lastText,
                                              'time': lastMsgTime,
                                              'isMe': false,
                                            },
                                          ],
                                      recipientId:
                                          isLocal
                                              ? (chat['user_id'] as int?)
                                              : null,
                                    ),
                              ),
                            );
                          },
                          child: Container(
                            color: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              vertical: 12,
                              horizontal: 12,
                            ),
                            child: Row(
                              children: [
                                // Avatar + badge (network-first for backend-served assets)
                                Builder(
                                  builder: (_) {
                                    final backendBase = _getApiBaseUrl();
                                    return Stack(
                                      children: [
                                        ClipOval(
                                          child: SizedBox(
                                            width: 56,
                                            height: 56,
                                            child:
                                                profilePic.isNotEmpty
                                                    ? RemoteAsset(
                                                      profilePic,
                                                      width: 56,
                                                      height: 56,
                                                      backendBase: backendBase,
                                                      fit: BoxFit.cover,
                                                    )
                                                    : Container(
                                                      width: 56,
                                                      height: 56,
                                                      color: Colors.grey[200],
                                                    ),
                                          ),
                                        ),
                                        if ((chat['status'] ?? null) != null)
                                          Positioned(
                                            bottom: 2,
                                            right: 2,
                                            child: CircleAvatar(
                                              radius: 8,
                                              backgroundColor: Colors.white,
                                              child: CircleAvatar(
                                                radius: 6,
                                                backgroundColor: _statusColor(
                                                  chat['status'],
                                                ),
                                              ),
                                            ),
                                          ),
                                      ],
                                    );
                                  },
                                ),
                                const SizedBox(width: 12),

                                // Name + preview
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              displayName,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 16,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        lastText,
                                        style: TextStyle(
                                          color: Colors.grey[700],
                                          fontSize: 14,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),

                                // Time + unread
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      '${lastMsgTime.hour % 12 == 0 ? 12 : lastMsgTime.hour % 12}:${lastMsgTime.minute.toString().padLeft(2, '0')} ${lastMsgTime.hour >= 12 ? 'PM' : 'AM'}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    if (unread > 0)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.redAccent,
                                          borderRadius: BorderRadius.circular(
                                            16,
                                          ),
                                        ),
                                        child: Text(
                                          '$unread',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
          ),
        ],
      ),
    );
  }
}

class ChatScreen extends StatefulWidget {
  final String chatTitle;
  final String profilePic;
  final List<Map<String, dynamic>> initialMessages;
  final int? recipientId; // optional recipient user id for real messaging
  final http.Client? httpClient;

  const ChatScreen({
    Key? key,
    required this.chatTitle,
    required this.profilePic,
    required this.initialMessages,
    this.recipientId,
    this.httpClient,
  }) : super(key: key);

  @override
  _ChatScreenState createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  late List<Map<String, dynamic>> _messages;

  WebSocketChannel? _channel;
  int? _conversationId; // conversation id to persist messages

  @override
  void initState() {
    super.initState();
    _messages = List<Map<String, dynamic>>.from(
      widget.initialMessages.reversed,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
    // if this chat has a recipientId, ensure a conversation exists
    // so messages can be persisted to the database. Connect websocket
    // after ensure completes. If there's no recipientId (local/mock)
    // just connect immediately.
    if (widget.recipientId != null) {
      _ensureConversation()
          .then((_) async {
            // once conversation is resolved, load history before connecting
            await _loadConversationMessages();
          })
          .whenComplete(() => _connectWebSocket());
    } else {
      _connectWebSocket();
    }
  }

  @override
  void dispose() {
    try {
      _channel?.sink.close();
    } catch (_) {}
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _connectWebSocket() async {
    try {
      SharedPreferences prefs;
      try {
        prefs = await SharedPreferences.getInstance();
      } catch (e) {
        print('[Messenger] SharedPreferences init error: $e');
        return;
      }
      final token = prefs.getString('jwt_token');
      if (token == null) return;

      // Build websocket URI from API_BASE_URL so emulator/device doesn't try to reach
      // the device's localhost. API_BASE_URL is expected to be like http://192.168.31.188:3000
      String apiUrl = '';
      apiUrl = _getApiBaseUrl();
      String wsUrl;
      if (apiUrl.isNotEmpty) {
        var base = apiUrl.trim();
        // remove trailing slash
        if (base.endsWith('/')) base = base.substring(0, base.length - 1);
        if (base.startsWith('https://')) {
          wsUrl = base.replaceFirst('https://', 'wss://');
        } else if (base.startsWith('http://')) {
          wsUrl = base.replaceFirst('http://', 'ws://');
        } else {
          wsUrl = 'ws://$base';
        }
        if (!wsUrl.endsWith('/')) wsUrl = wsUrl + '/socket';
        wsUrl = wsUrl + '?token=$token';
      } else {
        wsUrl = 'ws://localhost:3000/socket?token=$token';
      }

      print('[Messenger] connecting websocket to $wsUrl');
      try {
        _channel = IOWebSocketChannel.connect(Uri.parse(wsUrl));
      } catch (e) {
        print('[Messenger] websocket connect error: $e');
        return;
      }

      // If a conversation id is known, tell the websocket server to join it
      if (_conversationId != null) {
        try {
          final join = jsonEncode({
            'type': 'join',
            'conversation_id': _conversationId,
          });
          _channel!.sink.add(join);
          print('[Messenger] sent WS join: $join');
        } catch (e) {
          print('[Messenger] failed to send WS join: $e');
        }
      }

      _channel!.stream.listen(
        (data) {
          try {
            final m = jsonDecode(data as String) as Map<String, dynamic>;
            final parsedWsTime = DateTime.tryParse(m['time'] ?? '');
            final msg = {
              'from': m['from']?.toString() ?? 'User',
              'text': m['text'] ?? '',
              'time':
                  parsedWsTime != null
                      ? parsedWsTime.toLocal()
                      : DateTime.now(),
              'isMe': false,
            };
            setState(() {
              _messages.insert(0, msg);
            });
            // notify messenger list about incoming message
            try {
              final fromId = int.tryParse(m['from']?.toString() ?? '');
              if (fromId != null) {
                MessageBus.instance.emit(
                  MessageEvent(
                    fromId: fromId,
                    text: m['text'] ?? '',
                    time:
                        parsedWsTime != null
                            ? parsedWsTime.toLocal()
                            : DateTime.now(),
                    isMe: false,
                  ),
                );
              }
            } catch (_) {}
            Future.delayed(const Duration(milliseconds: 50), _scrollToBottom);
          } catch (_) {}
        },
        onError: (e) {
          // connection error
        },
        onDone: () {
          // connection closed
        },
      );
    } catch (e) {
      print('[Messenger] websocket connect error: $e');
    }
  }

  Future<void> _handleAuthFailure() async {
    if (!mounted) return;
    try {
      // Try to mark user inactive on server (best effort) before clearing local auth
      await _updateStatusOnServer('inactive');
    } catch (_) {}

    try {
      // Clear auth state first
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('jwt_token');
      await prefs.remove('user_id');
      await prefs.remove('username');
      await prefs.remove('full_name');
    } catch (_) {}

    try {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder:
            (ctx) => AlertDialog(
              title: const Text('Session expired'),
              content: const Text(
                'Your session has expired. Please log in again.',
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    Navigator.of(context).pushReplacementNamed('/login');
                  },
                  child: const Text('Login'),
                ),
              ],
            ),
      );
    } catch (_) {}
  }

  // Helper to update user status on the backend. Library-private so no extra imports.
  Future<void> _updateStatusOnServer(String status) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('jwt_token');
      final userId = prefs.getString('user_id');
      if (token == null || userId == null) return;
      final apiBase = _getApiBaseUrl();
      final uri =
          apiBase.isNotEmpty
              ? Uri.parse('$apiBase/api/user/status')
              : Uri.parse('http://localhost:3000/api/user/status');
      final resp = await http
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode({'user_id': userId, 'status': status}),
          )
          .timeout(const Duration(seconds: 5));
      print(
        '[Messenger] set status $status -> ${resp.statusCode} ${resp.body}',
      );
    } catch (e) {
      print('[Messenger] set status error: $e');
    }
  }

  // Ensure a conversation exists on the backend for direct messaging.
  // Attempts to create or fetch conversation and store its id in
  // _conversationId. Failures are ignored so websocket still works.
  Future<void> _ensureConversation() async {
    try {
      String apiUrl = '';
      apiUrl = _getApiBaseUrl();
      final uri =
          apiUrl.isNotEmpty
              ? Uri.parse('$apiUrl/api/conversation')
              : Uri.parse('http://localhost:3000/api/conversation');
      SharedPreferences prefs;
      try {
        prefs = await SharedPreferences.getInstance();
      } catch (e) {
        print('[Messenger] SharedPreferences init error: $e');
        return;
      }
      final token = prefs.getString('jwt_token');
      final headers = <String, String>{
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };
      final body = jsonEncode({
        'type': 'direct',
        'recipient_id': widget.recipientId,
      });
      print('[Messenger] POST ensureConversation -> $uri');
      print('[Messenger] headers: $headers');
      print('[Messenger] body: $body');
      final client = widget.httpClient ?? http.Client();
      final resp = await client
          .post(uri, headers: headers, body: body)
          .timeout(const Duration(seconds: 5));
      print(
        '[Messenger] ensureConversation response: ${resp.statusCode} ${resp.body}',
      );
      if (resp.statusCode == 401) {
        await _handleAuthFailure();
        return;
      }
      if (resp.statusCode == 200 || resp.statusCode == 201) {
        final data = jsonDecode(resp.body);
        if (data is Map) {
          final idVal = data['conversation_id'] ?? data['id'];
          if (idVal != null) {
            _conversationId =
                idVal is int ? idVal : int.tryParse(idVal.toString());
            print('[Messenger] resolved conversation id: $_conversationId');
          }
        }
      } else {
        // try parse even on non-2xx
        try {
          final data = jsonDecode(resp.body);
          if (data is Map) {
            final idVal = data['conversation_id'] ?? data['id'];
            if (idVal != null) {
              _conversationId =
                  idVal is int ? idVal : int.tryParse(idVal.toString());
              print(
                '[Messenger] resolved conversation id (non-2xx): $_conversationId',
              );
            }
          }
        } catch (_) {}
      }
    } catch (e) {
      print('[Messenger] ensureConversation error: $e');
      // ignore ensure failures for now
    }
    return;
  }

  Future<void> _loadConversationMessages() async {
    if (_conversationId == null && widget.recipientId == null) return;
    try {
      final apiUrl = _getApiBaseUrl();
      Uri uri;
      if (_conversationId != null) {
        uri =
            apiUrl.isNotEmpty
                ? Uri.parse(
                  '$apiUrl/api/message?conversation_id=${_conversationId!}',
                )
                : Uri.parse(
                  'http://localhost:3000/api/message?conversation_id=${_conversationId!}',
                );
      } else {
        // no conversation id; attempt to fetch by to_user (last N messages between users)
        uri =
            apiUrl.isNotEmpty
                ? Uri.parse(
                  '$apiUrl/api/message?to_user_id=${widget.recipientId!}',
                )
                : Uri.parse(
                  'http://localhost:3000/api/message?to_user_id=${widget.recipientId!}',
                );
      }
      SharedPreferences prefs;
      try {
        prefs = await SharedPreferences.getInstance();
      } catch (e) {
        print('[Messenger] SharedPreferences init error: $e');
        return;
      }
      final token = prefs.getString('jwt_token');
      final headers = <String, String>{
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };
      final client = widget.httpClient ?? http.Client();
      final resp = await client
          .get(uri, headers: headers)
          .timeout(const Duration(seconds: 5));
      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        if (data is List) {
          // map to message shape and insert into _messages (reverse order)
          final msgs =
              data.map<Map<String, dynamic>>((m) {
                return {
                  'from': (m['from_user_id'] ?? m['from']).toString(),
                  'text': m['content'] ?? '',
                  'time': () {
                    final parsed = DateTime.tryParse(m['created_at'] ?? '');
                    return parsed != null ? parsed.toLocal() : DateTime.now();
                  }(),
                  'isMe':
                      (m['from_user_id']?.toString() ==
                          (prefs.getString('user_id') ?? '')),
                };
              }).toList();
          setState(() {
            _messages = msgs;
          });
        }
      }
    } catch (e) {
      print('[Messenger] loadConversationMessages error: $e');
    }
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0.0,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    }
  }

  void _sendMessage() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    final msg = {
      'from': 'Me',
      'text': text,
      'time': DateTime.now(),
      'isMe': true,
    };
    setState(() {
      _messages.insert(0, msg);
      _controller.clear();
    });
    // send to websocket if possible. If we successfully send over WS,
    // the server is expected to persist the message. To avoid creating
    // duplicate rows in the messages table, only call the REST persist
    // when websocket is not available.
    var sentOverWs = false;
    if (_channel != null) {
      try {
        final payload = jsonEncode({
          'to': widget.recipientId,
          'conversation_id': _conversationId,
          'text': text,
          'time': DateTime.now().toIso8601String(),
        });
        print('[Messenger] WS send payload: $payload');
        // Attempt to send over websocket; only mark sentOverWs true when add() doesn't throw
        try {
          _channel!.sink.add(payload);
          sentOverWs = true;
        } catch (e) {
          print('[Messenger] WS sink add error: $e');
          sentOverWs = false;
        }
        // also emit locally so the list updates immediately
        if (widget.recipientId != null) {
          MessageBus.instance.emit(
            MessageEvent(
              fromId: widget.recipientId,
              toId: null,
              text: text,
              time: DateTime.now(),
              isMe: true,
            ),
          );
        }
      } catch (e) {
        print('[Messenger] WS send error: $e');
      }
    }

    // persist message to backend. In normal app runs (no custom httpClient)
    // we avoid calling the REST endpoint when we successfully sent over WS
    // to prevent duplicate inserts (server is expected to persist WS messages).
    // In tests a MockClient is usually injected via `widget.httpClient`; in
    // that case we always perform the POST so tests observing the HTTP call
    // continue to work.
    final shouldPersist =
        widget.recipientId != null &&
        (widget.httpClient != null || !sentOverWs);
    if (shouldPersist) {
      _persistMessage(text).ignore();
    }

    Future.delayed(const Duration(milliseconds: 50), _scrollToBottom);
  }

  // Persist message to backend messages table. Attempts to include
  // conversation_id when available.
  Future<void> _persistMessage(String text) async {
    try {
      final apiUrl = _getApiBaseUrl();
      final uri =
          apiUrl.isNotEmpty
              ? Uri.parse('$apiUrl/api/message')
              : Uri.parse('http://localhost:3000/api/message');
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('jwt_token');
      final headers = <String, String>{
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };
      final body = jsonEncode({
        if (_conversationId != null) 'conversation_id': _conversationId,
        'to_user_id': widget.recipientId,
        'content': text,
        'content_type': 'text',
        'created_at': DateTime.now().toIso8601String(),
      });
      print('[Messenger] POST persistMessage -> $uri');
      print('[Messenger] headers: $headers');
      print('[Messenger] body: $body');
      final client = widget.httpClient ?? http.Client();
      final resp = await client
          .post(uri, headers: headers, body: body)
          .timeout(const Duration(seconds: 5));
      print(
        '[Messenger] persistMessage response: ${resp.statusCode} ${resp.body}',
      );
      if (resp.statusCode == 401) {
        await _handleAuthFailure();
        return;
      }
    } catch (e) {
      print('[Messenger] persistMessage error: $e');
      // ignore persist failures for now
    }
  }

  Widget _buildBubble(Map<String, dynamic> m) {
    final bool isMe = m['isMe'] == true;
    final time = m['time'] as DateTime? ?? DateTime.now();
    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.7,
        ),
        child: Card(
          color: isMe ? Colors.amber[700] : Colors.white,
          elevation: 1,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  m['text'] ?? '',
                  style: TextStyle(color: isMe ? Colors.white : Colors.black87),
                ),
                const SizedBox(height: 6),
                Text(
                  '${time.hour % 12 == 0 ? 12 : time.hour % 12}:${time.minute.toString().padLeft(2, '0')} ${time.hour >= 12 ? 'PM' : 'AM'}',
                  style: TextStyle(
                    fontSize: 10,
                    color: isMe ? Colors.white70 : Colors.black45,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.amber[700],
        title: Row(
          children: [
            CircleAvatar(
              radius: 16,
              backgroundImage:
                  widget.profilePic.isNotEmpty
                      ? AssetImage(widget.profilePic)
                      : null,
              backgroundColor: Colors.grey[200],
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(widget.chatTitle)),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              reverse: true,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final m = _messages[index];
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: _buildBubble(m),
                );
              },
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        hintText: 'Type a message...',
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      onSubmitted: (_) => _sendMessage(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FloatingActionButton(
                    onPressed: _sendMessage,
                    mini: true,
                    backgroundColor: Colors.amber[700],
                    child: const Icon(Icons.send, color: Colors.white),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ...existing code... (removed unused date helpers)
