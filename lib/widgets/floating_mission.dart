import 'package:flutter/material.dart';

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
    with SingleTickerProviderStateMixin {
  Offset position = const Offset(20, 400);
  bool showDailyPopup = false;
  bool showWeeklyPopup = false;
  bool showSplitIcons = false;
  late List<bool> dailyChecked;
  late List<bool> weeklyChecked;
  Size? screenSize;

  // Animation fields
  late AnimationController _controller;
  late Animation<double> _splitAnim;

  @override
  void initState() {
    super.initState();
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
  }

  @override
  void dispose() {
    _controller.dispose();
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
        if (!showSplitIcons && !showDailyPopup && !showWeeklyPopup)
          Positioned(
            left: position.dx,
            top: position.dy,
            child: Draggable(
              feedback: _buildFloatingIcon(Icons.flag, Colors.orange),
              childWhenDragging: Container(),
              onDragEnd: _onDragEnd,
              child: GestureDetector(
                onTap: () {
                  setState(() => showSplitIcons = true);
                  _controller.forward(from: 0);
                },
                child: _buildFloatingIcon(Icons.flag, Colors.orange),
              ),
            ),
          ),
        if (showSplitIcons && !showDailyPopup && !showWeeklyPopup)
          Positioned.fill(
            child: GestureDetector(
              // When tapping outside, return to the first icon
              onTap: () => setState(() => showSplitIcons = false),
              child: Stack(
                children: [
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
                      final leftX = startX + (endLeftX - startX) * _splitAnim.value;
                      final animY = startY + (endY - startY) * _splitAnim.value;
                      return Positioned(
                        left: leftX,
                        top: animY,
                        child: GestureDetector(
                          onTap: () => setState(() {
                            showDailyPopup = true;
                            showSplitIcons = false;
                          }),
                          child: _buildFloatingIcon(Icons.calendar_today, Colors.blue),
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
                      final rightX = startX + (endRightX - startX) * _splitAnim.value;
                      final animY = startY + (endY - startY) * _splitAnim.value;
                      return Positioned(
                        left: rightX,
                        top: animY,
                        child: GestureDetector(
                          onTap: () => setState(() {
                            showWeeklyPopup = true;
                            showSplitIcons = false;
                          }),
                          child: _buildFloatingIcon(Icons.calendar_view_week, Colors.green),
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
        child: Icon(icon, color: Colors.white, size: 32),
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
