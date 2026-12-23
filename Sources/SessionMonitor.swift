import Combine
import Foundation

/// 应用运行期间的登录状态巡检。只有此前成功读取过已购才启动；
/// 只有官方明确重定向到登录页（notLoggedIn）才提示过期，网络错误不误报。
/// iOS 挂起应用时定时器也会暂停，恢复前台时会立即补检一次。
@MainActor
final class SessionMonitor: ObservableObject {
    @Published private(set) var sessionExpired = false
    @Published private(set) var isMonitoring = false

    private let loader = LibraryPageLoader()
    private var timer: Timer?
    private var isChecking = false
    private var requestID = UUID()

    func noteLoggedIn() {
        sessionExpired = false
        isMonitoring = true
        startTimer()
    }

    private func startTimer() {
        timer?.invalidate()
        let timer = Timer(timeInterval: 180, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in self?.checkSession() }
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }

    /// 切回前台时调用，立刻补检；用户点在提示上的「关闭」后不会自动重新启动。
    func checkOnForeground() {
        guard isMonitoring, !sessionExpired else { return }
        checkSession()
    }

    func checkSession() {
        guard isMonitoring, !isChecking, !sessionExpired else { return }
        isChecking = true
        requestID = UUID()
        let current = requestID
        // DMM TV 是统一 DMM 登录的主会话；FANZA 已由登录后的官方 SSO 桥接共享。
        loader.load(service: .dmm) { [weak self] result in
            guard let self, self.isMonitoring, self.requestID == current else { return }
            self.isChecking = false
            if case .notLoggedIn = result {
                self.sessionExpired = true
                self.stopTimer()
            }
        }
    }

    func dismissExpiredNotice() {
        sessionExpired = false
        isMonitoring = false
        isChecking = false
        requestID = UUID()
        stopTimer()
    }
}
