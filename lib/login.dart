import 'package:flutter/material.dart';
import 'screens/home/main_screen.dart';
import 'screens/profile/profile_screen.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'widgets/remote_asset.dart';
import 'screens/shop/shop_screen.dart';
import 'screens/tutor/tutor_session.dart';
import 'screens/register/register_screen.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';
import 'package:skillhive/utils/profile_notifier.dart';

Future<String?> getInitialRoute() async {
  final prefs = await SharedPreferences.getInstance();
  final token = prefs.getString('jwt_token');
  final expired = await _isTokenExpiredOrMissing(token);
  if (token == null || expired) {
    // clear stale auth if present
    try {
      await prefs.remove('jwt_token');
      await prefs.remove('user_id');
      await prefs.remove('username');
      await prefs.remove('full_name');
    } catch (_) {}
    return '/login';
  }
  return '/main';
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

// Log out helper: set user inactive on server, clear prefs and navigate to login.
Future<void> logoutUser(BuildContext context) async {
  try {
    await setUserStatus('inactive');
  } catch (_) {}
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('jwt_token');
    await prefs.remove('user_id');
    await prefs.remove('username');
    await prefs.remove('full_name');
  } catch (_) {}
  try {
    Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
  } catch (_) {}
}

Future<void> setUserStatus(String status) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('jwt_token');
    final userId = prefs.getString('user_id');
    if (token == null || userId == null) return;
    final apiBase = dotenv.env['API_BASE_URL'] ?? '';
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
    debugPrint('[Status] set $status -> ${resp.statusCode} ${resp.body}');
  } catch (e) {
    debugPrint('[Status] error: $e');
  }
}

class SkillHiveApp extends StatefulWidget {
  final String initialRoute;
  const SkillHiveApp({Key? key, required this.initialRoute}) : super(key: key);

  @override
  _SkillHiveAppState createState() => _SkillHiveAppState();
}

class _SkillHiveAppState extends State<SkillHiveApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    // Update user status depending on lifecycle state
    if (state == AppLifecycleState.resumed) {
      setUserStatus('active');
    } else if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      setUserStatus('inactive');
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SkillHive',
      theme: ThemeData(
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          selectedItemColor: Colors.grey,
          unselectedItemColor: Colors.grey,
          showSelectedLabels: true,
          showUnselectedLabels: false,
        ),
      ),
      initialRoute: widget.initialRoute,
      debugShowCheckedModeBanner: false,
      routes: {
        '/login': (context) => LoginScreen(),
        '/shop': (context) => ShopScreen(),
        '/main': (context) => MainScreen(),
        '/profile': (context) => ProfileScreen(),
        '/tutor_session':
            (context) => TutorSessionScreen(sessionId: 'sample-session-id'),
        '/register': (context) => const RegisterScreen(),
      },
    );
  }
}

// Example: Call protected API and show result in dialog
Future<void> _showProtectedResource(BuildContext context) async {
  try {
    final token = await getJwtToken();
    if (token == null) {
      showDialog(
        context: context,
        builder:
            (context) => AlertDialog(
              title: Text('Not Logged In'),
              content: Text('No JWT token found.'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text('OK'),
                ),
              ],
            ),
      );
      return;
    }
    final response = await http.get(
      Uri.parse('${dotenv.env['API_BASE_URL']}/api/protected'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
    );
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Text('Protected Resource'),
            content: Text('Status: ${response.statusCode}\n${response.body}'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text('OK'),
              ),
            ],
          ),
    );
  } catch (e) {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Text('Error'),
            content: Text(e.toString()),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text('OK'),
              ),
            ],
          ),
    );
  }
}

// Helper to get JWT token from shared preferences
Future<String?> getJwtToken() async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getString('jwt_token');
}

// Example: Use JWT token for authenticated API request
Future<void> fetchProtectedResource() async {
  final token = await getJwtToken();
  if (token == null) {
    debugPrint('No JWT token found. User not logged in.');
    return;
  }
  final response = await http.get(
    Uri.parse('${dotenv.env['API_BASE_URL']}/api/protected'),
    headers: {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
    },
  );
  debugPrint('Protected resource status: ${response.statusCode}');
  debugPrint('Protected resource body: ${response.body}');
}

final TextEditingController usernameController = TextEditingController();
final TextEditingController passwordController = TextEditingController();

class LoginScreen extends StatefulWidget {
  @override
  _LoginScreenState createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  Future<void> _login(BuildContext context) async {
    final username = usernameController.text;
    final password = passwordController.text;

    final response = await http.post(
      Uri.parse(
        '${dotenv.env['API_BASE_URL']}/api/login', // <-- update to match backend IP
      ),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'username': username, 'password': password}),
    );

    debugPrint('Status code: ${response.statusCode}');
    debugPrint('Response body: ${response.body}');

    if (response.statusCode == 200) {
      // Parse token and user_id from response
      final data = jsonDecode(response.body);
      final token = data['token'];
      final userId = data['user_id'];
      final isVerified = data['is_verified'];
      debugPrint('sudeid: $userId');
      debugPrint('isVerified: $isVerified');
      if (isVerified != 1) {
        debugPrint('Account not verified');
        showDialog(
          context: context,
          builder:
              (context) => AlertDialog(
                title: Text('Account Not Verified'),
                content: Text(
                  'Your account is not verified. Please contact support.',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text('OK'),
                  ),
                ],
              ),
        );
        return;
      }

      if (token != null && userId != null) {
        // Save token and user_id to shared preferences
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('jwt_token', token);
        await prefs.setString('user_id', userId.toString());
        debugPrint('JWT token saved: $token');
        debugPrint('User ID saved: $userId');

        // Persist commonly-used user fields so UI routing can detect tutors.
        try {
          // The API may return a nested user object or fields at top-level.
          Map<String, dynamic> userMap = {};
          if (data.containsKey('user') && data['user'] is Map) {
            userMap = Map<String, dynamic>.from(data['user']);
          } else if (data.containsKey('profile') && data['profile'] is Map) {
            userMap = Map<String, dynamic>.from(data['profile']);
          } else {
            userMap = Map<String, dynamic>.from(data);
          }

          String read(List<String> keys) {
            for (final k in keys) {
              if (userMap.containsKey(k) && userMap[k] != null)
                return userMap[k].toString();
            }
            return '';
          }

          final roleVal = read([
            'role',
            'user_role',
            'user_type',
            'type',
            'account_type',
          ]);
          if (roleVal.isNotEmpty) await prefs.setString('role', roleVal);

          final nameVal = read(['full_name', 'fullname', 'name']);
          if (nameVal.isNotEmpty) await prefs.setString('full_name', nameVal);

          final profileUrl = read([
            'profileUrl',
            'profile_url',
            'profile_pic_url',
            'profile_pic',
            'profile_picture',
            'avatar',
          ]);
          if (profileUrl.isNotEmpty)
            await prefs.setString('profile_pic_url', profileUrl);
          // Notify global listeners about the current user's profile picture
          try {
            if (profileUrl.isNotEmpty) ProfileNotifier.notify(profileUrl);
          } catch (_) {}

          final courseVal = read(['course']);
          if (courseVal.isNotEmpty) await prefs.setString('course', courseVal);

          // totalRating may be numeric; try to parse and store as double if possible
          try {
            final tr =
                userMap['totalRating'] ??
                userMap['rating'] ??
                userMap['total_rating'];
            if (tr != null) {
              final d = double.tryParse(tr.toString());
              if (d != null) await prefs.setDouble('totalRating', d);
            }
          } catch (_) {}

          // totalSessions
          try {
            final ts =
                userMap['totalSessions'] ??
                userMap['total_sessions'] ??
                userMap['successful_sessions'];
            if (ts != null) {
              final i = int.tryParse(ts.toString());
              if (i != null) await prefs.setInt('totalSessions', i);
            }
          } catch (_) {}

          // available days may be array or comma string
          try {
            final ad = userMap['availableDays'] ?? userMap['available_days'];
            if (ad != null) {
              if (ad is List) {
                await prefs.setString('available_days', ad.join(','));
              } else {
                await prefs.setString('available_days', ad.toString());
              }
            }
          } catch (_) {}

          // If role indicates tutor, set a helper flag
          final roleNormalized = roleVal.toLowerCase();
          if (roleNormalized.contains('tutor') ||
              roleNormalized.contains('teacher')) {
            await prefs.setString('is_tutor', '1');
          }
        } catch (e) {
          debugPrint('Failed to persist extra user fields: $e');
        }

        // If the login response didn't include role info, try to fetch the
        // full user profile from the backend and persist additional fields.
        try {
          final apiBase = dotenv.env['API_BASE_URL'] ?? 'http://localhost:3000';
          final client = http.Client();
          late http.Response profileResp;
          // Try common endpoints in order until one returns 200
          final endpoints = [
            '$apiBase/api/user/$userId',
            '$apiBase/api/profile/$userId',
            '$apiBase/api/user/profile',
            '$apiBase/api/profile',
          ];
          for (final url in endpoints) {
            try {
              profileResp = await client
                  .get(
                    Uri.parse(url),
                    headers: {
                      'Authorization': 'Bearer $token',
                      'Content-Type': 'application/json',
                    },
                  )
                  .timeout(const Duration(seconds: 4));
              if (profileResp.statusCode == 200) break;
            } catch (_) {}
          }
          if (profileResp.statusCode == 200) {
            try {
              final Map<String, dynamic> prof = jsonDecode(profileResp.body);
              // If API wraps the user in 'user' or 'data', extract it
              Map<String, dynamic> userMap = {};
              if (prof.containsKey('user') && prof['user'] is Map)
                userMap = Map<String, dynamic>.from(prof['user']);
              else if (prof.containsKey('data') && prof['data'] is Map)
                userMap = Map<String, dynamic>.from(prof['data']);
              else
                userMap = prof;

              Future<void> saveIfNotEmpty(String key, dynamic val) async {
                if (val == null) return;
                final s = val.toString();
                if (s.isEmpty) return;
                await prefs.setString(key, s);
              }

              await saveIfNotEmpty('role', userMap['role'] ?? userMap['type']);
              await saveIfNotEmpty(
                'full_name',
                userMap['full_name'] ?? userMap['fullname'] ?? userMap['name'],
              );
              await saveIfNotEmpty(
                'profile_pic_url',
                userMap['profileUrl'] ??
                    userMap['profile_pic_url'] ??
                    userMap['profile_pic'],
              );
              // After fetching and persisting profile pic, notify listeners so UI updates
              try {
                final saved = prefs.getString('profile_pic_url');
                if (saved != null && saved.isNotEmpty)
                  ProfileNotifier.notify(saved);
              } catch (_) {}
              if ((userMap['role'] ?? '').toString().toLowerCase().contains(
                'tutor',
              )) {
                await prefs.setString('is_tutor', '1');
              }
            } catch (e) {
              debugPrint('Failed to parse profile response: $e');
            }
          }
        } catch (e) {
          debugPrint('Profile fetch failed: $e');
        } finally {
          // Mark user as active now that they're logged in
          await setUserStatus('active');
        }

        // Debug: print persisted preference keys relevant to role detection
        try {
          final prefs2 = await SharedPreferences.getInstance();
          debugPrint(
            'PREFS: role=${prefs2.getString('role')}, is_tutor=${prefs2.getString('is_tutor')}, user=${prefs2.getString('user')}, full_name=${prefs2.getString('full_name')}, profile_pic_url=${prefs2.getString('profile_pic_url')}',
          );
        } catch (_) {}
      }
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => MainScreen()),
      );
    } else {
      String errorMsg = 'Login failed.';
      try {
        final data = jsonDecode(response.body);
        errorMsg = data['error'] ?? data['message'] ?? errorMsg;
      } catch (_) {}
      showDialog(
        context: context,
        builder:
            (context) => AlertDialog(
              title: Text('Login Failed'),
              content: Text(errorMsg),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text('OK'),
                ),
              ],
            ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFFFFFBD6),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 20),
              child: Column(
                children: [
                  SizedBox(height: 5),

                  RemoteAsset(
                    'assets/images/skillhive_logo.png',
                    height: 250,
                    backendBase:
                        dotenv.env['API_BASE_URL'] ?? 'http://localhost:3000',
                  ),

                  SizedBox(height: 5),

                  // Username
                  Container(
                    width: 300,
                    child: TextField(
                      controller: usernameController,
                      decoration: InputDecoration(
                        hintText: 'Username',
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 15,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(30),
                          borderSide: BorderSide(color: Colors.grey, width: 1),
                        ),
                      ),
                    ),
                  ),

                  SizedBox(height: 15),

                  // Password
                  Container(
                    width: 300,
                    child: TextField(
                      controller: passwordController,
                      obscureText: true,
                      decoration: InputDecoration(
                        hintText: 'Password',
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 15,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(30),
                          borderSide: BorderSide(color: Colors.grey, width: 1),
                        ),
                      ),
                    ),
                  ),

                  // Forgot password
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 5, left: 50),

                      child: Text(
                        "Forgot password?",
                        style: TextStyle(color: Colors.blue, fontSize: 12),
                      ),
                    ),
                  ),

                  SizedBox(height: 25),

                  // Login Button
                  Container(
                    width: 300,
                    child: ElevatedButton(
                      onPressed: () => _login(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Color(0xFFE6A803),
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                        padding: EdgeInsets.symmetric(vertical: 15),
                      ),
                      child: Text(
                        "Login",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 20,
                          color: Colors.white,
                          height: 1,
                        ),
                      ),
                    ),
                  ),

                  SizedBox(height: 10),

                  // Example: Call protected API
                  Container(
                    width: 300,
                    child: ElevatedButton(
                      onPressed: () => _showProtectedResource(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blueGrey,
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                        padding: EdgeInsets.symmetric(vertical: 15),
                      ),
                      child: Text(
                        "Test Protected API",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: Colors.white,
                          height: 1,
                        ),
                      ),
                    ),
                  ),

                  SizedBox(height: 15),

                  // Register Button
                  Container(
                    width: 300,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pushNamed(context, '/register');
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Color(0xFFE6A803),
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                        padding: EdgeInsets.symmetric(vertical: 15),
                      ),
                      child: Text(
                        "Register",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 20,
                          color: Colors.white,
                          height: 1,
                        ),
                      ),
                    ),
                  ),

                  SizedBox(height: 5),

                  // Guest Button with Stone Decoration
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      Image.network(
                        '${dotenv.env['API_BASE_URL'] ?? 'http://localhost:3000'}/assets/images/login_pictures/gueststone.png',
                        width: 230,
                        errorBuilder:
                            (c, e, s) => Image.asset(
                              'assets/images/login_pictures/gueststone.png',
                              width: 230,
                            ),
                      ),
                      ElevatedButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => MainScreen(),
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color.fromARGB(
                            255,
                            244,
                            241,
                            235,
                          ),
                          foregroundColor: Colors.black,
                          shape: StadiumBorder(),
                          elevation: 2,
                          padding: EdgeInsets.symmetric(
                            horizontal: 40,
                            vertical: 10,
                          ),
                        ),
                        child: Text("Guest", style: TextStyle(fontSize: 16)),
                      ),
                    ],
                  ),

                  SizedBox(height: 30), // Padding after guest
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
