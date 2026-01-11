import 'package:flutter/services.dart';

class WindowManagerService {
  static const platform = MethodChannel('com.example.linus_focus/window');
  
  // 将应用窗口置顶
  static Future<void> bringToTop() async {
    try {
      await platform.invokeMethod('bringToTop');
      print('窗口已置顶');
    } catch (e) {
      print('置顶窗口失败: $e');
    }
  }
}
