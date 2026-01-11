import 'package:flutter/material.dart';
import '../services/timer_service.dart';
import '../models/app_info.dart';
import '../services/app_locker_service.dart';
import '../services/permission_service.dart';
import 'app_selection_screen.dart';
import 'lock_screen.dart';
import '../utils/constants.dart';
//import '../widgets/countdown_timer.dart';
import '../services/app_monitor_service.dart';
import 'settings_screen.dart';

enum PermissionDialogResult {
  cancel, // 用户取消
  continueWithout, // 继续但不授予权限
  openedSettings, // 用户打开了设置
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late TimerService _timerService;
  final List<int> _focusDurations = [25, 45, 60, 90];
  int _selectedDuration = 45;
  List<AppInfo> _lockedApps = [];

  @override
  void initState() {
    super.initState();
    _timerService = TimerService();
    _loadLockedApps();
  }

  // 加载已锁定的应用
  Future<void> _loadLockedApps() async {
    final apps = await AppLockerService.getLockedApps();
    setState(() {
      _lockedApps = apps;
    });
  }

  @override
  void dispose() {
    _timerService.dispose();
    AppLockerService.dispose(); // 清理监听资源
    super.dispose();
  }

  // 开始专注会话
  Future<void> _startFocusSession() async {
    // 检查 Usage Stats 权限
    final hasUsage = await PermissionService.hasUsageStatsPermission();
    if (!hasUsage) {
      // 提示用户授予权限，并提供直接打开设置页的按钮
      if (!mounted) return;
      final result = await showDialog<PermissionDialogResult>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('需要额外权限'),
          content: Text(PermissionService.getPermissionHint()),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(context, PermissionDialogResult.cancel),
              child: const Text('取消'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(
                  context, PermissionDialogResult.continueWithout),
              child: const Text('继续'),
            ),
            TextButton(
              onPressed: () async {
                await PermissionService.requestUsageStatsPermission();
                // 返回给父窗口一个标志，表示用户已打开设置
                if (mounted)
                  Navigator.pop(context, PermissionDialogResult.openedSettings);
              },
              child: const Text('打开设置'),
            ),
          ],
        ),
      );

      // 根据用户选择处理
      switch (result) {
        case PermissionDialogResult.cancel:
          return; // 用户取消，直接返回

        case PermissionDialogResult.continueWithout:
          // 用户选择"继续"，即使没有权限也继续执行
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('注意：由于缺少权限，应用锁定功能可能无法正常工作'),
                duration: Duration(seconds: 3),
              ),
            );
          }
          // 继续执行下面的流程
          break;

        case PermissionDialogResult.openedSettings:
          // 用户已打开系统设置，等待用户返回并重新检查权限
          await Future.delayed(const Duration(seconds: 1));
          final granted = await PermissionService.hasUsageStatsPermission();
          if (!granted) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('未授予使用权限，应用锁定功能可能无法正常工作'),
                  duration: Duration(seconds: 3),
                ),
              );
            }
          }
          break;

        default:
          return; // 默认取消
      }
    }

    // 继续执行专注流程
    _continueFocusSession();
  }

// 继续专注流程的方法
  Future<void> _continueFocusSession() async {
    if (_lockedApps.isEmpty) {
      // 如果没选择应用，跳转到选择页面
      final selectedApps = await Navigator.push<List<AppInfo>>(
        context,
        MaterialPageRoute(
          builder: (context) => const AppSelectionScreen(),
        ),
      );

      if (selectedApps == null || selectedApps.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('请至少选择一个应用')),
          );
        }
        return;
      }

      setState(() => _lockedApps = selectedApps);
    }

    // 保存锁定的应用
    await AppLockerService.saveLockedApps(_lockedApps);

    // 启动应用监听服务
    AppMonitorService.startMonitoring(_lockedApps);

    // 启动定时器
    _timerService.startSession(
      duration: Duration(minutes: _selectedDuration),
      lockedApps: _lockedApps.map((app) => app.packageName).toList(),
    );

    // 启动应用锁定服务
    AppLockerService.startLockingService(
        context, _timerService.currentSession!);

    // 跳转到锁定页面
    if (mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => LockScreen(
            session: _timerService.currentSession!,
            onUnlockSuccess: () {
              _timerService.endSession();
              AppLockerService.stopLockingService();
              AppMonitorService.stopMonitoring();
              Navigator.pop(context);
              setState(() {});
            },
          ),
        ),
      );
    }
  }

  // 管理锁定的应用
  Future<void> _manageLockedApps() async {
    final selectedApps = await Navigator.push<List<AppInfo>>(
      context,
      MaterialPageRoute(
        builder: (context) =>
            AppSelectionScreen(initialSelectedApps: _lockedApps),
      ),
    );

    if (selectedApps != null) {
      setState(() => _lockedApps = selectedApps);
      await AppLockerService.saveLockedApps(_lockedApps);
    }
  }

  // 构建时长选择器
  Widget _buildDurationSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('选择专注时长：', style: TextStyle(fontSize: 16)),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: _focusDurations.map((duration) {
            return ChoiceChip(
              label: Text('$duration分钟'),
              selected: _selectedDuration == duration,
              onSelected: (selected) {
                setState(() => _selectedDuration = duration);
              },
            );
          }).toList(),
        ),
      ],
    );
  }

  // 构建锁定的应用预览
  Widget _buildLockedAppsPreview() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('已锁定应用：',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            TextButton(
              onPressed: _manageLockedApps,
              child: const Text('管理(可能要点两次)'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (_lockedApps.isEmpty)
          const Text(
            '未选择应用，点击"开始专注"选择',
            style: TextStyle(color: Colors.grey, fontStyle: FontStyle.italic),
          )
        else
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 显示前3个应用
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _lockedApps.take(3).map((app) {
                  return Chip(
                    label: Text(app.appName),
                    deleteIcon: const Icon(Icons.close, size: 16),
                    onDeleted: () {
                      setState(() {
                        _lockedApps.remove(app);
                        AppLockerService.saveLockedApps(_lockedApps);
                      });
                    },
                  );
                }).toList(),
              ),

              // 如果超过3个，显示更多提示
              if (_lockedApps.length > 3)
                Padding(
                  padding: const EdgeInsets.only(top: 8.0),
                  child: Text(
                    '... 还有 ${_lockedApps.length - 3} 个应用',
                    style: const TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                ),
            ],
          ),
      ],
    );
  }

  // 构建控制按钮
  Widget _buildControlButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: () {
          if (_timerService.isSessionActive) {
            _timerService.endSession();
            AppLockerService.stopLockingService();
            AppMonitorService.stopMonitoring();
            setState(() {});
          } else {
            _startFocusSession();
          }
        },
        icon:
            Icon(_timerService.isSessionActive ? Icons.stop : Icons.play_arrow),
        label: Text(
          _timerService.isSessionActive ? '结束专注' : '开始$_selectedDuration分钟专注',
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: Color(AppConstants.primaryColor),
          padding: const EdgeInsets.symmetric(vertical: 16),
          textStyle: const TextStyle(fontSize: 18),
        ),
      ),
    );
  }

  // 构建空闲状态界面
  Widget _buildIdleState() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '准备好开始了吗？',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Color(AppConstants.primaryColor),
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          '选择一个时长，专注期间被锁定的应用将无法使用。',
          style: TextStyle(color: Colors.grey, fontSize: 16),
        ),
      ],
    );
  }

  // 构建进行中会话信息
  Widget _buildSessionInfo() {
    return StreamBuilder<void>(
      stream: Stream.periodic(const Duration(seconds: 1)),
      builder: (context, snapshot) {
        final session = _timerService.getUpdatedSession();
        if (session == null) return const SizedBox();

        return Card(
          elevation: 4,
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              children: [
                // 进度条
                LinearProgressIndicator(
                  value: session.progress,
                  backgroundColor: Colors.grey[200],
                  color: Color(AppConstants.primaryColor),
                  minHeight: 10,
                  borderRadius: BorderRadius.circular(5),
                ),
                const SizedBox(height: 15),

                // 时间信息
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('已进行', style: TextStyle(color: Colors.grey)),
                        Text(
                          '${(session.progress * 100).toStringAsFixed(1)}%',
                          style: const TextStyle(
                              fontSize: 20, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Text('剩余时间',
                            style: TextStyle(color: Colors.grey)),
                        Text(
                          session.remainingTimeString,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color:
                                session.isTimeUp ? Colors.green : Colors.black,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),

                const SizedBox(height: 15),

                // 提示信息
                Text(
                  session.isTimeUp ? '专注时间已结束，点击下方按钮解锁' : '专注进行中，请勿打开被锁定的应用',
                  style: TextStyle(
                    color: session.isTimeUp ? Colors.green : Colors.orange,
                    fontSize: 14,
                  ),
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: 10),

                // 锁定的应用数量
                Text(
                  '已锁定 ${_lockedApps.length} 个应用',
                  style: const TextStyle(color: Colors.blue, fontSize: 12),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(AppConstants.appName),
        centerTitle: true,
        backgroundColor: Color(AppConstants.primaryColor),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              );
            },
          ),
          if (_timerService.isSessionActive)
            IconButton(
              icon: const Icon(Icons.info_outline),
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('专注提示'),
                    content: const Text(
                      '专注期间，如果打开被锁定的应用，会自动弹出解锁界面。\n\n'
                      '请勿强制停止本应用，否则锁定功能会失效。',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('知道了'),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 如果正在进行专注会话，显示状态
            if (_timerService.isSessionActive)
              _buildSessionInfo()
            else
              _buildIdleState(),

            const SizedBox(height: 30),

            // 锁定的应用预览
            _buildLockedAppsPreview(),

            const SizedBox(height: 30),

            // 时长选择器
            if (!_timerService.isSessionActive) _buildDurationSelector(),

            const Spacer(),

            // 控制按钮
            _buildControlButton(),
          ],
        ),
      ),
    );
  }
}
