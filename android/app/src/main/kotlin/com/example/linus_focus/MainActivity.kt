package com.example.linus_focus

import android.app.ActivityManager
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Handler
import android.os.Looper
import androidx.core.content.ContextCompat
import android.content.pm.PackageManager
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.TimeUnit

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.example.linus_focus/foreground"
    private val PERMISSIONS_CHANNEL = "com.example.linus_focus/permissions"
    private val WINDOW_CHANNEL = "com.example.linus_focus/window"
    private var methodChannel: MethodChannel? = null
    private var permissionsChannel: MethodChannel? = null
    private var foregroundAppThread: Thread? = null
    private var isMonitoring = false
    private var lastPackageName: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        // 前台应用监听 Channel
        methodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        methodChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "startMonitoring" -> {
                    startMonitoring()
                    result.success(null)
                }
                "stopMonitoring" -> {
                    stopMonitoring()
                    result.success(null)
                }
                "getCurrentForegroundApp" -> {
                    val packageName = getForegroundPackageName()
                    result.success(packageName)
                }
                "bringToForeground" -> {
                    bringAppToForeground()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
        
        // 权限检查 Channel
        permissionsChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, PERMISSIONS_CHANNEL)
        permissionsChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "hasUsageStatsPermission" -> {
                    val hasPermission = checkUsageStatsPermission()
                    android.util.Log.d("MainActivity", "CHECK_PERM: $hasPermission")
                    result.success(hasPermission)
                }
                "openUsageAccessSettings" -> {
                    android.util.Log.d("MainActivity", "OPEN_SETTINGS: called")
                    openUsageAccessSettings()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
        
        // 置顶应用 Channel
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, WINDOW_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "bringToTop" -> {
                        bringAppToForeground()
                        result.success(true)
                    }
                    "openUsageSettings" -> {
                        openUsageAccessSettings()
                        result.success(true)
                    }
                    "openAccessibilitySettings" -> {
                        openAccessibilitySettings()
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun startMonitoring() {
        if (isMonitoring) return
        
        isMonitoring = true
        foregroundAppThread = Thread {
            val mainHandler = Handler(Looper.getMainLooper())
            while (isMonitoring) {
                try {
                    val packageName = getForegroundPackageName()
                    android.util.Log.d("MainActivity", "FOREGROUND: $packageName, LAST: $lastPackageName")
                    if (packageName != null && packageName != lastPackageName) {
                        lastPackageName = packageName
                        android.util.Log.d("MainActivity", "APP_CHANGED: Send to Dart: $packageName")
                        // Execute on main thread
                        mainHandler.post {
                            methodChannel?.invokeMethod("onForegroundAppChanged", packageName)
                        }
                    }
                    Thread.sleep(500)
                } catch (e: Exception) {
                    android.util.Log.e("MainActivity", "监听前台应用异常: ${e.message}")
                    e.printStackTrace()
                }
            }
        }
        foregroundAppThread?.start()
        android.util.Log.d("MainActivity", "启动前台应用监听线程")
    }

    private fun stopMonitoring() {
        isMonitoring = false
        foregroundAppThread?.join(1000)
        foregroundAppThread = null
    }

    private fun getForegroundPackageName(): String? {
        return try {
            // 优先使用 UsageStatsManager（最可靠，但需要权限）
            val result = getForegroundAppUsingUsageStats()
            if (result != null) {
                return result
            }
            // 备用方案：使用 ActivityManager
            getForegroundAppUsingActivityManager()
        } catch (e: Exception) {
            android.util.Log.e("MainActivity", "获取前台应用错误: ${e.message}")
            e.printStackTrace()
            null
        }
    }

    private fun getForegroundAppUsingUsageStats(): String? {
        return try {
            val usageStatsManager = getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
            val currentTime = System.currentTimeMillis()
            
            // 尝试多个时间范围
            for (minutesBack in arrayOf(1, 5, 10)) {
                val stats = usageStatsManager.queryUsageStats(
                    UsageStatsManager.INTERVAL_BEST,
                    currentTime - TimeUnit.MINUTES.toMillis(minutesBack.toLong()),
                    currentTime
                )
                
                if (stats.isNotEmpty()) {
                    stats.sortByDescending { it.lastTimeUsed }
                    val topStat = stats[0]
                    android.util.Log.d("MainActivity", "UsageStats 前台应用: ${topStat.packageName} (${minutesBack}分钟内)")
                    return topStat.packageName
                }
            }
            
            android.util.Log.d("MainActivity", "UsageStats 没有获取到前台应用")
            null
        } catch (e: SecurityException) {
            android.util.Log.w("MainActivity", "UsageStats 权限不足: ${e.message}")
            null
        } catch (e: Exception) {
            android.util.Log.e("MainActivity", "UsageStats 错误: ${e.message}")
            null
        }
    }

    private fun getForegroundAppUsingActivityManager(): String? {
        return try {
            val activityManager = getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
            val runningApps = activityManager.runningAppProcesses
            
            if (runningApps == null) {
                android.util.Log.w("MainActivity", "ActivityManager.runningAppProcesses 为 null")
                return null
            }
            
            android.util.Log.d("MainActivity", "ActivityManager 检测到 ${runningApps.size} 个运行进程")
            
            for (appProcess in runningApps) {
                if (appProcess.importance == ActivityManager.RunningAppProcessInfo.IMPORTANCE_FOREGROUND) {
                    // processName 可能包含冒号后的进程名，我们只需要包名
                    val packageName = appProcess.processName.split(":")[0]
                    android.util.Log.d("MainActivity", "ActivityManager 前台应用: $packageName")
                    return packageName
                }
            }
            
            android.util.Log.d("MainActivity", "ActivityManager 未找到前台应用")
            null
        } catch (e: Exception) {
            android.util.Log.e("MainActivity", "ActivityManager 错误: ${e.message}")
            null
        }
    }

    private fun bringAppToForeground() {
        try {
            val intent = Intent(this, MainActivity::class.java)
            intent.flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_REORDER_TO_FRONT or Intent.FLAG_ACTIVITY_BROUGHT_TO_FRONT
            startActivity(intent)
            android.util.Log.d("MainActivity", "APP_TO_FG: success")
        } catch (e: Exception) {
            android.util.Log.e("MainActivity", "APP_TO_FG_FAIL: ${e.message}")
            e.printStackTrace()
        }
    }

    private fun checkUsageStatsPermission(): Boolean {
        // 首先使用 checkSelfPermission 进行快速检查
        val permission = ContextCompat.checkSelfPermission(
            this,
            "android.permission.PACKAGE_USAGE_STATS"
        )
        
        val hasPermission = permission == PackageManager.PERMISSION_GRANTED
        android.util.Log.d("MainActivity", "checkSelfPermission 结果: $hasPermission (PackageManager.PERMISSION_GRANTED = ${PackageManager.PERMISSION_GRANTED})")
        
        return hasPermission
    }

    private fun openUsageAccessSettings() {
        try {
            val intent = Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS)
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            startActivity(intent)
        } catch (e: Exception) {
            try {
                val pkgIntent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS)
                pkgIntent.data = android.net.Uri.parse("package:$packageName")
                pkgIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                startActivity(pkgIntent)
            } catch (ex: Exception) {
                ex.printStackTrace()
            }
        }
    }

    private fun openAccessibilitySettings() {
        try {
            val intent = Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS)
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            startActivity(intent)
        } catch (e: Exception) {
            e.printStackTrace()
        }
    }

    override fun onDestroy() {
        super.onDestroy()
        stopMonitoring()
    }
}
