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
        VStack(spacing: 0) {
            if showAbout {
                ScrollView {
                    aboutSection
                        .padding(14)
                }
            } else {
                headerSection
                    .padding(.horizontal, 14)
                    .padding(.top, 12)
                    .padding(.bottom, 10)
                UpdateBannerView(isTurkish: l10n.isTurkish)
                Divider()
                ScrollView {
                    VStack(alignment: .leading, spacing: 11) {
                        modeSection
                        sliderSection
                        presetSection
                        if controller.connectedDisplays.count > 1 {
                            Divider()
                            displayToggleSection
                        }
                        Divider()
                        optionsSection
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 11)
                }
                Divider()
                footerSection
                    .padding(.horizontal, 14)
                    .padding(.vertical, 9)
            }
        }
        .frame(width: 356)
        .frame(minHeight: 400, maxHeight: 560)
        .background(.thickMaterial)
        .scrollIndicators(.hidden)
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
        HStack(spacing: 8) {
            Image(systemName: "sun.horizon.fill")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 24, height: 24)
                .background(Color.orange.gradient, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
            VStack(alignment: .leading, spacing: 1) {
                Text("Solis")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.primary)
                Text("\(l10n.localizedPhase(controller.activeState.phaseLabel)) • \(formatKelvin(controller.activeState.kelvin)) • \(l10n.dimShort) \(Int(controller.activeState.dimming * 100))%")
                    .font(.system(size: 10.5))
                    .foregroundStyle(.primary.opacity(0.7))
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
            }
            Spacer(minLength: 4)
            Text("\(controller.connectedDisplays.count) \(l10n.displaysShort)")
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(.primary.opacity(0.88))
                .padding(.horizontal, 7)
                .padding(.vertical, 3)
                .background(Color.primary.opacity(0.10), in: Capsule())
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
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundStyle(.primary.opacity(0.7))
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 4), spacing: 6) {
                presetButton(l10n.presetTrue, kelvin: 6500, dim: 0.0)
                presetButton(l10n.presetCode, kelvin: 4600, dim: 0.04)
                presetButton(l10n.presetSunset, kelvin: 3200, dim: 0.12)
                presetButton(l10n.presetCandle, kelvin: 1900, dim: 0.25)
            }
        }
    }

    private func presetButton(_ title: String, kelvin: Double, dim: Double) -> some View {
        let isActive = controller.settings.mode == .manual
            && abs(controller.settings.manualKelvin - kelvin) < 120
            && abs(controller.settings.manualDimming - dim) < 0.03
        return Button {
            controller.applyPreset(kelvin: kelvin, dimming: dim)
        } label: {
            Text(title)
                .font(.system(size: 11, weight: isActive ? .semibold : .medium))
                .lineLimit(1)
                .minimumScaleFactor(0.78)
                .foregroundStyle(isActive ? Color.white : Color.primary.opacity(0.9))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
                .padding(.horizontal, 4)
                .background(isActive ? AnyShapeStyle(Color.orange.gradient) : AnyShapeStyle(Color.primary.opacity(0.09)))
                .overlay(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .strokeBorder(isActive ? Color.white.opacity(0.2) : Color.primary.opacity(0.13), lineWidth: 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var displayToggleSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(l10n.perDisplayFilter)
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundStyle(.primary.opacity(0.7))
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 135), spacing: 6)], spacing: 6) {
                ForEach(controller.connectedDisplays) { disp in
                    let enabled = controller.isDisplayEnabled(disp.id)
                    Button {
                        controller.toggleDisplay(disp.id)
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: enabled ? "display" : "eye.slash")
                                .font(.system(size: 10.5, weight: .semibold))
                            Text(disp.name)
                                .font(.system(size: 11, weight: .medium))
                                .lineLimit(1)
                                .truncationMode(.tail)
                        }
                        .foregroundStyle(enabled ? Color.white : Color.primary.opacity(0.75))
                        .frame(maxWidth: .infinity)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 6)
                        .background(enabled ? AnyShapeStyle(Color.orange.gradient) : AnyShapeStyle(Color.primary.opacity(0.08)))
                        .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var optionsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(l10n.engine)
                    .font(.system(size: 11.5))
                    .foregroundStyle(.primary.opacity(0.85))
                Spacer()
                Picker("", selection: $controller.settings.backend) {
                    Text(l10n.engineOverlay).tag(RenderBackend.overlay)
                    Text(l10n.engineGamma).tag(RenderBackend.gamma)
                }
                .labelsHidden()
                .pickerStyle(.menu)
                .controlSize(.small)
                .frame(maxWidth: 190)
            }

            HStack {
                Text(l10n.languageLabel)
                    .font(.system(size: 11.5))
                    .foregroundStyle(.primary.opacity(0.85))
                Spacer()
                Picker("", selection: $controller.settings.language) {
                    Text(l10n.langSystem).tag(AppLanguage.system)
                    Text("Türkçe").tag(AppLanguage.tr)
                    Text("English").tag(AppLanguage.en)
                }
                .labelsHidden()
                .pickerStyle(.menu)
                .controlSize(.small)
                .frame(maxWidth: 130)
            }

            Toggle(l10n.autoPauseApps, isOn: $controller.settings.appAwarePauseEnabled)
                .font(.system(size: 11.5))

            if let appName = controller.frontmostAppName,
               controller.settings.appAwarePauseEnabled {
                Button {
                    controller.toggleFrontmostAppExclusion()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: controller.isFrontmostAppExcluded ? "checkmark.circle.fill" : "pause.circle")
                            .font(.system(size: 10.5))
                        Text(controller.isFrontmostAppExcluded ? l10n.reenableForApp(appName) : l10n.disableForApp(appName))
                            .font(.system(size: 10.5, weight: .semibold))
                            .lineLimit(1)
                            .truncationMode(.tail)
                    }
                    .foregroundStyle(.primary)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(Color.orange.opacity(0.22), in: Capsule())
                }
                .buttonStyle(.plain)
            }

            Toggle(l10n.hideFromScreenshots, isOn: $controller.settings.hideFromScreenshots)
                .font(.system(size: 11.5))

            Toggle(l10n.breakReminder, isOn: $controller.settings.breakReminderEnabled)
                .font(.system(size: 11.5))

            Toggle(
                l10n.launchAtLogin,
                isOn: Binding(
                    get: { controller.launchAtLogin },
                    set: { controller.setLaunchAtLogin($0) }
                )
            )
            .font(.system(size: 11.5))

            if let loginError = controller.launchAtLoginError {
                VStack(alignment: .leading, spacing: 4) {
                    Text(loginError)
                        .font(.system(size: 10.5))
                        .foregroundStyle(.orange)
                        .fixedSize(horizontal: false, vertical: true)
                    if controller.launchAtLoginRequiresApproval {
                        Button(l10n.openLoginItems) {
                            controller.openLoginItemsSettings()
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.mini)
                    }
                }
            }
        }
    }

    private var footerSection: some View {
        HStack(spacing: 8) {
            Button {
                if isPaused {
                    controller.resumeNow()
                } else {
                    controller.pauseForOneHour()
                }
            } label: {
                Text(isPaused ? l10n.resume : l10n.pause1h)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(isPaused ? Color.white : Color.primary.opacity(0.9))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4.5)
                    .background(isPaused ? AnyShapeStyle(Color.orange.gradient) : AnyShapeStyle(Color.primary.opacity(0.10)))
                    .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
            }
            .buttonStyle(.plain)

            Spacer()

            Text(String(format: "%@ %.1f°", l10n.sunLabel, controller.activeState.solarElevation))
                .font(.system(size: 10.5, design: .monospaced))
                .foregroundStyle(.primary.opacity(0.68))

            Spacer()

            Button {
                showAbout = true
            } label: {
                Image(systemName: "info.circle")
                    .font(.system(size: 13))
                    .foregroundStyle(.primary.opacity(0.78))
            }
            .buttonStyle(.plain)
            .help(l10n.about)

            Button {
                onQuit()
            } label: {
                Text(l10n.quit)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.primary.opacity(0.85))
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4.5)
                    .background(Color.primary.opacity(0.09), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
            }
            .buttonStyle(.plain)
        }
    }
}
