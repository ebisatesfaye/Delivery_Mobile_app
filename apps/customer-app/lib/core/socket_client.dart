import 'dart:developer';
import 'package:socket_io_client/socket_io_client.dart' as io;
import 'api_client.dart';

class SocketClient {
  static final SocketClient _instance = SocketClient._internal();
  factory SocketClient() => _instance;
  SocketClient._internal();

  io.Socket? _socket;

  io.Socket get socket {
    if (_socket == null) {
      _init();
    }
    return _socket!;
  }

  void _init() {
    final serverUrl = ApiClient().baseUrl;
    _socket = io.io(
      serverUrl,
      io.OptionBuilder()
          .setTransports(['websocket'])
          .disableAutoConnect()
          .build(),
    );

    _socket!.onConnect((_) {
      log('WebSocket Connected');
    });

    _socket!.onDisconnect((_) {
      log('WebSocket Disconnected');
    });

    _socket!.onConnectError((err) {
      log('WebSocket Connection Error: $err');
    });
  }

  void connect() {
    if (!socket.connected) {
      socket.connect();
    }
  }

  void disconnect() {
    if (_socket != null && _socket!.connected) {
      _socket!.disconnect();
    }
  }

  void joinUserRoom(String userId) {
    connect();
    socket.emit('join_user', userId);
  }

  void joinOrderRoom(String orderId) {
    connect();
    socket.emit('join_order', orderId);
  }

  void listenToOrderUpdates(Function(Map<String, dynamic> data) onUpdate) {
    socket.on('order_status_updated', (data) {
      if (data is Map<String, dynamic>) {
        onUpdate(data);
      }
    });
  }

  void stopListeningToOrderUpdates() {
    socket.off('order_status_updated');
  }
}
