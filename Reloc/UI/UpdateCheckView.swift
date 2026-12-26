import SwiftUI

struct UpdateCheckView: View {
    @Environment(\.openURL) private var openURL
    @AppStorage("updatePromptEnabled") private var promptEnabled = true
    @State private var status = "未检查"
    @State private var notes = ""
    @State private var releaseURL: URL?
    @State private var showPopup = false
    @State private var checking = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Text("当前版本")
                    Spacer()
                    Text("\(UpdateChecker.currentVersion) (\(UpdateChecker.currentBuild))")
                        .foregroundStyle(.secondary)
                }
                HStack {
                    Text("最新版本")
                    Spacer()
                    Text(status)
                        .foregroundStyle(releaseURL == nil ? Color.secondary : Color.red)
                }
                if !notes.isEmpty {
                    Text(notes)
                        .foregroundStyle(.secondary)
                }
                Button {
                    check()
                } label: {
                    Label(checking ? "检查中…" : "检查更新", systemImage: "arrow.clockwise")
                        .frame(maxWidth: .infinity)
                }
                .disabled(checking)
                if let releaseURL {
                    Button("立即更新") {
                        openURL(releaseURL)
                    }
                    .frame(maxWidth: .infinity)
                    .buttonStyle(.borderedProminent)
                    .tint(.red)
                }
                Toggle("显示更新弹窗", isOn: $promptEnabled)
                Text("显示更新弹窗、角标和「发现新版本」。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .padding()
        }
        .navigationTitle("检查更新")
        .navigationBarTitleDisplayMode(.inline)
        .task { check() }
        .alert("发现新版本", isPresented: $showPopup) {
            Button("稍后", role: .cancel) {}
            if let releaseURL {
                Button("立即更新") { openURL(releaseURL) }
            }
        } message: {
            Text(notes.isEmpty ? status : notes)
        }
    }

    private func check() {
        guard !checking else { return }
        checking = true
        Task { @MainActor in
            let result = await UpdateChecker.checkForUpdates()
            checking = false
            switch result {
            case .upToDate(_, let latest):
                status = latest.version
                notes = "已是最新版本。"
                releaseURL = nil
            case .updateAvailable(_, let latest):
                status = "有更新 \(latest.version)"
                notes = latest.name
                releaseURL = latest.htmlURL
                if promptEnabled { showPopup = true }
            case .noRelease(_):
                status = "暂无发布"
            case .failed(let detail):
                status = "检查失败"
                notes = detail
            }
        }
    }
}
