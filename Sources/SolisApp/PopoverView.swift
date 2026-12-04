import SolisCore
import SwiftUI

struct PopoverView: View {
    @ObservedObject var controller: DisplayController
    let onQuit: () -> Void

    private var isPaused: Bool {
        if let until = controller.settings.pausedUntil {
            return until > Date()
        }
        return false
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 11) {
            headerSection
            Divider()
            modeSection
            sliderSection
            presetSection
            if controller.connectedDisplays.count > 1 {
                Divider()
                displayToggleSection
            }
            Divider()
            optionsSection
            Divider()
            footerSection
        }
        .padding(14)
        .frame(width: 320)
        .fixedSize(horizontal: true, vertical: true)
    }

    private func formatKelvin(_ value: Double) -> String {
        "\(Int((value / 50.0).rounded() * 50))K"
    }

    private func roundedBinding(_ source: Binding<Double>, step: Double) -> Binding<Double> {
        Binding(
            get: { source.wrappedValue },
            set: { source.wrappedValue = ($0 / step).rounded() * step }
        )
    }

    private var headerSection: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Image(systemName: "sun.horizon.fill")
                        .foregroundStyle(.orange)
                    Text("Solis")
                        .font(.headline)
                }
                Text("\(controller.activeState.phaseLabel) • \(formatKelvin(controller.activeState.kelvin)) • Dim \(Int(controller.activeState.dimming * 100))%")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text("\(controller.connectedDisplays.count) disp")
                .font(.caption2)
                .padding(.horizontal, 6)
                .padding(.vertical, 3)
                .background(.quaternary)
                .clipShape(Capsule())
        }
    }

    private var modeSection: some View {
        Picker("Mode", selection: $controller.settings.mode) {
            Text("Auto").tag(SolisMode.auto)
            Text("Manual").tag(SolisMode.manual)
            Text("Off").tag(SolisMode.off)
        }
        .pickerStyle(.segmented)
        .labelsHidden()
    }

    private var sliderSection: some View {
        VStack(alignment: .leading, spacing: 9) {
            if controller.settings.mode == .auto {
                VStack(alignment: .leading, spacing: 3) {
                    HStack {
                        Text("Daytime Warmth")
                            .font(.caption)
                        Spacer()
                        Text(formatKelvin(controller.settings.dayKelvin))
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                    Slider(value: roundedBinding($controller.settings.dayKelvin, step: 100), in: 4500...6500)
                        .onChange(of: controller.settings.dayKelvin) { _ in
                            controller.preview(kelvin: controller.settings.dayKelvin, dimming: controller.settings.dayDimming)
                        }
                }

                VStack(alignment: .leading, spacing: 3) {
                    HStack {
                        Text("Night Warmth")
                            .font(.caption)
                        Spacer()
                        Text(formatKelvin(controller.settings.nightKelvin))
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                    Slider(value: roundedBinding($controller.settings.nightKelvin, step: 100), in: 1800...6500)
                        .onChange(of: controller.settings.nightKelvin) { _ in
                            controller.preview(kelvin: controller.settings.nightKelvin, dimming: controller.settings.nightDimming)
                        }
                }

                VStack(alignment: .leading, spacing: 3) {
                    HStack {
                        Text("Night Dimming")
                            .font(.caption)
                        Spacer()
                        Text("\(Int(controller.settings.nightDimming * 100))%")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                    Slider(value: roundedBinding($controller.settings.nightDimming, step: 0.02), in: 0...0.60)
                        .onChange(of: controller.settings.nightDimming) { _ in
                            controller.preview(kelvin: controller.settings.nightKelvin, dimming: controller.settings.nightDimming)
                        }
                }
            } else {
                VStack(alignment: .leading, spacing: 3) {
                    HStack {
                        Text("Color Temperature")
                            .font(.caption)
                        Spacer()
                        Text(formatKelvin(controller.settings.manualKelvin))
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                    Slider(value: roundedBinding($controller.settings.manualKelvin, step: 100), in: 1800...6500)
                        .disabled(controller.settings.mode == .off)
                }

                VStack(alignment: .leading, spacing: 3) {
                    HStack {
                        Text("Dimming")
                            .font(.caption)
                        Spacer()
                        Text("\(Int(controller.settings.manualDimming * 100))%")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                    Slider(value: roundedBinding($controller.settings.manualDimming, step: 0.02), in: 0...0.60)
                        .disabled(controller.settings.mode == .off)
                }
            }
        }
    }

    private var presetSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Profiles")
                .font(.caption2)
                .foregroundStyle(.secondary)
            HStack(spacing: 6) {
                presetButton("True", kelvin: 6500, dim: 0.0)
                presetButton("Code", kelvin: 4600, dim: 0.04)
                presetButton("Sunset", kelvin: 3200, dim: 0.12)
                presetButton("Candle", kelvin: 1900, dim: 0.25)
            }
        }
    }

    private func presetButton(_ title: String, kelvin: Double, dim: Double) -> some View {
        Button(title) {
            controller.applyPreset(kelvin: kelvin, dimming: dim)
        }
        .buttonStyle(.bordered)
        .controlSize(.small)
        .frame(maxWidth: .infinity)
    }

    private var displayToggleSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Per-Display Filter")
                .font(.caption2)
                .foregroundStyle(.secondary)
            HStack(spacing: 6) {
                ForEach(controller.connectedDisplays) { disp in
                    let enabled = controller.isDisplayEnabled(disp.id)
                    Button {
                        controller.toggleDisplay(disp.id)
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: enabled ? "display" : "eye.slash")
                            Text(disp.name)
                                .lineLimit(1)
                        }
                        .font(.caption2)
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .tint(enabled ? .orange : .secondary)
                    .controlSize(.small)
                }
            }
        }
    }

    private var optionsSection: some View {
        VStack(alignment: .leading, spacing: 7) {
            Picker("Engine", selection: $controller.settings.backend) {
                Text("Overlay (DisplayLink)").tag(RenderBackend.overlay)
                Text("Hardware Gamma").tag(RenderBackend.gamma)
            }
            .pickerStyle(.menu)
            .font(.caption)

            Toggle("Auto-pause in design/photo apps", isOn: $controller.settings.appAwarePauseEnabled)
                .font(.caption)

            if let appName = controller.frontmostAppName,
               controller.settings.appAwarePauseEnabled {
                Button(controller.isFrontmostAppExcluded ? "Re-enable in \(appName)" : "Disable for \(appName)") {
                    controller.toggleFrontmostAppExclusion()
                }
                .buttonStyle(.link)
                .font(.caption2)
            }

            Toggle("Hide tint from screenshots", isOn: $controller.settings.hideFromScreenshots)
                .font(.caption)

            Toggle("20-20-20 eye break reminder", isOn: $controller.settings.breakReminderEnabled)
                .font(.caption)
        }
    }

    private var footerSection: some View {
        HStack {
            if isPaused {
                Button("Resume") {
                    controller.resumeNow()
                }
                .controlSize(.small)
            } else {
                Button("Pause 1h") {
                    controller.pauseForOneHour()
                }
                .controlSize(.small)
            }

            Spacer()

            Text(String(format: "Sun %.1f°", controller.activeState.solarElevation))
                .font(.caption2.monospacedDigit())
                .foregroundStyle(.secondary)

            Spacer()

            Button("Quit") {
                onQuit()
            }
            .controlSize(.small)
        }
    }
}
