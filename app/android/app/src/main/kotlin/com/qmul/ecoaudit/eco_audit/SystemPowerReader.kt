package com.qmul.ecoaudit.eco_audit

import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.BatteryManager
import java.io.File
import java.io.RandomAccessFile
import kotlin.math.abs

class SystemPowerReader(private val context: Context) {
    private val batteryManager = context.getSystemService(Context.BATTERY_SERVICE) as BatteryManager

    fun getBatteryCurrentNow(): Long {
        // Method 1: BatteryManager API (returns microamperes)
        val currentMicroAmps = batteryManager.getLongProperty(BatteryManager.BATTERY_PROPERTY_CURRENT_NOW)
        if (currentMicroAmps != Long.MIN_VALUE && currentMicroAmps != 0L) {
            return abs(currentMicroAmps)
        }

        // Method 2: Linux sysfs fallback
        val sysfsPaths = arrayOf(
            "/sys/class/power_supply/battery/current_now",
            "/sys/class/power_supply/battery/current_avg"
        )
        for (path in sysfsPaths) {
            try {
                val file = File(path)
                if (file.exists()) {
                    val reader = RandomAccessFile(file, "r")
                    val line = reader.readLine()
                    reader.close()
                    val value = line.trim().toLong()
                    return abs(value)
                }
            } catch (e: Exception) {
                // Ignore and try next
            }
        }
        return 0L
    }

    fun getBatteryVoltageNow(): Double {
        // Method 1: ACTION_BATTERY_CHANGED intent (returns millivolts)
        try {
            val filter = IntentFilter(Intent.ACTION_BATTERY_CHANGED)
            val batteryStatus = context.registerReceiver(null, filter)
            if (batteryStatus != null) {
                val voltage = batteryStatus.getIntExtra(BatteryManager.EXTRA_VOLTAGE, -1)
                if (voltage != -1) {
                    return voltage.toDouble() // in mV
                }
            }
        } catch (e: Exception) {
            // Ignore
        }

        // Method 2: Linux sysfs fallback
        val sysfsPaths = arrayOf(
            "/sys/class/power_supply/battery/voltage_now",
            "/sys/class/power_supply/battery/batt_vol"
        )
        for (path in sysfsPaths) {
            try {
                val file = File(path)
                if (file.exists()) {
                    val reader = RandomAccessFile(file, "r")
                    val line = reader.readLine()
                    reader.close()
                    val value = line.trim().toDouble()
                    // sysfs voltage is usually in microvolts. If it is very large, it's microvolts.
                    return if (value > 50000) value / 1000.0 else value
                }
            } catch (e: Exception) {
                // Ignore and try next
            }
        }
        return 3800.0 // Default fallback voltage in mV
    }

    fun getBatteryTemperature(): Double {
        try {
            val filter = IntentFilter(Intent.ACTION_BATTERY_CHANGED)
            val batteryStatus = context.registerReceiver(null, filter)
            if (batteryStatus != null) {
                val temp = batteryStatus.getIntExtra(BatteryManager.EXTRA_TEMPERATURE, -1)
                if (temp != -1) {
                    return temp / 10.0 // convert tenths of a degree to Celsius
                }
            }
        } catch (e: Exception) {
            // Ignore
        }
        return 0.0
    }

    fun getSystemTimeNanos(): Long {
        return System.nanoTime()
    }
}
