import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';

// Create Session screen (two-step):
// Step 1: Enter Title, Tag and select Category.
// Step 2: Manage session items — shows a card with "Add New" and "Next".
// When "Add New" is clicked a new editable card is inserted at the top.

class CreateSessionScreen extends StatefulWidget {
  const CreateSessionScreen({Key? key}) : super(key: key);

  @override
  State<CreateSessionScreen> createState() => _CreateSessionScreenState();
}

class _CreateSessionScreenState extends State<CreateSessionScreen>
    with SingleTickerProviderStateMixin {
  // Step control
  bool _secondStep = false;

  // Step 1 controllers
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _tagController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  String? _selectedCategory; // holds category id as string
  // Categories loaded from backend (category table) as {id, name}
  List<Map<String, dynamic>> _categories = [];
  bool _loadingCategories = true;

  // Optional: existing sessions loaded from backend (sessions table)
  List<Map<String, dynamic>> _existingSessions = [];

  // When creating available_times we want to associate them with a session.
  // This will hold the session id created in step 1 (null if not created yet).
  int? _createdSessionId;

  @override
  void initState() {
    super.initState();
    _fetchCategories();
    _fetchExistingSessions();
  }

  Future<void> _fetchCategories() async {
    setState(() => _loadingCategories = true);
    try {
      final api = dotenv.env['API_BASE_URL'] ?? '';
      if (api.isEmpty) throw Exception('API_BASE_URL not set');
      final url = Uri.parse('$api/api/categories');
      final resp = await http.get(url);
      if (resp.statusCode == 200) {
        final body = jsonDecode(resp.body) as List<dynamic>;
        final list = <Map<String, dynamic>>[];
        for (final e in body) {
          if (e is Map<String, dynamic>) {
            final id =
                (e['id'] ?? e['category_id'] ?? e['ID'] ?? '').toString();
            final name =
                (e['name'] ?? e['title'] ?? e['category'] ?? '').toString();
            if (id.isNotEmpty && name.isNotEmpty)
              list.add({'id': id, 'name': name});
          }
        }
        if (list.isNotEmpty) setState(() => _categories = list);
      } else {
        debugPrint(
          'fetchCategories: non-200 status ${resp.statusCode} body=${resp.body}',
        );
      }
    } catch (e, st) {
      // Log error to help debug why categories aren't loaded (e.g. missing .env or network)
      debugPrint('fetchCategories failed: $e');
      debugPrint(st.toString());
    } finally {
      setState(() => _loadingCategories = false);
    }
  }

  Future<void> _fetchExistingSessions() async {
    try {
      final api = dotenv.env['API_BASE_URL'] ?? '';
      if (api.isEmpty) return;
      final url = Uri.parse('$api/api/sessions');
      final resp = await http.get(url);
      if (resp.statusCode == 200) {
        final body = jsonDecode(resp.body) as List<dynamic>;
        setState(() {
          _existingSessions = body.whereType<Map<String, dynamic>>().toList();
        });
      }
    } catch (_) {}
  }

  Future<void> _applyExistingSession(Map<String, dynamic> s) async {
    // Prefill title, tag and category if present in the session record
    final sTitle = (s['title'] ?? s['name'] ?? '').toString();
    final sTag = (s['tag'] ?? s['tag_text'] ?? '').toString();
    // session may provide category id or name
    final catVal =
        (s['category'] ?? s['category_name'] ?? s['categoryId'] ?? '')
            .toString();
    String? matchedId;
    if (catVal.isNotEmpty && _categories.isNotEmpty) {
      // try match by id first
      final byId =
          _categories.where((c) => c['id']?.toString() == catVal).toList();
      if (byId.isNotEmpty) matchedId = byId.first['id']?.toString();
      if (matchedId == null || matchedId.isEmpty) {
        // try match by name (case-insensitive)
        final byName =
            _categories
                .where(
                  (c) =>
                      c['name']?.toString().toLowerCase() ==
                      catVal.toLowerCase(),
                )
                .toList();
        if (byName.isNotEmpty) matchedId = byName.first['id']?.toString();
      }
    }

    setState(() {
      if (sTitle.isNotEmpty) _titleController.text = sTitle;
      if (sTag.isNotEmpty) _tagController.text = sTag;
      if (matchedId != null && matchedId.isNotEmpty)
        _selectedCategory = matchedId;
    });
  }

  // Step 2: animated list of session items
  final GlobalKey<AnimatedListState> _listKey = GlobalKey<AnimatedListState>();
  final List<_SessionItem> _items = [];

  @override
  void dispose() {
    _titleController.dispose();
    _tagController.dispose();
    _priceController.dispose();
    for (final it in _items) {
      it.controller.dispose();
    }
    super.dispose();
  }

  // Replace simple navigation to step 2 with session creation when needed
  Future<void> _goToStep2() async {
    // If already created, just proceed
    if (_createdSessionId != null) {
      setState(() => _secondStep = true);
      return;
    }

    // Validate required fields for session creation
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a title before proceeding')),
      );
      return;
    }

    try {
      final id = await _createSession();
      if (id != null) {
        setState(() {
          _createdSessionId = id;
          _secondStep = true;
          // Ensure any in-memory items created earlier are associated with this new session
          for (final it in _items) {
            if (it.sessionId == null) it.sessionId = id;
          }
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to create session on server')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Create session failed: ${e.toString()}')),
      );
    }
  }

  // Create session on backend using values from step 1 and return the created session id
  Future<int?> _createSession() async {
    final api = dotenv.env['API_BASE_URL'] ?? '';
    if (api.isEmpty) throw Exception('API_BASE_URL not set');
    final url = Uri.parse('$api/api/sessions');

    // attempt to read current logged-in user id to set as tutor_id
    int? tutorId;
    try {
      final prefs = await SharedPreferences.getInstance();
      // try common keys and use prefs.get to avoid type errors when value was stored as int
      final keys = ['user_id', 'userId', 'id', 'uid'];
      for (final k in keys) {
        try {
          final raw = prefs.get(k);
          if (raw == null) continue;
          if (raw is int) {
            tutorId = raw;
            break;
          }
          if (raw is String) {
            final parsed = int.tryParse(raw);
            if (parsed != null) {
              tutorId = parsed;
              break;
            }
          }
          // last resort: try to parse toString()
          final parsed = int.tryParse(raw.toString());
          if (parsed != null) {
            tutorId = parsed;
            break;
          }
        } catch (_) {
          // ignore and try next key
        }
      }
    } catch (e) {
      debugPrint('Could not read user_id from prefs when creating session: $e');
    }

    // Normalize category to integer when possible
    int? categoryId;
    try {
      if (_selectedCategory != null) {
        categoryId = int.tryParse(_selectedCategory!.toString());
      }
    } catch (_) {}

    final priceText = _priceController.text.trim();

    // Build explicit payload so tutor_id and price keys are always present (helps debugging/server-side handling)
    final body = <String, dynamic>{
      'title': _titleController.text.trim(),
      'skill_tag': _tagController.text.trim(),
      'category_id': categoryId ?? _selectedCategory,
      'tutor_id': tutorId, // may be null
      'price': priceText.isNotEmpty ? priceText : null,
    };

    debugPrint(
      'POST /api/sessions payload keys: title=${body['title']}, category_id=${body['category_id']}, tutor_id=${body['tutor_id']}, price=${body['price']}',
    );
    debugPrint('Full payload JSON: ${jsonEncode(body)}');

    final resp = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(body),
    );

    // If server returned success, try parse id. Otherwise throw with details so caller can show message.
    if (resp.statusCode == 200 || resp.statusCode == 201) {
      try {
        final parsed = jsonDecode(resp.body);
        if (parsed is Map<String, dynamic>) {
          final cand =
              parsed['id'] ?? parsed['session_id'] ?? parsed['sessionId'];
          if (cand != null) return _toInt(cand);
        }
        // If body wasn't a map or didn't include id, still return null but log
        debugPrint(
          'Create session succeeded but no id in response: ${resp.body}',
        );
        return null;
      } catch (e) {
        // parse error
        throw Exception(
          'Create session: failed to parse response: ${e.toString()} -- body: ${resp.body}',
        );
      }
    }

    // non-successful response: include status and body to help debugging
    String bodyText = resp.body;
    // try to pretty print json if possible
    try {
      final decoded = jsonDecode(resp.body);
      bodyText =
          decoded is Map || decoded is List ? jsonEncode(decoded) : resp.body;
    } catch (_) {}
    debugPrint('Create session failed: ${resp.statusCode} ${bodyText}');
    throw Exception('Create session failed: ${resp.statusCode} ${bodyText}');
  }

  void _addNewItem() {
    // create a new item and insert at index 0, then open editor modal immediately
    final newItem = _SessionItem(
      controller: TextEditingController(),
      isEditing: false,
      // defaults
      id: null,
      day: '',
      time: '',
      capacity: 0,
      topicTitle: '',
      topicDescription: '',
      ongoing: false,
    );
    // associate with created session if available so POST will include session_id
    newItem.sessionId = _createdSessionId;
    _items.insert(0, newItem);
    try {
      _listKey.currentState?.insertItem(0);
    } catch (_) {}

    // open editor for the newly created item
    Future.delayed(const Duration(milliseconds: 80), () {
      if (mounted) _showEditDialog(newItem, 0, isNew: true);
    });
  }

  // Show modal editor that matches Group 155 layout. On save, optimistic update the UI
  Future<void> _showEditDialog(
    _SessionItem item,
    int index, {
    bool isNew = false,
  }) async {
    // Day dropdown options
    const dayOptions = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];

    String selectedDay = item.day;
    // Parse existing time into start/end if it follows 'start-end' format
    String parseStart(String t) {
      if (t.isEmpty) return '';
      final parts = t.split('-');
      return parts.isNotEmpty ? parts[0] : t;
    }

    String parseEnd(String t) {
      if (t.isEmpty) return '';
      final parts = t.split('-');
      return parts.length > 1 ? parts[1] : '';
    }

    final startCtrl = TextEditingController(text: parseStart(item.time));
    final endCtrl = TextEditingController(text: parseEnd(item.time));
    final capacityCtrl = TextEditingController(
      text: item.capacity?.toString() ?? '',
    );
    final titleCtrl = TextEditingController(text: item.topicTitle);
    final descCtrl = TextEditingController(text: item.topicDescription);

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Edit Slot'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // First row: Day dropdown and Capacity (Cap) to avoid horizontal overflow
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: selectedDay.isNotEmpty ? selectedDay : null,
                        items:
                            dayOptions
                                .map(
                                  (d) => DropdownMenuItem<String>(
                                    value: d,
                                    child: Text(d),
                                  ),
                                )
                                .toList(),
                        decoration: const InputDecoration(labelText: 'Day'),
                        onChanged: (v) => selectedDay = v ?? '',
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 80,
                      child: TextField(
                        controller: capacityCtrl,
                        decoration: const InputDecoration(labelText: 'Cap'),
                        keyboardType: TextInputType.number,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Second row: Start and End times (split into their own row)
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: startCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Start (e.g. 09:00)',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: endCtrl,
                        decoration: const InputDecoration(
                          labelText: 'End (e.g. 10:00)',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'Topic Title'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: descCtrl,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Topic Description',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                // basic validation
                final t = titleCtrl.text.trim();
                final d = selectedDay.trim();
                final s = startCtrl.text.trim();
                final e = endCtrl.text.trim();
                if (t.isEmpty || d.isEmpty || s.isEmpty || e.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Please fill Day, Start, End and Topic Title',
                      ),
                    ),
                  );
                  return;
                }
                Navigator.of(ctx).pop(true);
              },
              child: const Text('Done'),
            ),
          ],
        );
      },
    );

    if (saved != true) return;

    // optimistic update to UI
    final newDay = selectedDay.trim();
    final newStart = startCtrl.text.trim();
    final newEnd = endCtrl.text.trim();
    // store time as requested format '00-00' using provided start and end
    final combinedTime =
        '${newStart.isNotEmpty ? newStart : ''}-${newEnd.isNotEmpty ? newEnd : ''}';
    final newCapacity = int.tryParse(capacityCtrl.text.trim()) ?? 0;
    final newTitle = titleCtrl.text.trim();
    final newDesc = descCtrl.text.trim();

    setState(() {
      item.day = newDay;
      item.time = combinedTime;
      item.capacity = newCapacity;
      item.topicTitle = newTitle;
      item.topicDescription = newDesc;
      // update visible text to the topic title
      item.controller.text = newTitle;
    });

    // Save to backend (create if no id). For new records, set ongoing=false by default.
    try {
      Map<String, dynamic>? resp;
      if (item.id == null) {
        resp = await _postAvailableTime(
          sessionId: item.sessionId ?? _createdSessionId,
          day: newDay,
          time: combinedTime,
          capacity: newCapacity,
          topicTitle: newTitle,
          topicDescription: newDesc,
          ongoing: false,
          booked: item.booked ?? 0,
        );
      } else {
        // update only the fields we allow the user to change from UI
        resp = await _updateAvailableTime(item.id!, {
          'day': newDay,
          'time': combinedTime,
          'capacity': newCapacity,
          'topic_title': newTitle,
          'topic_description': newDesc,
        });
      }

      final idVal = resp?['id'];
      if (idVal != null) {
        setState(() {
          item.id = _toInt(idVal);
          // if server returned session_id, store it on item for future edits
          final sVal = resp?['session_id'] ?? resp?['sessionId'];
          if (sVal != null) item.sessionId = _toInt(sVal);
        });
        // Use top notification instead of bottom Snackbar for saved confirmation
        _showTopNotification('Saved', success: true);
      } else {
        _showTopNotification(
          'Saved locally; could not persist to server',
          success: false,
        );
      }
    } catch (e) {
      // network failure - leave optimistic data but inform the user with top notification
      _showTopNotification('Save failed: ${e.toString()}', success: false);
    }
  }

  // Update an existing available_time via PUT
  Future<Map<String, dynamic>?> _updateAvailableTime(
    int id,
    Map<String, dynamic> body,
  ) async {
    final api = dotenv.env['API_BASE_URL'] ?? '';
    if (api.isEmpty) throw Exception('API_BASE_URL not set');
    final url = Uri.parse('$api/api/available-times/$id');
    final resp = await http.put(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(body),
    );
    if (resp.statusCode == 200) {
      final parsed = jsonDecode(resp.body) as Map<String, dynamic>;
      return parsed;
    }
    return null;
  }

  // Delete an available_time via DELETE. Returns true if deleted.
  Future<bool> _deleteAvailableTime(int id) async {
    final api = dotenv.env['API_BASE_URL'] ?? '';
    if (api.isEmpty) throw Exception('API_BASE_URL not set');
    final url = Uri.parse('$api/api/available-times/$id');
    final resp = await http.delete(url);
    if (resp.statusCode == 200) return true;
    // Some backends return 204 for delete success
    if (resp.statusCode == 204) return true;
    return false;
  }

  // Helper to normalize id-like values to int?
  int? _toInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value);
    try {
      return int.tryParse(value.toString());
    } catch (_) {
      return null;
    }
  }

  // Show a brief top notification card using an OverlayEntry
  void _showTopNotification(String message, {bool success = true}) {
    final overlay = Overlay.of(context);
    if (overlay == null) return;

    late OverlayEntry overlayEntry;
    overlayEntry = OverlayEntry(
      builder: (ctx) {
        final topPadding = MediaQuery.of(ctx).padding.top + 8.0;
        return Positioned(
          top: topPadding,
          left: 12,
          right: 12,
          child: Material(
            color: Colors.transparent,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: success ? Colors.green[700] : Colors.red[700],
                borderRadius: BorderRadius.circular(8),
                boxShadow: const [
                  BoxShadow(color: Colors.black26, blurRadius: 8),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      message,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () {
                      try {
                        overlayEntry.remove();
                      } catch (_) {}
                    },
                    icon: const Icon(
                      Icons.close,
                      color: Colors.white,
                      size: 18,
                    ),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    overlay.insert(overlayEntry);
    // auto-dismiss after a short duration
    Timer(const Duration(milliseconds: 2800), () {
      try {
        overlayEntry.remove();
      } catch (_) {}
    });
  }

  // POST helper
  Future<Map<String, dynamic>?> _postAvailableTime({
    int? sessionId,
    required String day,
    required String time,
    required int capacity,
    required String topicTitle,
    required String topicDescription,
    required bool ongoing,
    required int booked,
  }) async {
    final api = dotenv.env['API_BASE_URL'] ?? '';
    if (api.isEmpty) throw Exception('API_BASE_URL not set');

    // attempt to read user_id from SharedPreferences
    int? userId;
    try {
      final prefs = await SharedPreferences.getInstance();
      // prefer get(...) which returns dynamic to avoid casting errors
      final keys = ['user_id', 'userId', 'id', 'uid'];
      for (final k in keys) {
        try {
          final raw = prefs.get(k);
          if (raw == null) continue;
          if (raw is int) {
            userId = raw;
            break;
          }
          if (raw is String) {
            final parsed = int.tryParse(raw);
            if (parsed != null) {
              userId = parsed;
              break;
            }
          }
          final parsed = int.tryParse(raw.toString());
          if (parsed != null) {
            userId = parsed;
            break;
          }
        } catch (_) {}
      }
    } catch (e) {
      debugPrint('Could not read user_id from prefs: $e');
    }

    final url = Uri.parse('$api/api/available-times');

    final body = <String, dynamic>{
      if (userId != null) 'user_id': userId,
      if (sessionId != null) 'session_id': sessionId,
      'day': day,
      'time': time,
      'capacity': capacity,
      'topic_title': topicTitle,
      'topic_description': topicDescription,
      'ongoing': ongoing,
      'booked': booked,
    };

    debugPrint('POST /api/available-times payload: $body');

    final resp = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(body),
    );
    if (resp.statusCode == 200 || resp.statusCode == 201) {
      try {
        final parsed = jsonDecode(resp.body) as Map<String, dynamic>;
        return parsed;
      } catch (e) {
        debugPrint(
          'Failed to parse available-times response: ${e.toString()} body=${resp.body}',
        );
        throw Exception('Failed to parse server response');
      }
    }

    // Non-success -- include body/status to help debugging
    String bodyText = resp.body;
    try {
      final decoded = jsonDecode(resp.body);
      bodyText =
          decoded is Map || decoded is List ? jsonEncode(decoded) : resp.body;
    } catch (_) {}
    debugPrint(
      'POST /api/available-times failed: ${resp.statusCode} ${bodyText}',
    );
    throw Exception('POST failed: ${resp.statusCode} ${bodyText}');
  }

  // Save all unsaved items when Next is pressed
  Future<void> _saveAllItems() async {
    bool anyError = false;
    for (var i = 0; i < _items.length; i++) {
      final it = _items[i];
      if (it.id == null) {
        // require basic fields
        if (it.topicTitle.trim().isEmpty ||
            it.day.trim().isEmpty ||
            it.time.trim().isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Please edit all cards and fill Day, Time and Topic Title before proceeding',
              ),
            ),
          );
          return;
        }
        try {
          final resp = await _postAvailableTime(
            sessionId: it.sessionId ?? _createdSessionId,
            day: it.day,
            time: it.time,
            capacity: it.capacity ?? 0,
            topicTitle: it.topicTitle,
            topicDescription: it.topicDescription,
            ongoing: it.ongoing ?? false,
            booked: it.booked ?? 0,
          );
          if (resp != null && resp['id'] != null) {
            setState(() => it.id = _toInt(resp['id']));
            // if server returned session_id, store it on item for future edits
            final sVal = resp['session_id'] ?? resp['sessionId'];
            if (sVal != null) it.sessionId = _toInt(sVal);
          } else {
            anyError = true;
          }
        } catch (_) {
          anyError = true;
        }
      }
    }
    if (anyError) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Some items could not be saved.')),
      );
    } else {
      // Show a top notification instead of bottom Snackbar when create succeeds
      _showTopNotification('All items saved', success: true);
      // proceed to next stage if needed
    }
  }

  void _removeItem(int index) async {
    if (index < 0 || index >= _items.length) return;
    final removed = _items[index];

    // If persisted on server, attempt delete first
    if (removed.id != null) {
      try {
        final ok = await _deleteAvailableTime(removed.id!);
        if (!ok) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Failed to delete on server')),
          );
          return; // do not remove locally if server delete failed
        }
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Delete failed: ${e.toString()}')),
        );
        return;
      }
    }

    // remove locally and animate
    final removedItem = _items.removeAt(index);
    try {
      _listKey.currentState?.removeItem(
        index,
        (context, animation) => SizeTransition(
          sizeFactor: animation,
          child: _buildItemCard(removedItem, index),
        ),
      );
    } catch (_) {}
    try {
      removedItem.controller.dispose();
    } catch (_) {}
  }

  Widget _buildItemCard(_SessionItem item, int index) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: item.controller,
                focusNode: item.focusNode,
                readOnly: true, // always readOnly; edits happen in modal
                decoration: InputDecoration(
                  hintText: 'Enter topic title',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              icon: const Icon(Icons.edit),
              onPressed: () => _showEditDialog(item, index),
            ),
            IconButton(
              icon: const Icon(Icons.delete),
              onPressed: () => _removeItem(index),
            ),
          ],
        ),
      ),
    );
  }

  Widget _existingSessionsWidget() {
    if (_existingSessions.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Existing sessions',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 120,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _existingSessions.length,
              itemBuilder: (ctx, i) {
                final s = _existingSessions[i];
                final title = (s['title'] ?? s['name'] ?? '').toString();
                final cat =
                    (s['category'] ?? s['category_name'] ?? '').toString();
                return GestureDetector(
                  onTap: () => _applyExistingSession(s),
                  child: Card(
                    margin: const EdgeInsets.only(right: 10),
                    child: Container(
                      width: 220,
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            cat,
                            style: const TextStyle(color: Colors.black54),
                          ),
                          const Spacer(),
                          TextButton(
                            onPressed: () => _applyExistingSession(s),
                            child: const Text('Use'),
                          ),
                        ],
                      ),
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

  Widget _stepOne(BuildContext ctx) {
    return Column(
      children: [
        // header area mimicking the provided design
        Container(
          color: Colors.yellow[700],
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          width: double.infinity,
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.black),
                onPressed: () => Navigator.of(context).pop(),
                tooltip: 'Back',
              ),
              const SizedBox(width: 8),
              const Text(
                'Set Up Available Times',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
        // form
        Padding(
          padding: const EdgeInsets.all(12.0),
          child: Column(
            children: [
              _roundedInput('Title:', _titleController),
              const SizedBox(height: 10),
              _roundedInput('Tag:', _tagController),
              const SizedBox(height: 10),
              _categoryDropdown(),
              const SizedBox(height: 10),
              _roundedInput('Price:', _priceController),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.black,
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    onPressed: () {
                      // Next: proceed to step 2
                      _goToStep2();
                    },
                    child: const Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 10,
                      ),
                      child: Text('Next'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // existing sessions horizontal list
              _existingSessionsWidget(),
            ],
          ),
        ),
        const Expanded(child: SizedBox()),
      ],
    );
  }

  Widget _roundedInput(String label, TextEditingController controller) {
    return Row(
      children: [
        SizedBox(width: 70, child: Text(label)),
        Expanded(
          child: TextField(
            controller: controller,
            decoration: InputDecoration(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _categoryDropdown() {
    return Row(
      children: [
        const SizedBox(width: 8),
        const SizedBox(width: 62, child: Text('Category:')),
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.black54),
              borderRadius: BorderRadius.circular(12),
            ),
            child: DropdownButtonHideUnderline(
              child:
                  _loadingCategories
                      ? const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12.0),
                        child: Center(
                          child: SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        ),
                      )
                      // If categories list is empty show a helpful message so area is visible
                      : (_categories.isEmpty
                          ? Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12.0),
                            child: Row(
                              children: [
                                const Expanded(
                                  child: Text(
                                    'No categories available',
                                    style: TextStyle(color: Colors.black54),
                                  ),
                                ),
                                TextButton(
                                  onPressed: () {
                                    // re-try loading categories
                                    _fetchCategories();
                                  },
                                  child: const Text('Retry'),
                                ),
                              ],
                            ),
                          )
                          : DropdownButton<String>(
                            isExpanded: true,
                            value: _selectedCategory,
                            hint: const Text('Select category'),
                            items:
                                _categories
                                    .map(
                                      (c) => DropdownMenuItem<String>(
                                        value: c['id']?.toString(),
                                        child: Text(
                                          c['name']?.toString() ?? '',
                                        ),
                                      ),
                                    )
                                    .toList(),
                            onChanged:
                                (v) => setState(() => _selectedCategory = v),
                          )),
            ),
          ),
        ),
      ],
    );
  }

  Widget _stepTwo(BuildContext ctx) {
    return Column(
      children: [
        Container(
          color: Colors.yellow[700],
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          width: double.infinity,
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.black),
                onPressed: () => setState(() => _secondStep = false),
                tooltip: 'Back',
              ),
              const SizedBox(width: 8),
              const Text(
                'Create Session',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),

        // top card with Add New and Next
        Card(
          margin: const EdgeInsets.symmetric(horizontal: 12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                ElevatedButton.icon(
                  onPressed: _addNewItem,
                  icon: const Icon(Icons.add),
                  label: const Text('Add New'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: Colors.black,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ),
                const Spacer(),
                ElevatedButton(
                  onPressed: () async {
                    // Save all items before proceeding
                    await _saveAllItems();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: Colors.black,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    elevation: 2,
                  ),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                    child: Text('Create'),
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 10),

        // animated list of items
        Expanded(
          child: AnimatedList(
            key: _listKey,
            initialItemCount: _items.length,
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemBuilder: (context, index, animation) {
              final item = _items[index];
              return SizeTransition(
                sizeFactor: animation,
                child: _buildItemCard(item, index),
              );
            },
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAF6ED),
      body: SafeArea(
        child: _secondStep ? _stepTwo(context) : _stepOne(context),
      ),
    );
  }
}

// Simple model for a session item to make editing easier
class _SessionItem {
  final TextEditingController controller;
  final FocusNode focusNode = FocusNode();
  bool isEditing;

  // persisted id in available_times table
  int? id;
  int? sessionId;
  String day;
  String time;
  int? capacity;
  String topicTitle;
  String topicDescription;
  int? booked;
  bool? ongoing;

  _SessionItem({
    required this.controller,
    this.isEditing = false,
    this.id,
    // removed sessionId and booked from constructor params (fields remain)
    this.day = '',
    this.time = '',
    this.capacity,
    this.topicTitle = '',
    this.topicDescription = '',
    this.ongoing,
  });
}
