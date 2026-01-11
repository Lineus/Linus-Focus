import 'package:flutter/material.dart';
import '../models/focus_session.dart';
import '../data/motivational_texts.dart';
import '../utils/constants.dart';

// 如果 app_locker_service.dart 中没有定义，就在这里定义
enum LockMethod {
  password,
  motivationalText,
}

class LockScreen extends StatefulWidget {
  final FocusSession session;
  final Function() onUnlockSuccess;

  const LockScreen({
    super.key,
    required this.session,
    required this.onUnlockSuccess,
  });

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  late LockMethod _lockMethod;
  late String _targetText; // 用于语录验证
  String _passwordInput = ''; // 密码输入
  String _textInput = ''; // 语录输入
  bool _isVerifying = false;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    // 这里直接判断，不依赖 AppLockService
    _lockMethod = widget.session.isTimeUp 
        ? LockMethod.password 
        : LockMethod.motivationalText;
    
    if (_lockMethod == LockMethod.motivationalText) {
      _targetText = MotivationalTexts.getRandomText();
    }
  }

  // 验证密码
  void _verifyPassword() {
    setState(() {
      _isVerifying = true;
      _errorMessage = '';
    });

    // 简单密码验证
    if (_passwordInput == '123456') {  // 临时硬编码
      _onUnlockSuccess();
    } else {
      setState(() {
        _errorMessage = '密码错误，请重试';
        _passwordInput = '';
        _isVerifying = false;
      });
    }
  }

  // 验证语录
  void _verifyText() {
    setState(() {
      _isVerifying = true;
      _errorMessage = '';
    });

    // 简单验证
    if (_textInput == _targetText) {
      _onUnlockSuccess();
    } else {
      setState(() {
        _errorMessage = '输入错误，请重试';
        _textInput = '';
        _isVerifying = false;
      });
    }
  }

  // 解锁成功
  void _onUnlockSuccess() {
    widget.onUnlockSuccess();
  }

  // 获取时间状态文本
  String _getTimeStatus() {
    if (widget.session.isTimeUp) {
      return '专注时间已结束';
    } else {
      return '剩余时间：${widget.session.remainingTimeString}';
    }
  }

  // 获取验证提示
  String _getVerificationPrompt() {
    if (widget.session.isTimeUp) {
      return '专注时间已结束，请输入密码解锁：';
    } else {
      return '专注时间未结束，请输入以下文字解锁：';
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: Colors.grey[100],
        body: SafeArea(
          child: SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: MediaQuery.of(context).size.height,
              ),
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    // 顶部图标和信息区域
                    Column(
                      children: [
                        Icon(
                          Icons.lock,
                          size: 50,
                          color: Color(AppConstants.primaryColor),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          '专注模式已开启',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Color(AppConstants.primaryColor),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _getTimeStatus(),
                          style: const TextStyle(fontSize: 14, color: Colors.grey),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // 进度条区域
                    Column(
                      children: [
                        LinearProgressIndicator(
                          value: widget.session.progress,
                          backgroundColor: Colors.grey[300],
                          color: Color(AppConstants.primaryColor),
                          minHeight: 6,
                          borderRadius: BorderRadius.circular(3),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${(widget.session.progress * 100).toStringAsFixed(0)}%',
                          style: const TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // 验证方式标题
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Text(
                        _getVerificationPrompt(),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // 动态显示验证界面
                    if (_lockMethod == LockMethod.password)
                      _buildPasswordInput()
                    else
                      _buildTextInput(),

                    if (_errorMessage.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text(
                        _errorMessage,
                        style: const TextStyle(color: Colors.red, fontSize: 13),
                      ),
                    ],
                    const SizedBox(height: 20),

                    // 解锁按钮
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _isVerifying
                            ? null
                            : () {
                          if (_lockMethod == LockMethod.password) {
                            _verifyPassword();
                          } else {
                            _verifyText();
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Color(AppConstants.primaryColor),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          textStyle: const TextStyle(fontSize: 16),
                        ),
                        child: _isVerifying
                            ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation(Colors.white),
                          ),
                        )
                            : const Text('解锁(目前需点击这个刷新剩余时间)'),
                      ),
                    ),

                    // 换一句按钮（仅语录模式显示）
                    if (_lockMethod == LockMethod.motivationalText) ...[
                      const SizedBox(height: 12),
                      OutlinedButton(
                        onPressed: _isVerifying
                            ? null
                            : () {
                          setState(() {
                            _targetText = MotivationalTexts.getRandomText();
                            _textInput = '';
                            _errorMessage = '';
                          });
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.blue,
                          side: const BorderSide(color: Colors.blue),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 24, vertical: 10),
                        ),
                        child: const Text('换一句',
                            style: TextStyle(fontSize: 14)),
                      ),
                    ],
                    const SizedBox(height: 16),

                    // 提示文本
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 20),
                      child: Text(
                        '专注期间，被锁定的应用将无法使用',
                        style: TextStyle(color: Colors.grey, fontSize: 11),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // 构建密码输入界面
  Widget _buildPasswordInput() {
    return Column(
      children: [
        TextField(
          obscureText: true,
          enabled: !_isVerifying,
          controller: TextEditingController(text: _passwordInput),
          onChanged: (value) => _passwordInput = value,
          decoration: InputDecoration(
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            filled: true,
            fillColor: Colors.white,
            hintText: '请输入6位数字密码',
            contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            isDense: true,
          ),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 18, letterSpacing: 3),
          keyboardType: TextInputType.number,
          maxLength: 6,
        ),
        const SizedBox(height: 8),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            '专注时间结束后可使用密码快速解锁',
            style: TextStyle(color: Colors.grey, fontSize: 11),
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }

  // 构建语录输入界面
  Widget _buildTextInput() {
    return Column(
      children: [
        // 目标语录展示
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          margin: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.grey[300]!),
          ),
          child: Text(
            _targetText,
            style: const TextStyle(fontSize: 16, height: 1.4),
            textAlign: TextAlign.center,
          ),
        ),

        const SizedBox(height: 16),

        // 输入框
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: TextField(
            enabled: !_isVerifying,
            controller: TextEditingController(text: _textInput),
            onChanged: (value) => _textInput = value,
            decoration: InputDecoration(
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              filled: true,
              fillColor: Colors.white,
              hintText: '请逐字输入上面的文字',
              contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              isDense: true,
            ),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 15),
            maxLines: 2,
          ),
        ),

        const SizedBox(height: 8),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            '必须逐字正确输入，不能复制粘贴',
            style: TextStyle(color: Colors.grey, fontSize: 11),
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }
}