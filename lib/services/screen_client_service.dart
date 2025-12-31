import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// 부모 폰에서 실행되는 HTTP 클라이언트
/// 자녀 폰의 화면을 수신하고 제어 명령을 전송
class ScreenClientService {
  String? _serverIp;
  int? _serverPort;
  bool _isConnected = false;
  Timer? _pingTimer;
  
  // 화면 데이터 스트림
  final StreamController<Uint8List> _screenStreamController = 
      StreamController<Uint8List>.broadcast();
  
  Stream<Uint8List> get screenStream => _screenStreamController.stream;
  
  bool get isConnected => _isConnected;
  String? get serverIp => _serverIp;
  int? get serverPort => _serverPort;
  
  /// QR 코드에서 서버 정보 파싱 및 연결
  Future<bool> connectFromQRData(String qrData) async {
    try {
      final data = jsonDecode(qrData) as Map<String, dynamic>;
      final ip = data['ip'] as String?;
      final port = data['port'] as int?;
      
      if (ip == null || port == null) {
        if (kDebugMode) print('❌ QR 데이터가 올바르지 않습니다');
        return false;
      }
      
      return await connect(ip, port);
    } catch (e) {
      if (kDebugMode) print('❌ QR 파싱 실패: $e');
      return false;
    }
  }
  
  /// 서버에 연결
  Future<bool> connect(String ip, int port) async {
    _serverIp = ip;
    _serverPort = port;
    
    try {
      // 서버 상태 확인
      final infoUrl = Uri.parse('http://$ip:$port/info');
      final response = await http.get(infoUrl).timeout(
        const Duration(seconds: 5),
      );
      
      if (response.statusCode == 200) {
        _isConnected = true;
        _startPinging();
        _startScreenStreaming();
        
        if (kDebugMode) print('✅ 서버 연결 성공: $ip:$port');
        return true;
      }
      
      if (kDebugMode) print('❌ 서버 응답 실패: ${response.statusCode}');
      return false;
    } catch (e) {
      if (kDebugMode) print('❌ 연결 실패: $e');
      return false;
    }
  }
  
  /// 연결 해제
  Future<void> disconnect() async {
    _isConnected = false;
    _pingTimer?.cancel();
    _pingTimer = null;
    
    if (kDebugMode) print('🔌 연결 해제');
  }
  
  /// 주기적 핑 (연결 상태 확인)
  void _startPinging() {
    _pingTimer?.cancel();
    _pingTimer = Timer.periodic(
      const Duration(seconds: 3),
      (timer) async {
        if (!_isConnected) {
          timer.cancel();
          return;
        }
        
        try {
          final url = Uri.parse('http://$_serverIp:$_serverPort/info');
          final response = await http.get(url).timeout(
            const Duration(seconds: 2),
          );
          
          if (response.statusCode != 200) {
            _handleConnectionLost();
          }
        } catch (e) {
          _handleConnectionLost();
        }
      },
    );
  }
  
  /// 화면 스트리밍 수신
  void _startScreenStreaming() async {
    if (_serverIp == null || _serverPort == null) return;
    
    try {
      final url = Uri.parse('http://$_serverIp:$_serverPort/screen');
      final request = await http.Client().send(http.Request('GET', url));
      
      final List<int> buffer = [];
      bool inFrame = false;
      
      await for (var chunk in request.stream) {
        if (!_isConnected) break;
        
        for (var byte in chunk) {
          if (!inFrame) {
            buffer.add(byte);
            
            // JPEG 시작 마커 찾기 (0xFF 0xD8)
            if (buffer.length >= 2 &&
                buffer[buffer.length - 2] == 0xFF &&
                buffer[buffer.length - 1] == 0xD8) {
              inFrame = true;
              buffer.clear();
              buffer.addAll([0xFF, 0xD8]);
            }
          } else {
            buffer.add(byte);
            
            // JPEG 끝 마커 찾기 (0xFF 0xD9)
            if (buffer.length >= 2 &&
                buffer[buffer.length - 2] == 0xFF &&
                buffer[buffer.length - 1] == 0xD9) {
              // 완전한 JPEG 프레임
              _screenStreamController.add(Uint8List.fromList(buffer));
              buffer.clear();
              inFrame = false;
            }
          }
        }
      }
    } catch (e) {
      if (kDebugMode) print('화면 스트리밍 오류: $e');
      _handleConnectionLost();
    }
  }
  
  /// 제어 명령 전송
  Future<bool> sendControlCommand(String action, [Map<String, dynamic>? data]) async {
    if (!_isConnected || _serverIp == null || _serverPort == null) {
      return false;
    }
    
    try {
      final url = Uri.parse('http://$_serverIp:$_serverPort/control');
      final body = {
        'action': action,
        if (data != null) ...data,
      };
      
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      ).timeout(const Duration(seconds: 3));
      
      return response.statusCode == 200;
    } catch (e) {
      if (kDebugMode) print('제어 명령 전송 실패: $e');
      return false;
    }
  }
  
  /// 터치 이벤트 전송
  Future<bool> sendTouchEvent(double x, double y) async {
    return await sendControlCommand('touch', {
      'x': x,
      'y': y,
    });
  }
  
  /// 키 이벤트 전송
  Future<bool> sendKeyEvent(String key) async {
    return await sendControlCommand('key', {
      'key': key,
    });
  }
  
  /// 연결 끊김 처리
  void _handleConnectionLost() {
    if (_isConnected) {
      _isConnected = false;
      _pingTimer?.cancel();
      
      if (kDebugMode) print('📡 연결 끊김');
    }
  }
  
  void dispose() {
    disconnect();
    _screenStreamController.close();
  }
}
