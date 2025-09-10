import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Screen where a tutor can recommend a new category.
///
/// Fields: slug, name, description, reason. Submits a POST to
/// [API_BASE_URL]/api/recommended_categories with the tutor's id (if available).
class RecommendCategoryScreen extends StatefulWidget {
  const RecommendCategoryScreen({Key? key}) : super(key: key);

  @override
  State<RecommendCategoryScreen> createState() =>
      _RecommendCategoryScreenState();
}

class _RecommendCategoryScreenState extends State<RecommendCategoryScreen> {
  final _formKey = GlobalKey<FormState>();
  final _slugCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _reasonCtrl = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _slugCtrl.dispose();
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _reasonCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitRecommendation() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final tutorId = prefs.getString('user_id');

      final apiBase = dotenv.env['API_BASE_URL'] ?? '';
      final uri = Uri.parse('$apiBase/api/recommended_categories');

      final payload = {
        'tutor_id': tutorId ?? '',
        'slug': _slugCtrl.text.trim(),
        'name': _nameCtrl.text.trim(),
        'description': _descCtrl.text.trim(),
        'reason': _reasonCtrl.text.trim(),
      };

      final resp = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(payload),
      );

      if (resp.statusCode == 200 || resp.statusCode == 201) {
        // success
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Recommendation submitted.')),
        );
        Navigator.of(context).pop(true);
      } else {
        final message = resp.body.isNotEmpty ? resp.body : 'Server error';
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Submit failed: ${resp.statusCode} - $message'),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Submit error: $e')));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Recommend a Category')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _slugCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Category Slug',
                      hintText: 'e.g. programming-and-development',
                    ),
                    validator: (v) {
                      final s = v?.trim() ?? '';
                      if (s.isEmpty) return 'Slug is required';
                      if (!RegExp(r'^[a-z0-9\-_]+$').hasMatch(s))
                        return 'Slug may only contain lowercase letters, numbers, dash and underscore';
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Category Name',
                      hintText: 'e.g. Programming & Development',
                    ),
                    validator:
                        (v) =>
                            (v == null || v.trim().isEmpty)
                                ? 'Name is required'
                                : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _descCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Description',
                      hintText: 'Brief description of the category',
                    ),
                    maxLines: 4,
                    validator:
                        (v) =>
                            (v == null || v.trim().isEmpty)
                                ? 'Description is required'
                                : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _reasonCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Why recommend?',
                      hintText: 'Reason why this category should be added',
                    ),
                    maxLines: 3,
                    validator:
                        (v) =>
                            (v == null || v.trim().isEmpty)
                                ? 'Please provide a reason'
                                : null,
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: _submitting ? null : _submitRecommendation,
                    child:
                        _submitting
                            ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                            : const Text('Submit Recommendation'),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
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
