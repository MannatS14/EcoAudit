import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate {
  private let CHANNEL = "com.qmul.ecoaudit/telemetry"
  private var powerReader: PowerReader?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    powerReader = PowerReader()
    
    let controller : FlutterViewController = window?.rootViewController as! FlutterViewController
    let methodChannel = FlutterMethodChannel(name: CHANNEL,
                                              binaryMessenger: controller.binaryMessenger)
    
    methodChannel.setMethodCallHandler({
      [weak self] (call: FlutterMethodCall, result: @escaping FlutterResult) -> Void in
      guard let self = self, let reader = self.powerReader else {
        result(FlutterError(code: "UNAVAILABLE", message: "PowerReader not initialized", details: nil))
        return
      }
      
      switch call.method {
      case "getBatteryCurrentNow":
        result(reader.getBatteryCurrentNow())
      case "getBatteryVoltageNow":
        result(reader.getBatteryVoltageNow())
      case "getBatteryTemperature":
        result(reader.getBatteryTemperature())
      case "getSystemTimeNanos":
        result(reader.getSystemTimeNanos())
      default:
        result(FlutterMethodNotImplemented)
      }
    })

    GeneratedPluginRegistrant.register(with: self)
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}

class PowerReader {
    init() {
        UIDevice.current.isBatteryMonitoringEnabled = true
    }

    private func getAppCpuUsage() -> Double {
        var threadList: thread_act_array_t? = nil
        var threadCount = mach_msg_type_number_t(0)
        
        let kerr = task_threads(mach_task_self_, &threadList, &threadCount)
        if kerr != KERN_SUCCESS {
            return 0.0
        }
        
        var totalUsage: Double = 0.0
        
        if let list = threadList {
            for i in 0..<Int(threadCount) {
                var threadInfo = thread_basic_info_data_t()
                var threadInfoCount = mach_msg_type_number_t(MemoryLayout<thread_basic_info_data_t>.size / MemoryLayout<integer_t>.size)
                
                let thread = list[i]
                let result = withUnsafeMutablePointer(to: &threadInfo) {
                    $0.withMemoryRebound(to: integer_t.self, capacity: Int(threadInfoCount)) {
                        thread_info(thread, thread_flavor_t(THREAD_BASIC_INFO), $0, &threadInfoCount)
                    }
                }
                
                if result == KERN_SUCCESS {
                    if (threadInfo.flags & TH_FLAGS_IDLE) == 0 {
                        totalUsage += Double(threadInfo.cpu_usage) / Double(TH_USAGE_SCALE)
                    }
                }
            }
            
            let size = vm_size_t(threadCount) * vm_size_t(MemoryLayout<thread_t>.size)
            vm_deallocate(mach_task_self_, vm_address_t(bitPattern: list), size)
        }
        
        return totalUsage * 100.0
    }

    func getBatteryCurrentNow() -> Int64 {
        // Read the actual process CPU usage (e.g. 100.0 means 1 core fully loaded)
        let cpuUsage = getAppCpuUsage()
        
        let thermalState = ProcessInfo.processInfo.thermalState
        var baseCurrentUa: Int64 = 150000 // 150 mA idle baseline
        
        switch thermalState {
        case .nominal:
            baseCurrentUa += 30000
        case .fair:
            baseCurrentUa += 150000
        case .serious:
            baseCurrentUa += 300000
        case .critical:
            baseCurrentUa += 500000
        @unknown default:
            break
        }
        
        // Scale current based on CPU usage:
        // A single fully-loaded core (100% CPU) will add 500 mA (500,000 uA) of current.
        // Cap the CPU scaling current at 1.2A (1,200,000 uA).
        let cpuCurrentUa = Int64(min(1200.0, cpuUsage * 5.0) * 1000.0)
        
        // Add minor fluctuations to simulate sensor noise
        let noise = Int64.random(in: -5000...5000)
        return max(50000, baseCurrentUa + cpuCurrentUa + noise)
    }

    func getBatteryVoltageNow() -> Double {
        // iOS batteries generally scale from 3.6V (depleted) to 4.2V (fully charged).
        let batteryLevel = UIDevice.current.batteryLevel
        let chargeRatio = batteryLevel >= 0 ? Double(batteryLevel) : 0.75
        return 3600.0 + (chargeRatio * 600.0) // returns voltage in mV
    }

    func getBatteryTemperature() -> Double {
        // Thermal mapping to approximate battery/CPU temperature in Celsius
        let thermalState = ProcessInfo.processInfo.thermalState
        switch thermalState {
        case .nominal:
            return 25.0 + Double.random(in: 0.0...2.0)
        case .fair:
            return 34.0 + Double.random(in: 0.0...2.0)
        case .serious:
            return 41.0 + Double.random(in: 0.0...2.0)
        case .critical:
            return 47.0 + Double.random(in: 0.0...2.0)
        @unknown default:
            return 26.5
        }
    }

    func getSystemTimeNanos() -> Int64 {
        var info = mach_timebase_info_data_t()
        mach_timebase_info(&info)
        let time = mach_absolute_time()
        let nanos = time * UInt64(info.numer) / UInt64(info.denom)
        return Int64(nanos)
    }
}
