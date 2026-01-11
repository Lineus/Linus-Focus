package com.example.linus_focus

import android.accessibilityservice.AccessibilityService
import android.accessibilityservice.AccessibilityServiceInfo
import android.content.Context
import android.content.Intent
import android.os.Handler
import android.os.Looper
import android.util.Log
import android.view.accessibility.AccessibilityEvent

class MyAccessibilityService : AccessibilityService() {
    private val TAG = "MyAccessibilityService"

    override fun onServiceConnected() {
        super.onServiceConnected()
        val info = AccessibilityServiceInfo()
        info.eventTypes = AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED or AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED
        info.feedbackType = AccessibilityServiceInfo.FEEDBACK_GENERIC
        info.notificationTimeout = 100
        info.flags = AccessibilityServiceInfo.FLAG_REPORT_VIEW_IDS
        serviceInfo = info
        Log.i(TAG, "无障碍服务已连接")
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (event == null) return
        if (event.eventType != AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED &&
            event.eventType != AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED) return

        val pkg = event.packageName?.toString() ?: return

        try {
            val prefs = getSharedPreferences("linus_focus_prefs", Context.MODE_PRIVATE)
            val blockedCsv = prefs.getString("blocked_packages", "") ?: ""
            if (blockedCsv.isEmpty()) return
            // 修复：使用 filter 替代 Kotlin/JS 风格的 where
            val blocked = blockedCsv.split(",").map { it.trim() }.filter { it.isNotEmpty() }.toSet()
            if (blocked.contains(pkg)) {
                Log.i(TAG, "检测到被限制应用 $pkg，执行 HOME 并尝试拉回应用")
                // 先回到主屏（模拟 Home）
                performGlobalAction(GLOBAL_ACTION_HOME)
                // 延迟启动/置顶 MainActivity
                Handler(Looper.getMainLooper()).postDelayed({
                    try {
                        val intent = Intent(this, MainActivity::class.java)
                        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_REORDER_TO_FRONT)
                        startActivity(intent)
                    } catch (ex: Exception) {
                        Log.e(TAG, "拉回主 Activity 失败: ${ex.message}")
                    }
                }, 300)
            }
        } catch (e: Exception) {
            Log.e(TAG, "处理事件失败: ${e.message}")
        }
    }

    override fun onInterrupt() {
        // no-op
    }
}
