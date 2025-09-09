import 'package:flutter/material.dart';
import 'package:skillhive/models/available_time.dart';
import 'package:skillhive/services/available_time_service.dart';

class AvailableTimeCard extends StatefulWidget {
  final AvailableTime slot;
  final VoidCallback? onTap;
  final VoidCallback? onDeleted;
  final ValueChanged<AvailableTime>? onUpdated;

  const AvailableTimeCard({
    Key? key,
    required this.slot,
    this.onTap,
    this.onDeleted,
    this.onUpdated,
  }) : super(key: key);

  @override
  State<AvailableTimeCard> createState() => _AvailableTimeCardState();
}

class _AvailableTimeCardState extends State<AvailableTimeCard> {
  bool _loading = false;

  void _showTopicDialog() {
    final slot = widget.slot;
    showDialog<void>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Text(slot.topicTitle.isNotEmpty ? slot.topicTitle : 'Topic'),
            content: SingleChildScrollView(
              child: Text(
                slot.topicDescription.isNotEmpty
                    ? slot.topicDescription
                    : 'No description provided.',
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Close'),
              ),
            ],
          ),
    );
  }

  Future<void> _delete() async {
    if (widget.slot.id == null) {
      // local-only item, just notify parent to remove
      widget.onDeleted?.call();
      return;
    }
    final id = widget.slot.id!;
    setState(() => _loading = true);
    try {
      final ok = await AvailableTimeService.deleteAvailableTime(id);
      if (ok) {
        widget.onDeleted?.call();
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Slot deleted')));
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Failed to delete slot')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Delete failed: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _toggleOngoing() async {
    if (widget.slot.id == null) {
      // local-only: toggle and notify parent
      final updated = AvailableTime(
        id: widget.slot.id,
        sessionId: widget.slot.sessionId,
        day: widget.slot.day,
        time: widget.slot.time,
        booked: widget.slot.booked,
        capacity: widget.slot.capacity,
        ongoing: !widget.slot.ongoing,
      );
      widget.onUpdated?.call(updated);
      return;
    }
    setState(() => _loading = true);
    try {
      final newVal = !widget.slot.ongoing;
      final resp = await AvailableTimeService.updateAvailableTime(
        widget.slot.id!,
        {'ongoing': newVal ? 1 : 0},
      );
      // merge response when possible
      final updatedMap = <String, dynamic>{};
      updatedMap.addAll(resp);
      final updated = AvailableTime.fromMap(updatedMap);
      widget.onUpdated?.call(updated);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(newVal ? 'Marked ongoing' : 'Marked not ongoing'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Update failed: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final slot = widget.slot;

    return Opacity(
      opacity: slot.ongoing ? 0.5 : 1.0,
      child: GestureDetector(
        onTap: slot.ongoing ? null : widget.onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.grey[200],
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: slot.ongoing ? Colors.grey : Colors.black26,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top row: time on left, prominent topic title + icon on right
              Row(
                children: [
                  Expanded(
                    child: Text(
                      "${slot.day}, ${slot.time}",
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  // Show topic pill when we have a title. Show icon when title OR description exists.
                  if (slot.topicTitle.isNotEmpty ||
                      slot.topicDescription.isNotEmpty)
                    Flexible(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (slot.topicTitle.isNotEmpty) ...[
                            // Subtle pill background to highlight the topic
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.amber[50],
                                borderRadius: BorderRadius.circular(6),
                              ),
                              constraints: BoxConstraints(
                                maxWidth:
                                    MediaQuery.of(context).size.width * 0.35,
                              ),
                              child: Text(
                                slot.topicTitle,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.black87,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 6),
                          ],

                          IconButton(
                            icon: Icon(
                              Icons.lightbulb_outline,
                              color: Colors.amber[800],
                              size: 20,
                            ),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                              minWidth: 36,
                              minHeight: 36,
                            ),
                            onPressed: _showTopicDialog,
                            tooltip: 'Topic',
                          ),
                        ],
                      ),
                    ),

                  // popup menu for actions
                  PopupMenuButton<String>(
                    onSelected: (v) async {
                      if (v == 'delete') await _delete();
                      if (v == 'toggle') await _toggleOngoing();
                    },
                    itemBuilder:
                        (ctx) => [
                          const PopupMenuItem(
                            value: 'toggle',
                            child: Text('Toggle Ongoing'),
                          ),
                          const PopupMenuItem(
                            value: 'delete',
                            child: Text('Delete'),
                          ),
                        ],
                    icon:
                        _loading
                            ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                            : const Icon(Icons.more_vert),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Text(
                    "Booked: ${slot.booked}/${slot.capacity}",
                    style: const TextStyle(fontSize: 12),
                  ),
                  if (slot.ongoing)
                    const Padding(
                      padding: EdgeInsets.only(left: 6),
                      child: Text(
                        "(Ongoing)",
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.red,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                ],
              ),
              // session id is intentionally not shown in the production UI
              // (it was previously used for debugging/linking)
            ],
          ),
        ),
      ),
    );
  }
}
