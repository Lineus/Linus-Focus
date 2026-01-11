import 'package:installed_apps/installed_apps.dart';
import 'package:installed_apps/app_info.dart' as plugin_app; // 插件中的 AppInfo
import '../models/app_info.dart' as my_app; // 你的 AppInfo 模型

class AppManager {
  // 获取所有用户应用（排除系统应用，包含图标）
  static Future<List<my_app.AppInfo>> getUserApps() async {
    try {
      // 调用 installed_apps 插件获取应用列表
      List<plugin_app.AppInfo> apps = await InstalledApps.getInstalledApps(
        excludeSystemApps: true,     // 排除系统应用
        excludeNonLaunchableApps: false, // 包含所有应用，包括不可启动的
        withIcon: true,              // 包含图标
      );
      
      List<my_app.AppInfo> userApps = [];
      
      for (var app in apps) {
        // 排除自身应用
        if (app.packageName != 'com.example.linus_focus') {
          userApps.add(my_app.AppInfo(
            packageName: app.packageName,
            appName: app.name,
            iconData: app.icon // 插件返回的 icon 是 Uint8List，不是路径
          ));
        }
      }
      
      // 按应用名称排序
      userApps.sort((a, b) => a.appName.compareTo(b.appName));
      return userApps;
      
    } catch (e) {
      print('获取应用列表失败: $e');
      // 返回常见应用列表作为后备
      return _getCommonApps();
    }
  }
  
  // 常见应用列表（后备方案）
  static List<my_app.AppInfo> _getCommonApps() {
    return [
      my_app.AppInfo(packageName: 'com.tencent.mm', appName: '微信'),
      my_app.AppInfo(packageName: 'com.tencent.mobileqq', appName: 'QQ'),
      my_app.AppInfo(packageName: 'com.taobao.taobao', appName: '淘宝'),
      my_app.AppInfo(packageName: 'com.jingdong.app.mall', appName: '京东'),
      my_app.AppInfo(packageName: 'com.sina.weibo', appName: '微博'),
      my_app.AppInfo(packageName: 'com.ss.android.article.news', appName: '今日头条'),
      my_app.AppInfo(packageName: 'com.zhihu.android', appName: '知乎'),
      my_app.AppInfo(packageName: 'com.baidu.BaiduMap', appName: '百度地图'),
      my_app.AppInfo(packageName: 'com.netease.cloudmusic', appName: '网易云音乐'),
      my_app.AppInfo(packageName: 'tv.danmaku.bili', appName: '哔哩哔哩'),
    ];
  }
}