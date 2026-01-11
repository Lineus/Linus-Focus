import 'dart:typed_data';
class AppInfo {
  final String packageName;  
  final String appName;      
  final Uint8List? iconData;  // 改为 Uint8List 而不是路径
  
  AppInfo({
    required this.packageName,
    required this.appName,
    this.iconData,
  });

  // 转换为Map（用于存储）
  Map<String, dynamic> toMap() {
    return {
      'packageName': packageName,
      'appName': appName,
      // 不存储图标数据，太大
    };
  }

  // 从Map创建
  factory AppInfo.fromMap(Map<String, dynamic> map) {
    return AppInfo(
      packageName: map['packageName'] ?? '',
      appName: map['appName'] ?? '',
      iconData: null, // 不存储图标
    );
  }
}