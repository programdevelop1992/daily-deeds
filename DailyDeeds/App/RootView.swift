import SwiftUI

enum Tab: String, CaseIterable, Identifiable {
    case today = "Today"
    case path = "Path"
    case reflect = "Reflect"
    case week = "Week"

    var id: String { rawValue }
}

struct RootView: View {
    @State private var tab: Tab = .today
    @State private var keyboardVisible = false

    var body: some View {
        VStack(spacing: 0) {
            Group {
                switch tab {
                case .today: NavigationStack { TodayView() }
                case .path: NavigationStack { PathView() }
                case .reflect: NavigationStack { ReflectView(onClose: { tab = .week }) }
                case .week: NavigationStack { WeekView() }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            // Hidden while typing so it never sits on top of a form.
            if !keyboardVisible {
                LanternTabBar(selection: $tab)
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in
            keyboardVisible = true
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
            keyboardVisible = false
        }
        .background(Palette.ivory.ignoresSafeArea())
        .task {
            let defaults = UserDefaults.standard
            await Reminders.scheduleAfterPrayer(enabled: defaults.object(forKey: SettingsKey.remindAfterPrayer) as? Bool ?? true)
            await Reminders.scheduleNightReflection(enabled: defaults.object(forKey: SettingsKey.nightReflection) as? Bool ?? true)
        }
    }
}

/// The quiet bottom bar from the design: three words, the current one in ink with a brass dot.
struct LanternTabBar: View {
    @Binding var selection: Tab

    var body: some View {
        VStack(spacing: 0) {
            Hairline()
            HStack {
                ForEach(Tab.allCases) { tab in
                    Button {
                        selection = tab
                    } label: {
                        VStack(spacing: 6) {
                            Text(tab.rawValue)
                                .font(Typeface.sans(13, selection == tab ? .semibold : .medium))
                                .foregroundStyle(selection == tab ? Palette.ink : Palette.muted)
                            Circle()
                                .fill(selection == tab ? Palette.brass : .clear)
                                .frame(width: 4, height: 4)
                        }
                        .frame(maxWidth: .infinity, minHeight: 56)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(selection == tab ? .isSelected : [])
                }
            }
            .padding(.top, 6)
        }
        .background(Palette.ivory.ignoresSafeArea(edges: .bottom))
    }
}

/// Standard screen frame: ivory, scrolling, with comfortable side margins.
struct ScreenScroll<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                content
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 32)
        }
        .scrollIndicators(.hidden)
        .background(Palette.ivory.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
    }
}
