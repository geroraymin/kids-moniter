import 'package:flutter/material.dart';
import 'dart:typed_data';
import '../services/screen_client_service.dart';

class LiveViewScreen extends StatefulWidget {
  final String deviceId;
  final String deviceName;
  final String serverIp;
  final int serverPort;

  const LiveViewScreen({
    super.key,
    required this.deviceId,
    required this.deviceName,
    required this.serverIp,
    required this.serverPort,
  });

  @override
  State<LiveViewScreen> createState() => _LiveViewScreenState();
}

class _LiveViewScreenState extends State<LiveViewScreen> {
  final ScreenClientService _clientService = ScreenClientService();
  Uint8List? _currentFrame;
  bool _isConnected = false;

  @override
  void initState() {
    super.initState();
    _connect();
  }

  @override
  void dispose() {
    _clientService.dispose();
    super.dispose();
  }

  Future<void> _connect() async {
    final success = await _clientService.connect(
      widget.serverIp,
      widget.serverPort,
    );

    if (success && mounted) {
      setState(() {
        _isConnected = true;
      });

      // 화면 스트림 구독
      _clientService.screenStream.listen((imageData) {
        if (mounted) {
          setState(() {
            _currentFrame = imageData;
          });
        }
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${widget.deviceName} 연결 성공!'),
          backgroundColor: Colors.green,
        ),
      );
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('연결 실패'),
          backgroundColor: Colors.red,
        ),
      );
      Navigator.pop(context);
    }
  }

  Future<void> _sendTouchEvent(double x, double y) async {
    await _clientService.sendTouchEvent(x, y);
  }

  Future<void> _sendKeyEvent(String key) async {
    await _clientService.sendKeyEvent(key);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(widget.deviceName),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: Icon(
              _isConnected ? Icons.wifi : Icons.wifi_off,
              color: _isConnected ? Colors.green : Colors.red,
            ),
            onPressed: () {},
          ),
        ],
      ),
      body: Column(
        children: [
          // 화면 미러링 영역
          Expanded(
            child: _buildScreenView(),
          ),

          // 제어 버튼
          _buildControlButtons(),
        ],
      ),
    );
  }

  Widget _buildScreenView() {
    if (!_isConnected) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.white),
      );
    }

    if (_currentFrame == null) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: Colors.white),
            SizedBox(height: 16),
            Text(
              '화면 데이터 수신 중...',
              style: TextStyle(color: Colors.white),
            ),
          ],
        ),
      );
    }

    return GestureDetector(
      onTapUp: (details) {
        // 터치 좌표 계산 및 전송
        final RenderBox box = context.findRenderObject() as RenderBox;
        final localPosition = box.globalToLocal(details.globalPosition);
        
        _sendTouchEvent(
          localPosition.dx,
          localPosition.dy,
        );
      },
      child: Container(
        width: double.infinity,
        height: double.infinity,
        color: Colors.black,
        child: Image.memory(
          _currentFrame!,
          fit: BoxFit.contain,
          gaplessPlayback: true,
        ),
      ),
    );
  }

  Widget _buildControlButtons() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[900],
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildControlButton(
                  icon: Icons.home,
                  label: 'Home',
                  color: Colors.blue,
                  onPressed: () => _sendKeyEvent('home'),
                ),
                _buildControlButton(
                  icon: Icons.arrow_back,
                  label: 'Back',
                  color: Colors.orange,
                  onPressed: () => _sendKeyEvent('back'),
                ),
                _buildControlButton(
                  icon: Icons.volume_up,
                  label: 'Vol+',
                  color: Colors.green,
                  onPressed: () => _sendKeyEvent('volume_up'),
                ),
                _buildControlButton(
                  icon: Icons.volume_down,
                  label: 'Vol-',
                  color: Colors.green,
                  onPressed: () => _sendKeyEvent('volume_down'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildControlButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ElevatedButton(
          onPressed: onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: color,
            foregroundColor: Colors.white,
            shape: const CircleBorder(),
            padding: const EdgeInsets.all(16),
          ),
          child: Icon(icon, size: 28),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}
