import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static const platform = MethodChannel('com.example.linus_focus/window');

  void _openAccessibilitySettings(BuildContext context) async {
    try {
      await platform.invokeMethod('openAccessibilitySettings');
    } catch (e) {
      print('打开无障碍设置失败: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('打开设置失败: $e')),
      );
    }
  }

  void _openUsageSettings(BuildContext context) async {
    try {
      await platform.invokeMethod('openUsageSettings');
    } catch (e) {
      print('打开电源管理设置失败: $e');
    }
  }

  void _showPermissionsDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('权限与设置'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('为了让应用正常工作，请启用以下权限：', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              _PermissionItem(
                title: '✓ 无障碍服务',
                description: '用于检测其他应用启动并置顶本应用',
                onTap: () => _openAccessibilitySettings(context),
              ),
              const SizedBox(height: 12),
              _PermissionItem(
                title: '✓ 使用权限统计',
                description: '获取当前前台应用信息',
                onTap: () => _openUsageSettings(context),
              ),
              const SizedBox(height: 12),
              _PermissionItem(
                title: '✓ 电源管理',
                description: '防止应用被后台杀死',
                onTap: () => _openUsageSettings(context),
              ),
              const SizedBox(height: 24),
              const Divider(),
              const SizedBox(height: 16),
              const Text('版本信息', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text('版本: 0.8.0beta', style: Theme.of(context).textTheme.bodyMedium),
              Text('作者: LinusCai', style: Theme.of(context).textTheme.bodyMedium),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('关闭'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('设置'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ListTile(
            leading: const Icon(Icons.security),
            title: const Text('权限设置'),
            subtitle: const Text('启用应用所需的权限'),
            onTap: () => _showPermissionsDialog(context),
          ),
          const Divider(),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '关于应用',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                Text('版本: 0.4.0beta', style: Theme.of(context).textTheme.bodyMedium),
                const SizedBox(height: 4),
                Text('作者: LinusCai', style: Theme.of(context).textTheme.bodyMedium),
                const SizedBox(height: 4),
                Text('反馈：lenocai@foxmail.com', style: Theme.of(context).textTheme.bodyMedium),
                const SizedBox(height: 4),
                Text('GitHub：Lineus', style: Theme.of(context).textTheme.bodyMedium),
                const SizedBox(height: 4),
                Text('祝你学习愉快;)', style: Theme.of(context).textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PermissionItem extends StatelessWidget {
  final String title;
  final String description;
  final VoidCallback onTap;

  const _PermissionItem({
    required this.title,
    required this.description,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(description, style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}
