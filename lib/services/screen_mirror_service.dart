import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';

class ScreenMirrorService {
  static const MethodChannel _channel = MethodChannel('com.kidspilot/screen_mirror');
  static const EventChannel _screenChannel = EventChannel('com.kidspilot/screen_stream');
  
  Stream<Uint8List>? _screenStream;
  
  // Accessibility Service 활성화 여부 확인
  Future<bool> isAccessibilityServiceEnabled() async {
    try {
      final bool isEnabled = await _channel.invokeMethod('isAccessibilityServiceEnabled');
      return isEnabled;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error checking accessibility service: $e');
      }
      return false;
    }
  }
  
  // Accessibility Service 설정 화면 열기
  Future<void> openAccessibilitySettings() async {
    try {
      await _channel.invokeMethod('openAccessibilitySettings');
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error opening accessibility settings: $e');
      }
    }
  }
  
  // 화면 캡처 권한 요청
  Future<bool> requestScreenCapturePermission() async {
    try {
      final bool granted = await _channel.invokeMethod('requestScreenCapturePermission');
      return granted;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error requesting screen capture permission: $e');
      }
      return false;
    }
  }
  
  // 화면 캡처 시작
  Future<bool> startScreenCapture() async {
    try {
      final bool success = await _channel.invokeMethod('startScreenCapture');
      return success;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error starting screen capture: $e');
      }
      return false;
    }
  }
  
  // 화면 캡처 중지
  Future<void> stopScreenCapture() async {
    try {
      await _channel.invokeMethod('stopScreenCapture');
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error stopping screen capture: $e');
      }
    }
  }
  
  // 화면 스트림 구독
  Stream<Uint8List> getScreenStream() {
    _screenStream ??= _screenChannel.receiveBroadcastStream().map((dynamic event) {
      return event as Uint8List;
    });
    return _screenStream!;
  }
  
  // 터치 이벤트 전송
  Future<void> sendTouchEvent(double x, double y) async {
    try {
      await _channel.invokeMethod('sendTouchEvent', {
        'x': x,
        'y': y,
      });
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error sending touch event: $e');
      }
    }
  }
  
  // 스와이프 제스처
  Future<void> sendSwipeGesture({
    required double startX,
    required double startY,
    required double endX,
    required double endY,
    int duration = 300,
  }) async {
    try {
      await _channel.invokeMethod('sendSwipeGesture', {
        'startX': startX,
        'startY': startY,
        'endX': endX,
        'endY': endY,
        'duration': duration,
      });
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error sending swipe gesture: $e');
      }
    }
  }
  
  // 시스템 버튼
  Future<void> pressHome() async {
    try {
      await _channel.invokeMethod('pressHome');
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error pressing home: $e');
      }
    }
  }
  
  Future<void> pressBack() async {
    try {
      await _channel.invokeMethod('pressBack');
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error pressing back: $e');
      }
    }
  }
  
  Future<void> pressRecents() async {
    try {
      await _channel.invokeMethod('pressRecents');
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error pressing recents: $e');
      }
    }
  }
  
  // 볼륨 제어
  Future<void> volumeUp() async {
    try {
      await _channel.invokeMethod('volumeUp');
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error volume up: $e');
      }
    }
  }
  
  Future<void> volumeDown() async {
    try {
      await _channel.invokeMethod('volumeDown');
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error volume down: $e');
      }
    }
  }
  
  // 화면 켜기/끄기
  Future<void> toggleScreen() async {
    try {
      await _channel.invokeMethod('toggleScreen');
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error toggling screen: $e');
      }
    }
  }
}
