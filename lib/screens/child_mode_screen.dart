import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'dart:convert';
import '../services/screen_server_service.dart';
import '../services/screen_mirror_service.dart';

class ChildModeScreen extends StatefulWidget {
  const ChildModeScreen({super.key});

  @override
  State<ChildModeScreen> createState() => _ChildModeScreenState();
}

class _ChildModeScreenState extends State<ChildModeScreen> {
  final ScreenServerService _serverService = ScreenServerService();
  final ScreenMirrorService _mirrorService = ScreenMirrorService();
  
  bool _isServerRunning = false;
  bool _isScreenSharing = false;
  String? _qrData;
  String _statusMessage = '서버 시작 대기 중...';

  @override
  void initState() {
    super.initState();
    _startServer();
  }

  @override
  void dispose() {
    _serverService.dispose();
    _mirrorService.stopScreenCapture();
    super.dispose();
  }

  Future<void> _startServer() async {
    setState(() {
      _statusMessage = '서버 시작 중...';
    });

    final success = await _serverService.startServer();
    
    if (success && mounted) {
      final ip = _serverService.localIp;
      final port = _serverService.port;
      
      // QR 코드 데이터 생성
      final qrInfo = {
        'ip': ip,
        'port': port,
        'deviceName': 'KidsPilot 자녀 기기',
        'timestamp': DateTime.now().toIso8601String(),
      };
      
      setState(() {
        _isServerRunning = true;
        _qrData = jsonEncode(qrInfo);
        _statusMessage = '연결 대기 중';
      });
    } else if (mounted) {
      setState(() {
        _statusMessage = '서버 시작 실패';
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('서버를 시작할 수 없습니다. Wi-Fi에 연결되어 있는지 확인하세요.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _startScreenSharing() async {
    try {
      await _mirrorService.requestScreenCapturePermission();
      await _mirrorService.startScreenCapture();
      
      if (mounted) {
        setState(() {
          _isScreenSharing = true;
          _statusMessage = '화면 공유 중';
        });
        
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('화면 공유가 시작되었습니다'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('화면 공유 실패: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('자녀 모드'),
        backgroundColor: Colors.purple,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 상태 카드
              _buildStatusCard(),
              
              const SizedBox(height: 24),
              
              // QR 코드 섹션
              if (_isServerRunning && _qrData != null) ...[
                _buildQRSection(),
                const SizedBox(height: 24),
              ],
              
              // 화면 공유 버튼
              if (_isServerRunning && !_isScreenSharing)
                _buildScreenShareButton(),
              
              // 화면 공유 중 표시
              if (_isScreenSharing)
                _buildScreenSharingIndicator(),
              
              const SizedBox(height: 24),
              
              // 안내 문구
              _buildInstructions(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusCard() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Icon(
              _isServerRunning ? Icons.check_circle : Icons.pending,
              size: 64,
              color: _isServerRunning ? Colors.green : Colors.orange,
            ),
            const SizedBox(height: 16),
            Text(
              _statusMessage,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (_isServerRunning) ...[
              const SizedBox(height: 12),
              Text(
                '${_serverService.localIp}:${_serverService.port}',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey[600],
                  fontFamily: 'monospace',
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildQRSection() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Text(
              '부모님께 이 QR 코드를 보여주세요',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey[300]!),
              ),
              child: QrImageView(
                data: _qrData!,
                version: QrVersions.auto,
                size: 250,
                backgroundColor: Colors.white,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              '📸 부모님 폰에서 "QR 스캔" 버튼으로 촬영하세요',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScreenShareButton() {
    return ElevatedButton.icon(
      onPressed: _startScreenSharing,
      icon: const Icon(Icons.screen_share, size: 28),
      label: const Text(
        '화면 공유 시작',
        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  Widget _buildScreenSharingIndicator() {
    return Card(
      color: Colors.green[50],
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: const BoxDecoration(
                color: Colors.green,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                '화면 공유 중... 부모님이 화면을 볼 수 있습니다',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.green,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInstructions() {
    return Card(
      color: Colors.blue[50],
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.info_outline, color: Colors.blue[700]),
                const SizedBox(width: 8),
                Text(
                  '사용 방법',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.blue[700],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _buildInstructionStep('1', '위의 QR 코드를 부모님께 보여주세요'),
            _buildInstructionStep('2', '부모님이 QR 코드를 스캔합니다'),
            _buildInstructionStep('3', '"화면 공유 시작" 버튼을 누르세요'),
            _buildInstructionStep('4', '이제 YouTube Kids 등을 시청하세요!'),
          ],
        ),
      ),
    );
  }

  Widget _buildInstructionStep(String number, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: Colors.blue[700],
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                number,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}
