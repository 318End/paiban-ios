import LocalAuthentication
import SwiftUI

struct AppLockView: View {
    let onUnlock: () -> Void
    @State private var authFailed = false

    var body: some View {
        ZStack {
            AppBackdrop().ignoresSafeArea()

            VStack(spacing: 40) {
                Spacer()

                VStack(spacing: 20) {
                    ZStack {
                        Circle()
                            .fill(Color.pbAccentSoft)
                            .frame(width: 100, height: 100)
                        Image(systemName: authFailed ? "lock.slash.fill" : "lock.fill")
                            .font(.system(size: 44, weight: .bold))
                            .foregroundStyle(authFailed ? Color.red.opacity(0.8) : Color.pbAccent)
                    }

                    VStack(spacing: 8) {
                        Text("排班记账")
                            .font(.system(size: 30, weight: .black, design: .rounded))
                            .foregroundStyle(Color.pbText)
                        Text(authFailed ? "验证失败，请重试" : "请验证身份以继续")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundStyle(authFailed ? .red.opacity(0.8) : Color.pbSubtext)
                    }
                }

                Spacer()

                Button(action: authenticate) {
                    HStack(spacing: 12) {
                        Image(systemName: biometricIcon)
                            .font(.system(size: 22, weight: .bold))
                        Text(biometricLabel)
                            .font(.system(size: 18, weight: .bold))
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
                    .background(
                        LinearGradient(
                            colors: [Color.pbAccent, Color.pbAccent2],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
                .padding(.horizontal, 40)
                .padding(.bottom, 60)
            }
        }
        .onAppear { authenticate() }
    }

    private var biometricIcon: String {
        let context = LAContext()
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else {
            return "lock.open.fill"
        }
        return context.biometryType == .faceID ? "faceid" : "touchid"
    }

    private var biometricLabel: String {
        let context = LAContext()
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else {
            return "输入密码解锁"
        }
        return context.biometryType == .faceID ? "Face ID 解锁" : "Touch ID 解锁"
    }

    private func authenticate() {
        authFailed = false
        let context = LAContext()
        var error: NSError?
        let policy: LAPolicy = context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error)
            ? .deviceOwnerAuthenticationWithBiometrics
            : .deviceOwnerAuthentication

        context.evaluatePolicy(policy, localizedReason: "解锁排班记账，保护您的客户隐私") { success, _ in
            DispatchQueue.main.async {
                if success {
                    withAnimation(.easeOut(duration: 0.25)) { onUnlock() }
                } else {
                    authFailed = true
                    UIImpactFeedbackGenerator(style: .rigid).impactOccurred()
                }
            }
        }
    }
}
