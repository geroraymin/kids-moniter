import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:network_info_plus/network_info_plus.dart';

/// 자녀 폰에서 실행되는 HTTP 서버
/// 화면 데이터를 스트리밍하고 부모로부터 제어 명령을 받음
class ScreenServerService {
  HttpServer? _server;
  static const platform = MethodChannel('com.kidspilot.kidspilot/screen_control');
  
  String? _localIp;
  int _port = 8080;
  bool _isRunning = false;
  
  // 화면 데이터 스트림
  final StreamController<Uint8List> _screenDataController = 
      StreamController<Uint8List>.broadcast();
  
  Stream<Uint8List> get screenDataStream => _screenDataController.stream;
  
  bool get isRunning => _isRunning;
  String? get localIp => _localIp;
  int get port => _port;
  
  /// 서버 시작
  Future<bool> startServer() async {
    if (_isRunning) return true;
    
    try {
      // 로컬 IP 주소 가져오기
      _localIp = await _getLocalIpAddress();
      if (_localIp == null) {
        if (kDebugMode) print('❌ IP 주소를 가져올 수 없습니다');
        return false;
      }
      
      // HTTP 서버 시작
      _server = await HttpServer.bind(InternetAddress.anyIPv4, _port);
      _isRunning = true;
      
      if (kDebugMode) {
        print('✅ 서버 시작: $_localIp:$_port');
      }
      
      // 요청 처리
      _server!.listen(_handleRequest);
      
      // Native에서 화면 데이터 받기 시작
      _startReceivingScreenData();
      
      return true;
    } catch (e) {
      if (kDebugMode) print('❌ 서버 시작 실패: $e');
      return false;
    }
  }
  
  /// 서버 중지
  Future<void> stopServer() async {
    if (!_isRunning) return;
    
    await _server?.close();
    _server = null;
    _isRunning = false;
    
    if (kDebugMode) print('🛑 서버 중지');
  }
  
  /// HTTP 요청 처리
  void _handleRequest(HttpRequest request) {
    final path = request.uri.path;
    
    // CORS 헤더 추가
    request.response.headers.add('Access-Control-Allow-Origin', '*');
    request.response.headers.add('Access-Control-Allow-Methods', 'GET, POST, OPTIONS');
    request.response.headers.add('Access-Control-Allow-Headers', 'Content-Type');
    
    if (request.method == 'OPTIONS') {
      request.response.statusCode = HttpStatus.ok;
      request.response.close();
      return;
    }
    
    switch (path) {
      case '/info':
        _handleInfoRequest(request);
        break;
      case '/screen':
        _handleScreenRequest(request);
        break;
      case '/control':
        _handleControlRequest(request);
        break;
      default:
        request.response.statusCode = HttpStatus.notFound;
        request.response.write('Not Found');
        request.response.close();
    }
  }
  
  /// 기기 정보 제공
  void _handleInfoRequest(HttpRequest request) {
    final info = {
      'status': 'online',
      'ip': _localIp,
      'port': _port,
      'deviceName': 'KidsPilot Child Device',
      'timestamp': DateTime.now().toIso8601String(),
    };
    
    request.response
      ..headers.contentType = ContentType.json
      ..write(jsonEncode(info))
      ..close();
  }
  
  /// 화면 데이터 스트리밍 (MJPEG)
  void _handleScreenRequest(HttpRequest request) {
    request.response.headers.contentType = 
        ContentType('multipart', 'x-mixed-replace', parameters: {'boundary': 'frame'});
    
    // 화면 데이터 스트림 구독
    final subscription = _screenDataController.stream.listen(
      (imageData) {
        try {
          request.response
            ..write('--frame\r\n')
            ..write('Content-Type: image/jpeg\r\n')
            ..write('Content-Length: ${imageData.length}\r\n\r\n');
          request.response.add(imageData);
          request.response.write('\r\n');
        } catch (e) {
          if (kDebugMode) print('화면 전송 오류: $e');
        }
      },
      onError: (error) {
        if (kDebugMode) print('스트림 오류: $error');
      },
    );
    
    // 연결 종료 시 구독 취소
    request.response.done.then((_) {
      subscription.cancel();
    }).catchError((error) {
      subscription.cancel();
    });
  }
  
  /// 제어 명령 처리
  Future<void> _handleControlRequest(HttpRequest request) async {
    if (request.method != 'POST') {
      request.response.statusCode = HttpStatus.methodNotAllowed;
      request.response.close();
      return;
    }
    
    try {
      final body = await utf8.decoder.bind(request).join();
      final data = jsonDecode(body) as Map<String, dynamic>;
      
      final action = data['action'] as String?;
      
      if (action == null) {
        request.response.statusCode = HttpStatus.badRequest;
        request.response.write('Missing action');
        request.response.close();
        return;
      }
      
      // Native로 제어 명령 전송
      await _sendControlCommand(action, data);
      
      request.response
        ..statusCode = HttpStatus.ok
        ..write('OK')
        ..close();
    } catch (e) {
      if (kDebugMode) print('제어 명령 처리 오류: $e');
      request.response.statusCode = HttpStatus.internalServerError;
      request.response.write('Error: $e');
      request.response.close();
    }
  }
  
  /// Native에서 화면 데이터 받기
  void _startReceivingScreenData() {
    platform.setMethodCallHandler((call) async {
      if (call.method == 'onScreenFrame') {
        final imageData = call.arguments as Uint8List;
        _screenDataController.add(imageData);
      }
    });
  }
  
  /// Native로 제어 명령 전송
  Future<void> _sendControlCommand(String action, Map<String, dynamic> data) async {
    try {
      await platform.invokeMethod('sendControlCommand', {
        'action': action,
        'data': data,
      });
    } catch (e) {
      if (kDebugMode) print('제어 명령 전송 실패: $e');
    }
  }
  
  /// 로컬 IP 주소 가져오기
  Future<String?> _getLocalIpAddress() async {
    try {
      final info = NetworkInfo();
      final wifiIP = await info.getWifiIP();
      return wifiIP;
    } catch (e) {
      if (kDebugMode) print('IP 주소 가져오기 실패: $e');
      return null;
    }
  }
  
  void dispose() {
    stopServer();
    _screenDataController.close();
  }
}
