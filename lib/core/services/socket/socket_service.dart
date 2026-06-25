import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;

const String _baseUrl = 'https://homecare-api-hyrl.onrender.com';

/// Manages a single Socket.IO connection shared across the app.
/// Call connect() after login, disconnect() on logout.
class SocketService {
  SocketService._();
  static final SocketService instance = SocketService._();

  IO.Socket? _socket;
  bool get isConnected => _socket?.connected == true;

  void removeMessageListener() {
    _socket?.off('message:new');
  }

  Future<void> connect() async {
    if (isConnected) return;

    final token = await FirebaseAuth.instance.currentUser?.getIdToken();
    if (token == null) {
      debugPrint('[Socket] No Firebase token — skipping connection');
      return;
    }

    _socket = IO.io(_baseUrl, IO.OptionBuilder()
        .setTransports(['websocket'])
        .setAuth({'token': token})
        .disableAutoConnect()
        .build());

    _socket!.onConnect((_) => debugPrint('[Socket] Connected'));
    _socket!.onDisconnect((_) => debugPrint('[Socket] Disconnected'));
    _socket!.onError((e) => debugPrint('[Socket] Error: $e'));

    _socket!.connect();
  }

  void disconnect() {
    _socket?.disconnect();
    _socket = null;
  }

  /// Join the room for a specific booking — call when ChatPage opens.
  void joinBooking(int bookingId) {
    _socket?.emit('join_booking', bookingId);
  }

  /// Send a message to a booking room.
  void sendMessage(int bookingId, String text) {
    _socket?.emit('message:send', {'bookingId': bookingId, 'text': text});
  }

  /// Listen for incoming messages. Returns a cleanup function — call it
  /// in the widget's dispose() to avoid duplicate listeners.
  Function onMessage(void Function(Map<String, dynamic>) handler) {
    _socket?.on('message:new', (data) {
      handler(Map<String, dynamic>.from(data as Map));
    });
    return () => _socket?.off('message:new');
  }

  /// Listen for socket errors.
  Function onSocketError(void Function(String) handler) {
    _socket?.on('error', (data) {
      final msg = (data as Map?)?['message'] as String? ?? 'Unknown error';
      handler(msg);
    });
    return () => _socket?.off('error');
  }
}