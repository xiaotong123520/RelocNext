import SwiftUI

/// wloc-style running-loop creator: generates a closed loop around the
/// current target pin and saves it as a normal saved route.
struct WlocRunningLoopSheet: View {
    @ObservedObject var viewModel: RelocViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var name = "跑步环线"
    @State private var shape: RunningLoopShape = .circle
    @State private var lapDistanceKm = 1.0
    @State private var paceSecondsPerKm = 360.0
    @State private var laps = 3
    @State private var rotationDegrees: Double = 0
    @State private var reverseDirection = false
    @State private var savedMessage: String?

    private var estimatedLapMeters: Double { lapDistanceKm * 1000 }
    private var estimatedTotalKm: Double { lapDistanceKm * Double(laps) }
    private var estimatedMinutes: Double { paceSecondsPerKm * estimatedTotalKm / 60 }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("路线名称", text: $name)
                    Picker("环线形状", selection: $shape) {
                        ForEach(RunningLoopShape.allCases) { shape in
                            Label(shape.title, systemImage: shape.systemImage).tag(shape)
                        }
                    }
                } header: {
                    Text("跑步环线")
                } footer: {
                    Text("以当前地图选点为中心生成闭合环线。支持圆形 / 椭圆 / 圆角矩形 / 操场跑道 / 8 字。保存后在路线列表启动。")
                }

                Section {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(String(format: "单圈 %.2f km", lapDistanceKm))
                            .monospacedDigit()
                        Slider(value: $lapDistanceKm, in: 0.2...5.0, step: 0.05)
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        Text("配速 \(RouteGeometry.formatPaceSeconds(Int(paceSecondsPerKm))) /km")
                            .monospacedDigit()
                        Slider(value: $paceSecondsPerKm, in: 240...600, step: 5)
                    }
                    Stepper("圈数 \(laps)", value: $laps, in: 1...50)
                    VStack(alignment: .leading, spacing: 6) {
                        Text(String(format: "旋转 %.0f°", rotationDegrees))
                            .monospacedDigit()
                        Slider(value: $rotationDegrees, in: 0...360, step: 5)
                    }
                    Toggle("反向绕行", isOn: $reverseDirection)
                } header: {
                    Text("距离与配速")
                } footer: {
                    Text(String(
                        format: "预计总距离 %.2f km · 约 %.0f 分钟",
                        estimatedTotalKm, estimatedMinutes
                    ))
                }

                Section {
                    ForEach(viewModel.wlocDiagnosticsSummary.lines, id: \.self) { line in
                        Text(line)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                } header: {
                    Text("定位路线诊断")
                }

                if let savedMessage {
                    Section {
                        Label(savedMessage, systemImage: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                    }
                }
            }
            .navigationTitle("跑步环线")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("生成并保存") {
                        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
                        let rot: Double
                        if reverseDirection {
                            rot = (rotationDegrees + 180).truncatingRemainder(dividingBy: 360)
                        } else {
                            rot = rotationDegrees
                        }
                        if let route = viewModel.addRunningLoopRoute(
                            name: trimmed.isEmpty ? "跑步环线" : trimmed,
                            lapDistanceMeters: estimatedLapMeters,
                            shape: shape,
                            paceSecondsPerKm: paceSecondsPerKm,
                            laps: laps,
                            rotationDegrees: rot
                        ) {
                            savedMessage = "已保存「\(route.name)」，到路线列表启动"
                        } else {
                            savedMessage = "生成失败，换个选点再试"
                        }
                    }
                }
            }
        }
    }
}
