import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';

// Small helper to read API base safely
String _apiBase() {
  try {
    return dotenv.env['API_BASE_URL'] ?? '';
  } catch (_) {
    return '';
  }
}

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({Key? key}) : super(key: key);

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _loading = true;
  bool _saving = false;
  late TextEditingController _usernameCtrl;
  late TextEditingController _emailCtrl;
  late TextEditingController _contactCtrl;
  late TextEditingController _fullNameCtrl;
  late TextEditingController _profilePicCtrl;
  String? _userId;

  @override
  void initState() {
    super.initState();
    _usernameCtrl = TextEditingController();
    _emailCtrl = TextEditingController();
    _contactCtrl = TextEditingController();
    _fullNameCtrl = TextEditingController();
    _profilePicCtrl = TextEditingController();
    _loadCurrentUser();
  }

  @override
  void dispose() {
    _usernameCtrl.dispose();
    _emailCtrl.dispose();
    _contactCtrl.dispose();
    _fullNameCtrl.dispose();
    _profilePicCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadCurrentUser() async {
    setState(() => _loading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final id = prefs.getString('user_id');
      final token = prefs.getString('jwt_token');
      if (id == null) {
        throw Exception('Not logged in');
      }
      _userId = id;
      final api = _apiBase();
      final uri =
          api.isNotEmpty
              ? Uri.parse('$api/api/user/$id')
              : Uri.parse('http://localhost:3000/api/user/$id');

      final headers = <String, String>{'Content-Type': 'application/json'};
      if (token != null) headers['Authorization'] = 'Bearer $token';

      final resp = await http
          .get(uri, headers: headers)
          .timeout(const Duration(seconds: 6));
      if (resp.statusCode == 200) {
        final payload = jsonDecode(resp.body);
        // backend returns { user: {...} } in server implementation; support both shapes
        final user =
            payload is Map && payload['user'] != null
                ? payload['user']
                : payload;
        _usernameCtrl.text = (user['username'] ?? '').toString();
        _emailCtrl.text = (user['email'] ?? '').toString();
        _contactCtrl.text =
            (user['contact_num'] ?? user['contact'] ?? '').toString();
        _fullNameCtrl.text = (user['full_name'] ?? '').toString();
        _profilePicCtrl.text =
            (user['profile_pic_url'] ?? user['profile_pic'] ?? '').toString();
      } else {
        // ignore, leave empty
        print('[EditProfile] load user resp: ${resp.statusCode} ${resp.body}');
      }
    } catch (e) {
      print('[EditProfile] load error: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;
    if (_userId == null) return;
    setState(() => _saving = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('jwt_token');
      final api = _apiBase();
      final uri =
          api.isNotEmpty
              ? Uri.parse('$api/api/user/${_userId!}')
              : Uri.parse('http://localhost:3000/api/user/${_userId!}');

      final body = jsonEncode({
        'username': _usernameCtrl.text.trim(),
        'email': _emailCtrl.text.trim(),
        'contact_num': _contactCtrl.text.trim(),
        'full_name': _fullNameCtrl.text.trim(),
        'profile_pic_url': _profilePicCtrl.text.trim(),
      });

      final headers = <String, String>{'Content-Type': 'application/json'};
      if (token != null) headers['Authorization'] = 'Bearer $token';

      // Use PATCH; if server doesn't support, it may respond 404/405
      final resp = await http
          .patch(uri, headers: headers, body: body)
          .timeout(const Duration(seconds: 6));

      if (resp.statusCode == 200 || resp.statusCode == 201) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Profile updated')));
        Navigator.of(context).pop(true);
      } else {
        // Try POST as fallback
        print('[EditProfile] patch failed ${resp.statusCode} ${resp.body}');
        final resp2 = await http
            .post(uri, headers: headers, body: body)
            .timeout(const Duration(seconds: 6));
        if (resp2.statusCode == 200 || resp2.statusCode == 201) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Profile updated')));
          Navigator.of(context).pop(true);
        } else {
          print(
            '[EditProfile] post fallback failed ${resp2.statusCode} ${resp2.body}',
          );
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Update failed: ${resp2.statusCode}')),
          );
        }
      }
    } catch (e) {
      print('[EditProfile] save error: $e');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Save error: $e')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Profile'),
        backgroundColor: Colors.orange,
      ),
      backgroundColor: Colors.grey[200],
      body:
          _loading
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
                padding: const EdgeInsets.all(16.0),
                child: Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Center(
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                CircleAvatar(
                                  radius: 48,
                                  backgroundColor: Colors.grey[300],
                                  backgroundImage:
                                      _profilePicCtrl.text.trim().isNotEmpty
                                          ? (_profilePicCtrl.text
                                                  .trim()
                                                  .startsWith('http')
                                              ? NetworkImage(
                                                    _profilePicCtrl.text.trim(),
                                                  )
                                                  as ImageProvider
                                              : AssetImage(
                                                    _profilePicCtrl.text.trim(),
                                                  )
                                                  as ImageProvider)
                                          : null,
                                  child:
                                      (_profilePicCtrl.text.trim().isEmpty)
                                          ? const Icon(
                                            Icons.person,
                                            size: 48,
                                            color: Colors.white,
                                          )
                                          : null,
                                ),
                                Positioned(
                                  bottom: 0,
                                  right: 0,
                                  child: CircleAvatar(
                                    radius: 16,
                                    backgroundColor: Colors.amber[700],
                                    child: IconButton(
                                      icon: const Icon(
                                        Icons.edit,
                                        size: 16,
                                        color: Colors.white,
                                      ),
                                      onPressed: () {
                                        // focus profile pic field so user can paste or type new url
                                        FocusScope.of(
                                          context,
                                        ).requestFocus(FocusNode());
                                      },
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _fullNameCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Full name',
                              prefixIcon: Icon(Icons.person),
                            ),
                            validator:
                                (v) =>
                                    (v == null || v.trim().isEmpty)
                                        ? 'Full name required'
                                        : null,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _usernameCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Username',
                              prefixIcon: Icon(Icons.account_circle),
                            ),
                            validator:
                                (v) =>
                                    (v == null || v.trim().isEmpty)
                                        ? 'Username required'
                                        : null,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _emailCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Email',
                              prefixIcon: Icon(Icons.email),
                            ),
                            keyboardType: TextInputType.emailAddress,
                            validator: (v) {
                              if (v == null || v.trim().isEmpty)
                                return 'Email required';
                              if (!v.contains('@'))
                                return 'Enter a valid email';
                              return null;
                            },
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _contactCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Contact number',
                              prefixIcon: Icon(Icons.phone),
                            ),
                            keyboardType: TextInputType.phone,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _profilePicCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Profile picture URL or asset',
                              prefixIcon: Icon(Icons.image),
                            ),
                            onChanged: (_) => setState(() {}),
                          ),
                          const SizedBox(height: 20),
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.amber[700],
                                  ),
                                  onPressed: _saving ? null : _saveProfile,
                                  child: const Padding(
                                    padding: EdgeInsets.symmetric(
                                      vertical: 14.0,
                                    ),
                                    child: Text(
                                      'Save',
                                      style: TextStyle(fontSize: 16),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: OutlinedButton(
                                  onPressed:
                                      _saving
                                          ? null
                                          : () =>
                                              Navigator.of(context).pop(false),
                                  child: const Padding(
                                    padding: EdgeInsets.symmetric(
                                      vertical: 14.0,
                                    ),
                                    child: Text(
                                      'Cancel',
                                      style: TextStyle(fontSize: 16),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
    );
  }
}
