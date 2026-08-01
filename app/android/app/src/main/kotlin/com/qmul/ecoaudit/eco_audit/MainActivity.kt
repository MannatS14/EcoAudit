package com.qmul.ecoaudit.eco_audit

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.qmul.ecoaudit/telemetry"
    private lateinit var powerReader: SystemPowerReader

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        powerReader = SystemPowerReader(this)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "getBatteryCurrentNow" -> {
                    result.success(powerReader.getBatteryCurrentNow())
                }
                "getBatteryVoltageNow" -> {
                    result.success(powerReader.getBatteryVoltageNow())
                }
                "getBatteryTemperature" -> {
                    result.success(powerReader.getBatteryTemperature())
                }
                "getSystemTimeNanos" -> {
                    result.success(powerReader.getSystemTimeNanos())
                }
                else -> {
                    result.notImplemented()
                }
            }
        }
    }
}
