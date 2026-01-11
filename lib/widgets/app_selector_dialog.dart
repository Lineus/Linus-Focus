import 'package:flutter/material.dart';
import '../models/app_info.dart';
import '../services/app_manager.dart';

class AppSelectorDialog extends StatelessWidget {
  final Function(AppInfo) onAppSelected;

  const AppSelectorDialog({
    super.key,
    required this.onAppSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: FutureBuilder<List<AppInfo>>(
        future: AppManager.getUserApps(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: CircularProgressIndicator(),
              ),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Text('加载应用失败: ${snapshot.error}'),
            );
          }

          final apps = snapshot.data ?? [];

          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  '选择应用',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: apps.length,
                  itemBuilder: (context, index) {
                    final app = apps[index];
                    return ListTile(
                      leading: app.iconData != null
                          ? Image.memory(app.iconData!, width: 40, height: 40)
                          : Icon(Icons.apps),
                      title: Text(app.appName),
                      subtitle: Text(app.packageName, maxLines: 1, overflow: TextOverflow.ellipsis),
                      onTap: () {
                        onAppSelected(app);
                        Navigator.pop(context);
                      },
                    );
                  },
                ),
              ),
              Padding(
                padding: EdgeInsets.all(8),
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text('取消'),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
