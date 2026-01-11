import 'package:flutter/material.dart';
import '../models/focus_session.dart';
import '../data/motivational_texts.dart';

/// 应用锁定对话框
/// 当用户尝试打开被锁定的应用时显示
class AppLockDialog extends StatefulWidget {
  final String packageName;
  final FocusSession focusSession;
  final Function() onDismiss;

  const AppLockDialog({
    super.key,
    required this.packageName,
    required this.focusSession,
    required this.onDismiss,
  });

  @override
  State<AppLockDialog> createState() => _AppLockDialogState();
}

class _AppLockDialogState extends State<AppLockDialog> {
  late String _targetText;
  String _userInput = '';
  bool _isVerifying = false;
  String _errorMessage = '';
  int _attemptCount = 0;

  @override
  void initState() {
    super.initState();
    _targetText = MotivationalTexts.getRandomText();
  }

  /// 验证输入的文本
  void _verifyText() {
    setState(() {
      _isVerifying = true;
      _errorMessage = '';
      _attemptCount++;
    });

    // 短暂延迟以显示加载效果
    Future.delayed(const Duration(milliseconds: 300), () {
      if (!mounted) return;

      if (_userInput.trim() == _targetText) {
        // 输入正确，关闭对话框
        Navigator.pop(context);
      } else {
        // 输入错误
        setState(() {
          _errorMessage = '输入错误，请重试';
          _userInput = '';
          _isVerifying = false;
        });

        // 显示额外提示
        if (_attemptCount >= 3) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('提示：请仔细阅读下方文本后输入'),
              duration: Duration(seconds: 2),
            ),
          );
        }
      }
    });
  }

  /// 构建文本输入框
  Widget _buildTextInput() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 目标文本展示
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.blue.shade50,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.blue.shade300),
          ),
          child: Text(
            _targetText,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(height: 16),
        
        // 输入框
        TextField(
          enabled: !_isVerifying,
          onChanged: (value) {
            setState(() {
              _userInput = value;
            });
          },
          onSubmitted: (_) {
            if (_userInput.isNotEmpty && !_isVerifying) {
              _verifyText();
            }
          },
          decoration: InputDecoration(
            hintText: '请输入上方文本内容',
            prefixIcon: const Icon(Icons.edit),
            suffixIcon: _isVerifying
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: Padding(
                      padding: EdgeInsets.all(12.0),
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : null,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            errorText: _errorMessage.isEmpty ? null : _errorMessage,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 12,
            ),
          ),
        ),
      ],
    );
  }

  /// 构建按钮
  Widget _buildButtons() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        // 返回按钮（无法取消）
        TextButton(
          onPressed: null, // 禁用返回按钮
          child: const Text('返回'),
        ),
        const SizedBox(width: 8),
        // 验证按钮
        ElevatedButton(
          onPressed: (_userInput.isEmpty || _isVerifying) ? null : _verifyText,
          child: const Text('验证'),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 标题
              Text(
                '应用被锁定',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),

              // 提示信息
              Text(
                '该应用在专注时间内已被锁定。',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Colors.grey[600],
                    ),
              ),
              const SizedBox(height: 16),

              // 剩余时间
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.timer, color: Colors.orange),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '剩余时间: ${widget.focusSession.remainingTimeString}',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // 提示文本
              const Text(
                '请输入下方文本以移除弹窗：',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 12),

              // 输入框
              _buildTextInput(),
              const SizedBox(height: 24),

              // 按钮
              _buildButtons(),
            ],
          ),
        ),
      ),
    );
  }
}
