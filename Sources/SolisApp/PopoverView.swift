import AppKit
import SolisCore
import SwiftUI

struct PopoverView: View {
    @ObservedObject var controller: DisplayController
    let onQuit: () -> Void
    @State private var showAbout = false

    private var l10n: L10n {
        L10n(language: controller.settings.language)
    }

    private var isPaused: Bool {
        if let until = controller.settings.pausedUntil {
            return until > Date()
        }
        return false
    }

    var body: some View {
        Group {
            if showAbout {
                aboutSection
            } else {
                mainSection
            }
        }
        .padding(14)
        .frame(width: 326)
        .fixedSize(horizontal: true, vertical: true)
    }

    private var mainSection: some View {
        VStack(alignment: .leading, spacing: 11) {
            headerSection
            UpdateBannerView(isTurkish: l10n.isTurkish)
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
    }

    private var aboutSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Button {
                    showAbout = false
                } label: {
                    Label(l10n.back, systemImage: "chevron.left")
                        .font(.caption)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)

                Spacer()

                Text(l10n.about)
                    .font(.headline)

                Spacer()
                Color.clear.frame(width: 48, height: 1)
            }

            Divider()

            VStack(spacing: 8) {
                Image(systemName: "sun.horizon.fill")
                    .font(.system(size: 36))
                    .foregroundStyle(.orange)

                Text("Solis")
                    .font(.title3.bold())

                Text(l10n.aboutSubtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 4)

            VStack(spacing: 6) {
                aboutRow(l10n.versionLabel, value: appVersion)
                aboutRow(l10n.authorLabel, value: "Tugay Oktay Okay")
                aboutRow(l10n.licenseLabel, value: "MIT License")
            }
            .padding(10)
            .background(.quaternary.opacity(0.45))
            .clipShape(RoundedRectangle(cornerRadius: 8))

            Text(l10n.shortcutTip)
                .font(.caption2)
                .foregroundStyle(.secondary)

            UpdateCheckButton(isTurkish: l10n.isTurkish)
                .frame(maxWidth: .infinity)

            HStack {
                Button {
                    if let url = URL(string: "https://github.com/tugayoktayokay/solis") {
                        NSWorkspace.shared.open(url)
                    }
                } label: {
                    Label(l10n.openGitHub, systemImage: "arrow.up.right.square")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(.orange)
                .controlSize(.small)
            }
        }
    }

    private func aboutRow(_ label: String, value: String) -> some View {
        HStack {
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .font(.caption.monospacedDigit())
        }
    }

    private var appVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.2.0"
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
                Text("\(l10n.localizedPhase(controller.activeState.phaseLabel)) • \(formatKelvin(controller.activeState.kelvin)) • \(l10n.dimShort) \(Int(controller.activeState.dimming * 100))%")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text("\(controller.connectedDisplays.count) \(l10n.displaysShort)")
                .font(.caption2)
                .padding(.horizontal, 6)
                .padding(.vertical, 3)
                .background(.quaternary)
                .clipShape(Capsule())
        }
    }

    private var modeSection: some View {
        Picker("Mode", selection: $controller.settings.mode) {
            Text(l10n.modeAuto).tag(SolisMode.auto)
            Text(l10n.modeManual).tag(SolisMode.manual)
            Text(l10n.modeOff).tag(SolisMode.off)
        }
        .pickerStyle(.segmented)
        .labelsHidden()
    }

    private var sliderSection: some View {
        VStack(alignment: .leading, spacing: 9) {
            if controller.settings.mode == .auto {
                VStack(alignment: .leading, spacing: 3) {
                    HStack {
                        Text(l10n.daytimeWarmth)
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
                        Text(l10n.nightWarmth)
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
                        Text(l10n.nightDimming)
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
                        Text(l10n.colorTemperature)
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
                        Text(l10n.dimming)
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
            Text(l10n.profiles)
                .font(.caption2)
                .foregroundStyle(.secondary)
            HStack(spacing: 6) {
                presetButton(l10n.presetTrue, kelvin: 6500, dim: 0.0)
                presetButton(l10n.presetCode, kelvin: 4600, dim: 0.04)
                presetButton(l10n.presetSunset, kelvin: 3200, dim: 0.12)
                presetButton(l10n.presetCandle, kelvin: 1900, dim: 0.25)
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
            Text(l10n.perDisplayFilter)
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
            Picker(l10n.engine, selection: $controller.settings.backend) {
                Text(l10n.engineOverlay).tag(RenderBackend.overlay)
                Text(l10n.engineGamma).tag(RenderBackend.gamma)
            }
            .pickerStyle(.menu)
            .font(.caption)

            Picker(l10n.languageLabel, selection: $controller.settings.language) {
                Text(l10n.langSystem).tag(AppLanguage.system)
                Text("Türkçe").tag(AppLanguage.tr)
                Text("English").tag(AppLanguage.en)
            }
            .pickerStyle(.menu)
            .font(.caption)

            Toggle(l10n.autoPauseApps, isOn: $controller.settings.appAwarePauseEnabled)
                .font(.caption)

            if let appName = controller.frontmostAppName,
               controller.settings.appAwarePauseEnabled {
                Button(controller.isFrontmostAppExcluded ? l10n.reenableForApp(appName) : l10n.disableForApp(appName)) {
                    controller.toggleFrontmostAppExclusion()
                }
                .buttonStyle(.link)
                .font(.caption2)
            }

            Toggle(l10n.hideFromScreenshots, isOn: $controller.settings.hideFromScreenshots)
                .font(.caption)

            Toggle(l10n.breakReminder, isOn: $controller.settings.breakReminderEnabled)
                .font(.caption)
        }
    }

    private var footerSection: some View {
        HStack(spacing: 6) {
            if isPaused {
                Button(l10n.resume) {
                    controller.resumeNow()
                }
                .controlSize(.small)
            } else {
                Button(l10n.pause1h) {
                    controller.pauseForOneHour()
                }
                .controlSize(.small)
            }

            Spacer()

            Text(String(format: "%@ %.1f°", l10n.sunLabel, controller.activeState.solarElevation))
                .font(.caption2.monospacedDigit())
                .foregroundStyle(.secondary)

            Spacer()

            Button {
                showAbout = true
            } label: {
                Image(systemName: "info.circle")
            }
            .buttonStyle(.borderless)
            .help(l10n.about)

            Button(l10n.quit) {
                onQuit()
            }
            .controlSize(.small)
        }
    }
}
