import 'package:flutter/material.dart';
import 'screens/home_screen.dart';
import 'utils/constants.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // 应用启动时的初始化（可选）
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConstants.appName,
      theme: ThemeData(
        primaryColor: Color(AppConstants.primaryColor),
        useMaterial3: true,
      ),
      home: const HomeScreen(),  // 直接使用HomeScreen
      debugShowCheckedModeBanner: false,
    );
  }
}