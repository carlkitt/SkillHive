import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:skillhive/widgets/remote_asset.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FloatingMission extends StatefulWidget {
  final List<Map<String, dynamic>> dailyMissions;
  final List<Map<String, dynamic>> weeklyMissions;

  const FloatingMission({
    Key? key,
    required this.dailyMissions,
    required this.weeklyMissions,
  }) : super(key: key);

  @override
  State<FloatingMission> createState() => _FloatingMissionState();
}

class _FloatingMissionState extends State<FloatingMission>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  Offset position = const Offset(20, 400);
  Offset _previousPosition = const Offset(20, 400);
  bool showDailyPopup = false;
  bool showWeeklyPopup = false;
  bool showSplitIcons = false;
  bool visible = true; // whether the floating icon is visible
  bool showTrash = false; // whether to show the bottom trash drop area
  bool dragHover = false; // drag hovering over trash
  bool isAccepted = false; // whether last drag was accepted by trash
  late List<bool> dailyChecked;
  late List<bool> weeklyChecked;
  Size? screenSize;
  DateTime? _tapDownTime;
  Offset? _tapDownPos;

  // Animation fields
  late AnimationController _controller;
  late Animation<double> _splitAnim;
  // Snap (position) animation
  late AnimationController _snapController;
  late Animation<Offset> _snapAnim;

  @override
  void initState() {
    super.initState();
    // observe metrics changes (orientation)
    WidgetsBinding.instance.addObserver(this);
    // load saved position & visibility
    _loadSavedState();
    dailyChecked = List<bool>.from(
      widget.dailyMissions.map((m) => m['done'] ?? false),
    );
    weeklyChecked = List<bool>.from(
      widget.weeklyMissions.map((m) => m['done'] ?? false),
    );
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _splitAnim = CurvedAnimation(parent: _controller, curve: Curves.easeInOut);
    _snapController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
    );
    _snapAnim = Tween<Offset>(
      begin: position,
      end: position,
    ).animate(_snapController);
    _snapController.addListener(() {
      setState(() {
        position = _snapAnim.value;
      });
    });
  }

  Future<void> _loadSavedState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final currentOrient = _orientationString();
      final xKey = 'floating_x_$currentOrient';
      final yKey = 'floating_y_$currentOrient';
      final dx = prefs.getDouble(xKey);
      final dy = prefs.getDouble(yKey);
      final vis = prefs.getBool('floating_visible');

      if ((dx != null && dy != null)) {
        if (!mounted) return;
        setState(() {
          position = Offset(dx, dy);
          if (vis != null) visible = vis;
        });
      } else {
        // compute a safe percentage-based default using window metrics
        final def = _defaultPositionForOrientation(currentOrient);
        if (!mounted) return;
        setState(() {
          position = def;
          if (vis != null) visible = vis;
        });
        // persist the default for this orientation so it will be restored next time
        await prefs.setDouble(xKey, position.dx);
        await prefs.setDouble(yKey, position.dy);
        if (vis != null) await prefs.setBool('floating_visible', vis);
      }
    } catch (_) {}
  }

  Future<void> _saveState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final orient = _orientationString();
      final xKey = 'floating_x_$orient';
      final yKey = 'floating_y_$orient';
      await prefs.setDouble(xKey, position.dx);
      await prefs.setDouble(yKey, position.dy);
      await prefs.setBool('floating_visible', visible);
    } catch (_) {}
  }

  String _orientationString() {
    final size = WidgetsBinding.instance.window.physicalSize;
    return size.width > size.height ? 'landscape' : 'portrait';
  }

  Offset _defaultPositionForOrientation(String orient) {
    // Use window metrics to compute logical size and safe-area aware defaults.
    final window = WidgetsBinding.instance.window;
    final dpr = window.devicePixelRatio;
    final logical = Size(
      window.physicalSize.width / dpr,
      window.physicalSize.height / dpr,
    );
    final paddingLeft = window.viewPadding.left / dpr;
    final paddingTop = window.viewPadding.top / dpr;
    final paddingRight = window.viewPadding.right / dpr;
    final paddingBottom = window.viewPadding.bottom / dpr;
    final usableWidth = logical.width - paddingLeft - paddingRight;
    final usableHeight = logical.height - paddingTop - paddingBottom;

    // Left margin of 4% of usable width or 16 logical px, whichever is larger.
    final left = (usableWidth * 0.04).clamp(16.0, usableWidth);

    if (orient == 'landscape') {
      // place roughly mid-vertical in landscape
      final y = paddingTop + usableHeight * 0.5;
      return Offset(
        paddingLeft + left,
        y.clamp(paddingTop + 8, logical.height - paddingBottom - 64),
      );
    }

    // portrait: lower-third position
    final y = paddingTop + usableHeight * 0.72;
    return Offset(
      paddingLeft + left,
      y.clamp(paddingTop + 8, logical.height - paddingBottom - 64),
    );
  }

  @override
  void didChangeMetrics() {
    super.didChangeMetrics();
    // Handle orientation change: if stored orientation differs, reset position
    _handleOrientationChange();
  }

  Future<void> _handleOrientationChange() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final current = _orientationString();
      final xKey = 'floating_x_$current';
      final yKey = 'floating_y_$current';
      final dx = prefs.getDouble(xKey);
      final dy = prefs.getDouble(yKey);
      if (dx != null && dy != null) {
        if (!mounted) return;
        setState(() {
          position = Offset(dx, dy);
        });
      } else {
        final def = _defaultPositionForOrientation(current);
        if (!mounted) return;
        setState(() {
          position = def;
        });
        await prefs.setDouble(xKey, position.dx);
        await prefs.setDouble(yKey, position.dy);
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _controller.dispose();
    _snapController.dispose();
    super.dispose();
  }

  void _onDragEnd(DraggableDetails details) {
    final RenderBox? renderBox = context.findRenderObject() as RenderBox?;
    if (renderBox != null && screenSize != null) {
      final Offset offset = renderBox.globalToLocal(details.offset);
      double x = offset.dx;
      double y = offset.dy;
      // Stick to left or right
      if (x < screenSize!.width / 2) {
        x = 10;
      } else {
        x = screenSize!.width - 70;
      }
      // Clamp y
      y = y.clamp(10, screenSize!.height - 90);
      setState(() {
        position = Offset(x, y);
      });
      _saveState();
    }
  }

  void _closeAllPopups() {
    setState(() {
      showDailyPopup = false;
      showWeeklyPopup = false;
      showSplitIcons = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    screenSize ??= MediaQuery.of(context).size;
    return Stack(
      children: [
        // Daily Missions Popup
        if (showDailyPopup)
          Positioned.fill(
            child: GestureDetector(
              onTap: _closeAllPopups,
              child: Container(
                color: Colors.black54.withOpacity(0.2),
                child: Center(
                  child: GestureDetector(
                    onTap: () {}, // Prevent tap propagation
                    child: _buildMissionPopup(
                      title: "Daily Missions",
                      missions: widget.dailyMissions,
                      checked: dailyChecked,
                    ),
                  ),
                ),
              ),
            ),
          ),
        // Weekly Missions Popup
        if (showWeeklyPopup)
          Positioned.fill(
            child: GestureDetector(
              onTap: _closeAllPopups,
              child: Container(
                color: Colors.black54.withOpacity(0.2),
                child: Center(
                  child: GestureDetector(
                    onTap: () {}, // Prevent tap propagation
                    child: _buildMissionPopup(
                      title: "Weekly Missions",
                      missions: widget.weeklyMissions,
                      checked: weeklyChecked,
                    ),
                  ),
                ),
              ),
            ),
          ),
        // Floating draggable icon or split icons
        if (visible && !showSplitIcons && !showDailyPopup && !showWeeklyPopup)
          Positioned(
            left: position.dx,
            top: position.dy,
            child: Draggable<String>(
              data: 'floating',
              feedback: _buildFloatingIcon(Icons.flag, Colors.orange),
              childWhenDragging: Container(),
              onDragStarted: () {
                setState(() {
                  showTrash = true;
                });
              },
              onDragCompleted: () async {
                // accepted by drag target
                setState(() {
                  isAccepted = true;
                  _previousPosition = position;
                  visible = false;
                  showTrash = false;
                });
                await _saveState();
                // show undo snackbar
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: const Text('Floating icon removed'),
                    action: SnackBarAction(
                      label: 'UNDO',
                      onPressed: () async {
                        setState(() {
                          visible = true;
                          position = _previousPosition;
                        });
                        await _saveState();
                      },
                    ),
                    duration: const Duration(seconds: 4),
                  ),
                );
              },
              onDragEnd: (details) {
                // hide trash unless accepted
                if (!isAccepted) {
                  setState(() {
                    showTrash = false;
                  });
                }
                // reset accepted flag for next drag
                isAccepted = false;
                _onDragEnd(details);
              },
              child: Listener(
                onPointerDown: (ev) {
                  _tapDownTime = DateTime.now();
                  _tapDownPos = ev.position;
                },
                onPointerUp: (ev) {
                  final down = _tapDownTime;
                  final start = _tapDownPos;
                  if (down != null && start != null) {
                    final dur = DateTime.now().difference(down);
                    final dist = (ev.position - start).distance;
                    if (dur < const Duration(milliseconds: 280) && dist < 12) {
                      setState(() {
                        showSplitIcons = true;
                      });
                      _controller.forward(from: 0);
                    }
                  }
                },
                child: _buildFloatingIcon(Icons.flag, Colors.orange),
              ),
            ),
          ),
        // Trash drop area shown when dragging (long-press) begins
        if (showTrash)
          Positioned(
            left: 0,
            right: 0,
            bottom: 24,
            child: DragTarget<String>(
              onWillAccept: (data) {
                final ok = data == 'floating';
                setState(() => dragHover = ok);
                return ok;
              },
              onLeave: (data) {
                setState(() => dragHover = false);
              },
              onAccept: (data) async {
                // handled by onDragCompleted; set flags here as safety
                setState(() {
                  dragHover = false;
                  isAccepted = true;
                  _previousPosition = position;
                  showTrash = false;
                  visible = false;
                });
                await _saveState();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: const Text('Floating icon removed'),
                    action: SnackBarAction(
                      label: 'UNDO',
                      onPressed: () async {
                        setState(() {
                          visible = true;
                          position = _previousPosition;
                        });
                        await _saveState();
                      },
                    ),
                    duration: const Duration(seconds: 4),
                  ),
                );
              },
              builder: (context, candidateData, rejectedData) {
                return Center(
                  child: Container(
                    width: 160,
                    height: 64,
                    decoration: BoxDecoration(
                      color: dragHover ? Colors.redAccent : Colors.black54,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.delete, color: Colors.white),
                        const SizedBox(width: 8),
                        Text(
                          'Drop to remove',
                          style: TextStyle(color: Colors.white, fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        if (showSplitIcons && !showDailyPopup && !showWeeklyPopup)
          Positioned.fill(
            child: GestureDetector(
              // When tapping outside, reverse the split animation then
              // return to the single floating icon (original position).
              onTap: () {
                // reverse split animation then smoothly snap the floating icon
                _controller.reverse().then((_) {
                  if (!mounted) return;
                  if (screenSize != null) {
                    final mid = (screenSize!.width) / 2;
                    final snapX =
                        position.dx < mid ? 10.0 : (screenSize!.width - 70.0);
                    final snapY = position.dy.clamp(
                      10.0,
                      screenSize!.height - 90.0,
                    );

                    _snapAnim = Tween<Offset>(
                      begin: position,
                      end: Offset(snapX, snapY),
                    ).animate(
                      CurvedAnimation(
                        parent: _snapController,
                        curve: Curves.easeOut,
                      ),
                    );
                    _snapController.forward(from: 0).whenComplete(() {
                      if (!mounted) return;
                      setState(() {
                        position = Offset(snapX, snapY);
                        showSplitIcons = false;
                      });
                    });
                  } else {
                    setState(() => showSplitIcons = false);
                  }
                });
              },
              child: Stack(
                children: [
                  // dim the background a little while split icons are visible
                  Positioned.fill(
                    child: Container(color: Colors.black.withOpacity(0.28)),
                  ),
                  // Daily icon (left of center)
                  AnimatedBuilder(
                    animation: _splitAnim,
                    builder: (context, child) {
                      final width = screenSize?.width ?? 400;
                      final height = screenSize?.height ?? 800;
                      final startX = position.dx;
                      final startY = position.dy;
                      final endLeftX = width / 2 - 80;
                      final endY = height / 2 - 30;
                      final leftX =
                          startX + (endLeftX - startX) * _splitAnim.value;
                      final animY = startY + (endY - startY) * _splitAnim.value;
                      return Positioned(
                        left: leftX,
                        top: animY,
                        child: GestureDetector(
                          onTap:
                              () => setState(() {
                                showDailyPopup = true;
                                showSplitIcons = false;
                              }),
                          child: _buildFloatingIcon(
                            Icons.calendar_today,
                            Colors.blue,
                          ),
                        ),
                      );
                    },
                  ),
                  // Weekly icon (right of center)
                  AnimatedBuilder(
                    animation: _splitAnim,
                    builder: (context, child) {
                      final width = screenSize?.width ?? 400;
                      final height = screenSize?.height ?? 800;
                      final startX = position.dx;
                      final startY = position.dy;
                      final endRightX = width / 2 + 20;
                      final endY = height / 2 - 30;
                      final rightX =
                          startX + (endRightX - startX) * _splitAnim.value;
                      final animY = startY + (endY - startY) * _splitAnim.value;
                      return Positioned(
                        left: rightX,
                        top: animY,
                        child: GestureDetector(
                          onTap:
                              () => setState(() {
                                showWeeklyPopup = true;
                                showSplitIcons = false;
                              }),
                          child: _buildFloatingIcon(
                            Icons.calendar_view_week,
                            Colors.green,
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildFloatingIcon(IconData icon, Color color) {
    return Material(
      color: Colors.transparent,
      child: Container(
        width: 60,
        height: 60,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 8)],
        ),
        child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: ClipOval(
            child: RemoteAsset(
              'assets/images/logo.png',
              fit: BoxFit.cover,
              backendBase:
                  dotenv.env['API_BASE_URL'] ?? 'http://localhost:3000',
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMissionPopup({
    required String title,
    required List<Map<String, dynamic>> missions,
    required List<bool> checked,
  }) {
    return Container(
      width: 340,
      padding: const EdgeInsets.all(20),
      constraints: const BoxConstraints(maxHeight: 350),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF9D6),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 16)],
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 26,
                ),
              ),
            ),
            const SizedBox(height: 18),
            ...List.generate(missions.length, (i) {
              final points = missions[i]['points'] ?? 0;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: CheckboxListTile(
                  value: checked[i],
                  onChanged: null, // Disable manual checking
                  title: Text(
                    '${missions[i]['title']} - $points points',
                    style: const TextStyle(fontSize: 16),
                  ),
                  controlAffinity: ListTileControlAffinity.leading,
                  contentPadding: EdgeInsets.zero,
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

// This file is correctly placed in lib\widgets\floating_mission.dart for learner use.
// No changes needed to the file path or code.
