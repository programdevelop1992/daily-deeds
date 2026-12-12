import LocalAuthentication
import SwiftUI

/// Covers the app with a calm lock screen when Face ID lock is on.
/// Uses device owner authentication, so the passcode works as a backup.
struct LockGate<Content: View>: View {
    @ViewBuilder var content: Content

    @AppStorage(SettingsKey.lockEnabled) private var lockEnabled = true
    @Environment(\.scenePhase) private var scenePhase
    @State private var unlocked = false
    @State private var failed = false
    @State private var authenticating = false

    var body: some View {
        ZStack {
            content
            if lockEnabled && !unlocked {
                lockScreen
                    .transition(.opacity)
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .background {
                unlocked = false
                failed = false
            }
            // After a failed try, wait for the Unlock button instead of prompting in a loop.
            if phase == .active, lockEnabled, !unlocked, !failed { authenticate() }
        }
        .onAppear {
            if lockEnabled { authenticate() }
        }
    }

    private var lockScreen: some View {
        VStack(spacing: 28) {
            Spacer()
            LanternView(light: LanternLight(goodCount: 1, possible: 3, unforgiven: 0))
                .frame(width: 220, height: 240)
                .background(Palette.card)
                .clipShape(RoundedRectangle(cornerRadius: 24))
            VStack(spacing: 8) {
                Text("Daily deeds")
                    .font(Typeface.serif(30))
                    .foregroundStyle(Palette.ink)
                Text(failed ? "Couldn’t unlock. Try again." : "Your deeds stay on this phone.")
                    .font(Typeface.sans(14))
                    .foregroundStyle(Palette.muted)
            }
            Spacer()
            PrimaryButton(title: "Unlock") { authenticate() }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Palette.ivory.ignoresSafeArea())
    }

    private func authenticate() {
        guard !authenticating else { return }
        authenticating = true
        let context = LAContext()
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) else {
            // No passcode set on the device: nothing to lock with.
            unlocked = true
            authenticating = false
            return
        }
        context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: "Unlock your daily deeds") { success, _ in
            DispatchQueue.main.async {
                withAnimation(.easeOut(duration: 0.3)) {
                    unlocked = success
                    failed = !success
                }
                authenticating = false
            }
        }
    }
}
