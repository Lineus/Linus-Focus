import 'package:flutter/material.dart';
import '../models/app_info.dart' as my_app; // 你的 AppInfo 模型
import '../services/app_manager.dart';
import '../services/app_locker_service.dart';
import '../utils/constants.dart';

class AppSelectionScreen extends StatefulWidget {
  final List<my_app.AppInfo>? initialSelectedApps;
  
  const AppSelectionScreen({super.key, this.initialSelectedApps});

  @override
  State<AppSelectionScreen> createState() => _AppSelectionScreenState();
}

class _AppSelectionScreenState extends State<AppSelectionScreen> {
  List<my_app.AppInfo> _allApps = [];
  List<my_app.AppInfo> _selectedApps = [];
  bool _isLoading = true;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadApps();
    if (widget.initialSelectedApps != null) {
      _selectedApps = List.from(widget.initialSelectedApps!);
    }
  }

  Future<void> _loadApps() async {
    setState(() {
      _isLoading = true;
    });

    final apps = await AppManager.getUserApps();
    
    setState(() {
      _allApps = apps;
      _isLoading = false;
    });
  }

  // 获取过滤后的应用列表
  List<my_app.AppInfo> get _filteredApps {
    if (_searchQuery.isEmpty) return _allApps;
    
    return _allApps.where((app) {
      return app.appName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
             app.packageName.toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();
  }

  void _toggleAppSelection(my_app.AppInfo app) {
    setState(() {
      if (_selectedApps.any((a) => a.packageName == app.packageName)) {
        _selectedApps.removeWhere((a) => a.packageName == app.packageName);
      } else {
        _selectedApps.add(app);
      }
    });
  }

  // 修复 context 警告问题
  Future<void> _saveSelections() async {
    await AppLockerService.saveLockedApps(_selectedApps);
    
    // 确保 mounted 再 pop
    if (mounted) {
      Navigator.pop(context, _selectedApps);
    }
  }

  // 构建应用图标部件
  Widget _buildAppIcon(my_app.AppInfo app) {
    if (app.iconData != null && app.iconData!.isNotEmpty) {
      return Image.memory(
        app.iconData!,
        width: 40,
        height: 40,
        errorBuilder: (context, error, stackTrace) {
          return const Icon(Icons.apps, size: 40);
        },
      );
    }
    return const Icon(Icons.apps, size: 40);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('选择要锁定的应用'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () {
              showSearch(
                context: context,
                delegate: _AppSearchDelegate(_allApps, _selectedApps, _toggleAppSelection),
              );
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // 搜索框
                Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: TextField(
                    decoration: InputDecoration(
                      hintText: '搜索应用...',
                      prefixIcon: const Icon(Icons.search),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onChanged: (value) {
                      setState(() {
                        _searchQuery = value;
                      });
                    },
                  ),
                ),

                // 已选择应用数量
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '已选择 ${_selectedApps.length} 个应用',
                        style: const TextStyle(fontSize: 14, color: Colors.grey),
                      ),
                      if (_selectedApps.isNotEmpty)
                        TextButton(
                          onPressed: () {
                            setState(() {
                              _selectedApps.clear();
                            });
                          },
                          child: const Text('清空'),
                        ),
                    ],
                  ),
                ),

                // 应用列表
                Expanded(
                  child: _filteredApps.isEmpty
                      ? const Center(
                          child: Text('没有找到应用'),
                        )
                      : ListView.builder(
                          itemCount: _filteredApps.length,
                          itemBuilder: (context, index) {
                            final app = _filteredApps[index];
                            final isSelected = _selectedApps
                                .any((a) => a.packageName == app.packageName);

                            return ListTile(
                              leading: _buildAppIcon(app),
                              title: Text(app.appName),
                              subtitle: Text(
                                app.packageName,
                                style: const TextStyle(fontSize: 12),
                                overflow: TextOverflow.ellipsis,
                              ),
                              trailing: Checkbox(
                                value: isSelected,
                                onChanged: (value) {
                                  _toggleAppSelection(app);
                                },
                              ),
                              onTap: () {
                                _toggleAppSelection(app);
                              },
                            );
                          },
                        ),
                ),

                // 底部按钮
                Container(
                  padding: const EdgeInsets.all(16.0),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border(top: BorderSide(color: Colors.grey[300]!)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            Navigator.pop(context);
                          },
                          child: const Text('取消'),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: _selectedApps.isEmpty ? null : _saveSelections,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Color(AppConstants.primaryColor),
                          ),
                          child: const Text('确定'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

// 搜索代理类也需要修复
class _AppSearchDelegate extends SearchDelegate {
  final List<my_app.AppInfo> allApps;
  final List<my_app.AppInfo> selectedApps;
  final Function(my_app.AppInfo) onToggleSelection;

  _AppSearchDelegate(this.allApps, this.selectedApps, this.onToggleSelection);

  @override
  List<Widget> buildActions(BuildContext context) {
    return [
      IconButton(
        icon: const Icon(Icons.clear),
        onPressed: () {
          query = '';
        },
      ),
    ];
  }

  @override
  Widget buildLeading(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_back),
      onPressed: () {
        close(context, null);
      },
    );
  }

  @override
  Widget buildResults(BuildContext context) {
    return _buildSearchResults();
  }

  @override
  Widget buildSuggestions(BuildContext context) {
    return _buildSearchResults();
  }

  Widget _buildSearchResults() {
    final filteredApps = allApps.where((app) {
      return app.appName.toLowerCase().contains(query.toLowerCase()) ||
          app.packageName.toLowerCase().contains(query.toLowerCase());
    }).toList();

    return ListView.builder(
      itemCount: filteredApps.length,
      itemBuilder: (context, index) {
        final app = filteredApps[index];
        final isSelected = selectedApps.any((a) => a.packageName == app.packageName);

        return ListTile(
          leading: app.iconData != null && app.iconData!.isNotEmpty
              ? Image.memory(app.iconData!, width: 40, height: 40)
              : const Icon(Icons.apps, size: 40),
          title: Text(app.appName),
          subtitle: Text(
            app.packageName,
            style: const TextStyle(fontSize: 12),
          ),
          trailing: Checkbox(
            value: isSelected,
            onChanged: (value) {
              onToggleSelection(app);
            },
          ),
          onTap: () {
            onToggleSelection(app);
          },
        );
      },
    );
  }
}