import 'dart:async';

class MessageEvent {
  final int? fromId; // sender user id
  final int? toId; // recipient user id (for send events)
  final String text;
  final DateTime time;
  final bool isMe;

  MessageEvent({
    this.fromId,
    this.toId,
    required this.text,
    required this.time,
    this.isMe = false,
  });
}

class MessageBus {
  MessageBus._internal();
  static final MessageBus instance = MessageBus._internal();

  final StreamController<MessageEvent> _ctrl =
      StreamController<MessageEvent>.broadcast();

  Stream<MessageEvent> get stream => _ctrl.stream;

  void emit(MessageEvent e) {
    try {
      _ctrl.add(e);
    } catch (_) {}
  }

  void dispose() {
    try {
      _ctrl.close();
    } catch (_) {}
  }
}
