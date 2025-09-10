import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:http_parser/http_parser.dart';
import 'package:skillhive/utils/profile_notifier.dart';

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

  // Build API Uri safely — handles when API_BASE_URL already contains '/api'
  Uri _buildApiUri(String path) {
    final apiBase = _apiBase().trim();
    if (apiBase.isEmpty) {
      // On Android emulator, localhost refers to the device; use 10.0.2.2 to reach host machine
      try {
        if (Platform.isAndroid) {
          return Uri.parse('http://10.0.2.2:3000/api$path');
        }
      } catch (_) {}
      return Uri.parse('http://localhost:3000/api$path');
    }
    var base = apiBase;
    // remove trailing slash
    if (base.endsWith('/')) base = base.substring(0, base.length - 1);
    if (base.endsWith('/api')) {
      return Uri.parse('$base$path');
    }
    return Uri.parse('$base/api$path');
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
      final uri = _buildApiUri('/user/$id');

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
            (user['contact_number'] ??
                    user['contact_num'] ??
                    user['contact'] ??
                    '')
                .toString();
        _fullNameCtrl.text = (user['full_name'] ?? '').toString();
        _profilePicCtrl.text =
            (user['profile_pic_url'] ?? user['profile_pic'] ?? '').toString();
        // Initialize global notifier with current profile pic so listeners get initial state
        ProfileNotifier.notify(_profilePicCtrl.text.trim());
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
      final uri = _buildApiUri('/user/${_userId!}');

      final body = jsonEncode({
        'username': _usernameCtrl.text.trim(),
        'email': _emailCtrl.text.trim(),
        'contact_number': _contactCtrl.text.trim(),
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

  Future<void> _pickAndUploadAvatar() async {
    try {
      final picker = ImagePicker();
      final XFile? picked = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
      if (picked == null) return; // user cancelled

      if (_userId == null) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Not logged in')));
        return;
      }

      setState(() => _saving = true);

      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('jwt_token');
      final api = _apiBase();
      final uri = _buildApiUri('/user/${_userId!}/avatar');

      // Determine mime type from file extension
      final path = picked.path;
      final ext = path.split('.').last.toLowerCase();
      String mime = 'image/jpeg';
      if (ext == 'png')
        mime = 'image/png';
      else if (ext == 'jpg' || ext == 'jpeg')
        mime = 'image/jpeg';

      final request = http.MultipartRequest('POST', uri);
      if (token != null) request.headers['Authorization'] = 'Bearer $token';

      // Debug: log the effective upload URL
      print('[EditProfile] uploading avatar to: ${uri.toString()}');
      // Use fromPath which is efficient on mobile
      request.files.add(
        await http.MultipartFile.fromPath(
          'avatar',
          picked.path,
          contentType: MediaType(mime.split('/')[0], mime.split('/')[1]),
        ),
      );

      final streamed = await request.send();
      final resp = await http.Response.fromStream(
        streamed,
      ).timeout(const Duration(seconds: 15));

      if (resp.statusCode == 200) {
        final payload = jsonDecode(resp.body);
        final url =
            payload is Map && payload['url'] != null
                ? payload['url'].toString()
                : null;
        if (url != null) {
          setState(() {
            _profilePicCtrl.text = url;
          });
          // Notify other widgets to update immediately
          ProfileNotifier.notify(url);
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Avatar uploaded')));
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Upload succeeded but no url returned'),
            ),
          );
        }
      } else {
        print(
          '[EditProfile] avatar upload failed: ${resp.statusCode} ${resp.body}',
        );
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Upload failed: ${resp.statusCode}')),
        );
      }
    } catch (e) {
      print('[EditProfile] avatar upload error: $e');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Upload error: $e')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  // Resolve profile image source to an ImageProvider. Supports http URLs and backend '/assets/..' paths.
  ImageProvider? _profileImageProvider(String? src) {
    if (src == null) return null;
    final s = src.trim();
    if (s.isEmpty) return null;
    // Absolute network URL
    if (s.startsWith('http')) return NetworkImage(s);

    // Backend-served asset path like '/assets/images/...'
    if (s.startsWith('/assets') || s.contains('/assets/')) {
      String origin;
      final apiBase = _apiBase().trim();
      if (apiBase.isEmpty) {
        try {
          if (Platform.isAndroid) {
            origin = 'http://10.0.2.2:3000';
          } else {
            origin = 'http://localhost:3000';
          }
        } catch (_) {
          origin = 'http://localhost:3000';
        }
      } else {
        var base = apiBase;
        if (base.endsWith('/')) base = base.substring(0, base.length - 1);
        // if API_BASE includes /api remove it to get origin
        if (base.endsWith('/api')) base = base.substring(0, base.length - 4);
        origin = base;
      }
      final url = s.startsWith('/') ? origin + s : origin + '/' + s;
      return NetworkImage(url);
    }

    // If it's an asset path included in the Flutter bundle
    if (s.startsWith('assets/')) return AssetImage(s);

    // Fallback: try network with http prefix
    return NetworkImage(s);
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
                                  backgroundImage: _profileImageProvider(
                                    _profilePicCtrl.text.trim(),
                                  ),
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
                                      onPressed:
                                          _saving ? null : _pickAndUploadAvatar,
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
