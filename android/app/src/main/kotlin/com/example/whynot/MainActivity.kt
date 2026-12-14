package com.example.whynot

import android.content.Intent
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var widgetChannel: MethodChannel? = null
    private var pendingLaunchAction: String? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        pendingLaunchAction = intent?.getStringExtra(WidgetStore.EXTRA_LAUNCH_ACTION)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val action = intent.getStringExtra(WidgetStore.EXTRA_LAUNCH_ACTION)
        if (!action.isNullOrBlank()) {
            val channel = widgetChannel
            if (channel != null) {
                channel.invokeMethod("onLaunchAction", action)
            } else {
                pendingLaunchAction = action
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        widgetChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.example.whynot/widgets"
        )
        widgetChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "syncWidgets" -> {
                    val rotatingJson = call.argument<String>("rotatingItemsJson") ?: "[]"
                    val quranJson = call.argument<String>("quranItemsJson") ?: "[]"
                    val streakStartMs =
                        call.argument<Number>("streakStartMs")?.toLong()
                            ?: System.currentTimeMillis()
                    val pledgedToday = call.argument<Boolean>("pledgedToday") ?: false
                    val pledgeStreakCount =
                        call.argument<Number>("pledgeStreakCount")?.toInt() ?: 0
                    val pinnedTitle = call.argument<String>("pinnedTitle") ?: ""
                    val pinnedBody = call.argument<String>("pinnedBody") ?: ""
                    val pinnedSource = call.argument<String>("pinnedSource") ?: ""

                    WidgetStore.saveSyncData(
                        context = applicationContext,
                        rotatingItemsJson = rotatingJson,
                        quranItemsJson = quranJson,
                        streakStartMs = streakStartMs,
                        pledgedToday = pledgedToday,
                        pledgeStreakCount = pledgeStreakCount,
                        pinnedTitle = pinnedTitle,
                        pinnedBody = pinnedBody,
                        pinnedSource = pinnedSource
                    )
                    WidgetStore.updateAllWidgets(applicationContext)
                    result.success(null)
                }

                "getInitialLaunchAction" -> {
                    val action = pendingLaunchAction
                    pendingLaunchAction = null
                    result.success(action)
                }

                else -> result.notImplemented()
            }
        }
    }
}
