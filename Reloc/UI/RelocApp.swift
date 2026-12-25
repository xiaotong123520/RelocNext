import AppIntents
import SwiftUI

@main
struct RelocApp: App {
    @ObservedObject private var viewModel = RelocViewModel.shared

    init() {
        RelocAppShortcuts.updateAppShortcutParameters()
        RelocViewModel.applyLayoutDirection(isRTL: RelocViewModel.shared.appLanguage.isRTL)
    }

    var body: some Scene {
        let isRTL = viewModel.appLanguage.isRTL
        WindowGroup {
            ContentView(viewModel: viewModel)
                .id(isRTL)
                .tint(RelocTheme.accent)
                .preferredColorScheme(viewModel.appearanceMode.colorScheme)
                .environment(\.locale, viewModel.appLanguage.locale)
                .environment(\.layoutDirection, isRTL ? .rightToLeft : .leftToRight)
                .onAppear {
                    RelocViewModel.applyLayoutDirection(isRTL: isRTL)
                }
                .onOpenURL { url in
                    viewModel.handleIncomingURL(url)
                }
        }
    }
}

struct ContentView: View {
    @ObservedObject var viewModel: RelocViewModel
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("reloc.startupNoticeConfirmedV1") private var startupNoticeConfirmed = false

    var body: some View {
        TabView(selection: $viewModel.selectedTab) {
            MapPickerView(viewModel: viewModel, switchToConfig: { viewModel.selectedTab = 1 })
                .tabItem {
                    Label(L10n.tr("tab.location"), systemImage: "location.north.circle.fill")
                }
                .tag(0)

            ConfigurationView(viewModel: viewModel)
                .tabItem {
                    Label(L10n.tr("tab.settings"), systemImage: "gearshape.fill")
                }
                .tag(1)

            ProtocolLogsView(viewModel: viewModel)
                .tabItem {
                    Label(L10n.tr("tab.logs"), systemImage: "waveform.path.ecg")
                }
                .tag(2)
        }
        .onAppear {
            viewModel.processPendingInboxFiles()
        }
        .relocOnChange(of: scenePhase) { phase in
            if phase == .active {
                viewModel.processPendingInboxFiles()
            }
        }
        .overlay {
            if !startupNoticeConfirmed {
                StartupNoticeView { startupNoticeConfirmed = true }
            }
        }
        .alert(L10n.tr("common.alert.title"), isPresented: Binding(
            get: { viewModel.alertMessage != nil },
            set: { if !$0 { viewModel.alertMessage = nil } }
        )) {
            Button(L10n.tr("common.ok"), role: .cancel) {
                viewModel.alertMessage = nil
            }
        } message: {
            Text(viewModel.alertMessage ?? "")
        }
    }
}


/// 首次进入须知：10 秒倒计时后才能确认，只弹一次（设置里可重看）。
struct StartupNoticeView: View {
    let onConfirm: () -> Void
    @State private var remaining = 10
    var body: some View {
        ZStack {
            Color.black.opacity(0.35).ignoresSafeArea()
            VStack(spacing: 20) {
                Image(systemName: "hand.raised.fill")
                    .font(.system(size: 28, weight: .semibold))
                    .foregroundStyle(RelocTheme.accent)
                    .frame(width: 64, height: 64)
                    .background(RelocTheme.accent.opacity(0.12), in: Circle())
                Text("使用提示").font(.title2.bold())
                Text("严禁倒卖，谁倒卖死全家")
                    .font(.headline).multilineTextAlignment(.center).lineSpacing(6)
                Text("作者 Tong · 微信 CintaLt")
                    .font(.subheadline).foregroundStyle(.secondary)
                Button {
                    guard remaining == 0 else { return }
                    onConfirm()
                } label: {
                    Text(remaining > 0 ? "确定（\(remaining) 秒）" : "确定")
                        .font(.headline).monospacedDigit().foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: 50)
                        .background(RelocTheme.accent.opacity(remaining > 0 ? 0.4 : 1),
                                    in: RoundedRectangle(cornerRadius: 16))
                }
                .buttonStyle(.plain)
                .disabled(remaining > 0)
            }
            .padding(26).frame(maxWidth: 350)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 28))
            .padding(24)
        }
        .task {
            remaining = 10
            while remaining > 0 {
                try? await Task.sleep(for: .seconds(1))
                if Task.isCancelled { return }
                remaining -= 1
            }
        }
    }
}
