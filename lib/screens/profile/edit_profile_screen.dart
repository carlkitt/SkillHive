import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'dart:convert';
import 'package:mime/mime.dart';
import 'package:http_parser/http_parser.dart';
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
  bool _uploading = false;
  late TextEditingController _usernameCtrl;
  late TextEditingController _emailCtrl;
  late TextEditingController _fullNameCtrl;
  String? _profilePicUrl;
  int? _profilePicVer;
  String? _userId;

  String? _toNetworkUrl(String v, {int? ver}) {
    final s = v.trim();
    if (s.isEmpty) return null;
    if (s.startsWith('http')) return ver != null ? '$s?v=$ver' : s;
    if (s.startsWith('assets/')) {
      final api = _apiBase();
      final base =
          api.isNotEmpty
              ? api.replaceFirst(RegExp(r'\/$'), '')
              : 'http://localhost:3000';
      final verPart = ver != null ? '?v=$ver' : '';
      return '$base/$s$verPart';
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _usernameCtrl = TextEditingController();
    _emailCtrl = TextEditingController();
    _fullNameCtrl = TextEditingController();
    _loadCurrentUser();
  }

  @override
  void dispose() {
    _usernameCtrl.dispose();
    _emailCtrl.dispose();
    _fullNameCtrl.dispose();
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
        _fullNameCtrl.text = (user['full_name'] ?? '').toString();
        _profilePicUrl =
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

      final Map<String, dynamic> payload = {
        'username': _usernameCtrl.text.trim(),
        'email': _emailCtrl.text.trim(),
        // contact number removed intentionally
        'full_name': _fullNameCtrl.text.trim(),
      };
      if (_profilePicUrl != null && _profilePicUrl!.trim().isNotEmpty) {
        payload['profile_pic_url'] = _profilePicUrl!.trim();
      }
      final body = jsonEncode(payload);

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
        // Surface server error message to the user
        String serverMsg = resp.body;
        try {
          final parsed = jsonDecode(resp.body);
          if (parsed is Map && parsed['error'] != null)
            serverMsg = parsed['error'].toString();
        } catch (_) {}
        print('[EditProfile] patch failed ${resp.statusCode} ${resp.body}');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Update failed: ${resp.statusCode} - $serverMsg'),
          ),
        );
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

  Future<void> _pickAndUploadProfilePic() async {
    if (_userId == null) return;
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      if (picked == null) return; // user cancelled

      final file = File(picked.path);
      final maxBytes = 2 * 1024 * 1024; // 2 MB limit
      if (await file.length() > maxBytes) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Image too large. Max 2 MB allowed.')),
        );
        return;
      }

      setState(() => _uploading = true);

      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('jwt_token');
      final api = _apiBase();
      final uri =
          api.isNotEmpty
              ? Uri.parse('$api/api/user/${_userId!}/photo')
              : Uri.parse('http://localhost:3000/api/user/${_userId!}/photo');

      final req = http.MultipartRequest('POST', uri);
      if (token != null) req.headers['Authorization'] = 'Bearer $token';

      // Determine mime type and provide explicit contentType to the MultipartFile
      String? mimeType = lookupMimeType(file.path);
      if (mimeType == null) {
        // fallback by checking extension
        final ext = file.path.split('.').last.toLowerCase();
        if (ext == 'png') mimeType = 'image/png';
        if (ext == 'jpg' || ext == 'jpeg') mimeType = 'image/jpeg';
      }
      if (mimeType == null || !mimeType.startsWith('image/')) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unsupported file type (not an image).'),
          ),
        );
        return;
      }

      // Normalize jpg -> jpeg
      final parts = mimeType.split('/');
      var main = parts[0];
      var sub = parts.length > 1 ? parts[1] : '';
      if (sub == 'jpg') sub = 'jpeg';
      final mediaType = MediaType(main, sub);
      print(
        '[EditProfile] uploading file ${file.path} with mime $mimeType -> $mediaType',
      );

      req.files.add(
        await http.MultipartFile.fromPath(
          'photo',
          file.path,
          contentType: mediaType,
        ),
      );

      final streamed = await req.send();
      final resp = await http.Response.fromStream(streamed);
      if (resp.statusCode == 200) {
        final body = jsonDecode(resp.body) as Map<String, dynamic>;
        final pic = body['profile_pic_url']?.toString() ?? '';
        if (pic.isNotEmpty) {
          final old = _profilePicUrl;
          _profilePicUrl = pic;
          _profilePicVer = DateTime.now().millisecondsSinceEpoch;
          setState(() {});
          // Evict cached image entries so the new image is fetched immediately
          try {
            final oldNet = old != null ? _toNetworkUrl(old) : null;
            final newNet = _toNetworkUrl(_profilePicUrl!, ver: _profilePicVer);
            if (oldNet != null) await NetworkImage(oldNet).evict();
            if (newNet != null) await NetworkImage(newNet).evict();
          } catch (e) {
            print('[EditProfile] image evict error: $e');
          }
          // Update SharedPreferences so other screens see the new profile_pic_url immediately
          try {
            final prefs = await SharedPreferences.getInstance();
            await prefs.setString('profile_pic_url', pic);
          } catch (e) {
            print('[EditProfile] SharedPreferences update error: $e');
          }
        }
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile picture uploaded')),
        );
      } else {
        // Try to show server error message to help debugging (body may contain JSON error)
        String serverMsg = resp.body;
        try {
          final parsed = jsonDecode(resp.body);
          if (parsed is Map && parsed['error'] != null)
            serverMsg = parsed['error'].toString();
        } catch (_) {}
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Upload failed: ${resp.statusCode} - $serverMsg'),
          ),
        );
        print('[EditProfile] upload failed ${resp.statusCode} ${resp.body}');
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Upload error: $e')));
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  // The upload endpoint updates the DB; no separate persist function required.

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
                                      (_profilePicUrl != null &&
                                              _profilePicUrl!.trim().isNotEmpty)
                                          ? (() {
                                            final v = _profilePicUrl!.trim();
                                            final api = _apiBase();
                                            if (v.startsWith('http'))
                                              return NetworkImage(v)
                                                  as ImageProvider;
                                            // server returns relative path like 'assets/images/...'
                                            if (v.startsWith('assets/')) {
                                              final base =
                                                  api.isNotEmpty
                                                      ? api.replaceFirst(
                                                        RegExp(r'\/$'),
                                                        '',
                                                      )
                                                      : 'http://localhost:3000';
                                              final ver =
                                                  _profilePicVer != null
                                                      ? '?v=${_profilePicVer}'
                                                      : '';
                                              final url = '$base/$v$ver';
                                              return NetworkImage(url)
                                                  as ImageProvider;
                                            }
                                            // treat as bundled asset otherwise
                                            return AssetImage(v)
                                                as ImageProvider;
                                          })()
                                          : null,
                                  child:
                                      (_profilePicUrl == null ||
                                              _profilePicUrl!.trim().isEmpty)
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
                                    child:
                                        _uploading
                                            ? SizedBox(
                                              width: 20,
                                              height: 20,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                valueColor:
                                                    AlwaysStoppedAnimation<
                                                      Color
                                                    >(Colors.white),
                                              ),
                                            )
                                            : IconButton(
                                              icon: const Icon(
                                                Icons.edit,
                                                size: 16,
                                                color: Colors.white,
                                              ),
                                              onPressed:
                                                  _pickAndUploadProfilePic,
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
                          // Contact number removed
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
