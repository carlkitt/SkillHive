import 'package:flutter/material.dart';
import '../../login.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../../data/mock_data.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({Key? key}) : super(key: key);

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  int _step = 0;

  // Step 1
  final _studentIdController = TextEditingController();
  final _fullNameController = TextEditingController();
  bool _studentIdError = false;
  bool _fullNameError = false;
  String? _studentIdErrorMsg;
  String? _fullNameErrorMsg;

  // Step 2
  String? _role;
  bool _roleError = false;

  // Step 3
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _usernameError = false;
  bool _passwordError = false;
  String? _usernameErrorMsg;
  String? _passwordErrorMsg;

  // Dummy database simulation (used only for username demo)
  final _usedUsernames = mockUsedUsernames;

  void _nextStep1() {
    setState(() {
      _studentIdError = false;
      _fullNameError = false;
      _studentIdErrorMsg = null;
      _fullNameErrorMsg = null;

      final id = _studentIdController.text.trim();
      final name = _fullNameController.text.trim();

      if (id.isEmpty || name.isEmpty) {
        if (id.isEmpty) {
          _studentIdError = true;
          _studentIdErrorMsg = "Student ID is required";
        }
        if (name.isEmpty) {
          _fullNameError = true;
          _fullNameErrorMsg = "Full Name is required";
        }
        return;
      }
      // Student ID existence/name matching validation removed to allow
      // registrations without pre-existing student DB check.
      _step = 1;
    });
  }

  void _nextStep2() {
    setState(() {
      _roleError = false;
      if (_role == null) {
        _roleError = true;
        return;
      }
      _step = 2;
    });
  }

  void _prevStep() {
    setState(() {
      if (_step > 0) _step--;
    });
  }

  void _done() {
    setState(() {
      _usernameError = false;
      _passwordError = false;
      _usernameErrorMsg = null;
      _passwordErrorMsg = null;

      final username = _usernameController.text.trim();
      final password = _passwordController.text;

      if (username.isEmpty) {
        _usernameError = true;
        _usernameErrorMsg = "Username is required";
        return;
      }
      if (_usedUsernames.contains(username)) {
        _usernameError = true;
        _usernameErrorMsg = "Username already taken";
        return;
      }
      if (password.length < 8 ||
          !RegExp(r'[A-Za-z]').hasMatch(password) ||
          !RegExp(r'\d').hasMatch(password)) {
        _passwordError = true;
        _passwordErrorMsg =
            "Password must be 8+ chars, include letter and number";
        return;
      }

      _submitRegistration();
    });
  }

  Future<void> _submitRegistration() async {
    final studentId = _studentIdController.text.trim();
    final fullName = _fullNameController.text.trim();
    final role = _role;
    final username = _usernameController.text.trim();
    final password = _passwordController.text;

    final body = json.encode({
      'student_id': studentId,
      'full_name': fullName,
      'role': role,
      'username': username,
      'password': password,
    });

    final uri = Uri.parse('${dotenv.env['API_BASE_URL']}/api/registrations');

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );
    try {
      final res = await http
          .post(uri, body: body, headers: {'Content-Type': 'application/json'})
          .timeout(const Duration(seconds: 10));
      Navigator.of(context).pop(); // remove progress
      if (res.statusCode == 200) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder:
              (_) => AlertDialog(
                title: const Text('Submitted'),
                content: const Text('Registration submitted for admin review.'),
                actions: [
                  TextButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                      Navigator.of(context).pushReplacement(
                        MaterialPageRoute(builder: (_) => LoginScreen()),
                      );
                    },
                    child: const Text('Continue'),
                  ),
                ],
              ),
        );
      } else if (res.statusCode == 409) {
        // username already requested
        setState(() {
          _usernameError = true;
          _usernameErrorMsg = 'Username already taken';
        });
      } else {
        final js = json.decode(res.body);
        final err = js['error'] ?? 'Server error';
        showDialog(
          context: context,
          builder:
              (_) => AlertDialog(
                title: const Text('Error'),
                content: Text(err),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('OK'),
                  ),
                ],
              ),
        );
      }
    } catch (e) {
      Navigator.of(context).pop();
      showDialog(
        context: context,
        builder:
            (_) => AlertDialog(
              title: const Text('Network error'),
              content: Text(e.toString()),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('OK'),
                ),
              ],
            ),
      );
    }
  }

  Widget _buildTopNav() {
    return Column(
      children: [
        Row(
          children: [
            IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed:
                  _step == 0 ? () => Navigator.of(context).pop() : _prevStep,
            ),
            const SizedBox(width: 4),
            const Text(
              "SignUp",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
          ],
        ),
        const Divider(height: 1, thickness: 1),
      ],
    );
  }

  Widget _buildStep1() {
    return Column(
      children: [
        Card(
          margin: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                TextField(
                  controller: _studentIdController,
                  decoration: InputDecoration(
                    labelText: "Student ID",
                    errorText: _studentIdError ? _studentIdErrorMsg : null,
                  ),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _fullNameController,
                  decoration: InputDecoration(
                    labelText: "Full Name",
                    errorText: _fullNameError ? _fullNameErrorMsg : null,
                  ),
                ),
              ],
            ),
          ),
        ),
        Card(
          margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                ElevatedButton(
                  onPressed: _nextStep1,
                  child: const Text("Next"),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStep2() {
    return Column(
      children: [
        Card(
          margin: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                const SizedBox(height: 8),
                const Center(
                  child: Text(
                    "Sign Up as:",
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),
                const SizedBox(height: 16),
                CheckboxListTile(
                  value: _role == "tutor",
                  onChanged: (v) {
                    setState(() {
                      _role = "tutor";
                    });
                  },
                  title: const Text("Forager Bee (Tutor)"),
                ),
                CheckboxListTile(
                  value: _role == "student",
                  onChanged: (v) {
                    setState(() {
                      _role = "student";
                    });
                  },
                  title: const Text("Apprentice Bee (Student)"),
                ),
                if (_roleError)
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text(
                      "Please select a role.",
                      style: TextStyle(color: Colors.red),
                    ),
                  ),
              ],
            ),
          ),
        ),
        Card(
          margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                ElevatedButton(onPressed: _prevStep, child: const Text("Back")),
                ElevatedButton(
                  onPressed: _nextStep2,
                  child: const Text("Next"),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStep3() {
    return Column(
      children: [
        Card(
          margin: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _usernameController,
              decoration: InputDecoration(
                labelText: "Username",
                errorText: _usernameError ? _usernameErrorMsg : null,
              ),
            ),
          ),
        ),
        Card(
          margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _passwordController,
              obscureText: true,
              decoration: InputDecoration(
                labelText: "Password",
                errorText: _passwordError ? _passwordErrorMsg : null,
              ),
            ),
          ),
        ),
        Card(
          margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                ElevatedButton(onPressed: _prevStep, child: const Text("Back")),
                ElevatedButton(onPressed: _done, child: const Text("Done")),
              ],
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildTopNav(),
            if (_step == 0) _buildStep1(),
            if (_step == 1) _buildStep2(),
            if (_step == 2) _buildStep3(),
          ],
        ),
      ),
    );
  }
}
