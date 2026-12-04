import Foundation
import SolisCore

struct L10n {
    let isTurkish: Bool

    init(language: AppLanguage) {
        switch language {
        case .tr:
            self.isTurkish = true
        case .en:
            self.isTurkish = false
        case .system:
            let preferred = Locale.preferredLanguages.first?.lowercased() ?? "en"
            self.isTurkish = preferred.hasPrefix("tr")
        }
    }

    var modeAuto: String { isTurkish ? "Otomatik" : "Auto" }
    var modeManual: String { isTurkish ? "Manuel" : "Manual" }
    var modeOff: String { isTurkish ? "Kapalı" : "Off" }

    var daytimeWarmth: String { isTurkish ? "Gündüz Sıcaklığı" : "Daytime Warmth" }
    var nightWarmth: String { isTurkish ? "Gece Sıcaklığı" : "Night Warmth" }
    var nightDimming: String { isTurkish ? "Gece Karartma" : "Night Dimming" }
    var colorTemperature: String { isTurkish ? "Renk Sıcaklığı" : "Color Temperature" }
    var dimming: String { isTurkish ? "Karartma" : "Dimming" }
    var dimShort: String { isTurkish ? "Karartma" : "Dim" }

    var profiles: String { isTurkish ? "Profiller" : "Profiles" }
    var presetTrue: String { isTurkish ? "Doğal" : "True" }
    var presetCode: String { isTurkish ? "Kod" : "Code" }
    var presetSunset: String { isTurkish ? "Gün Batımı" : "Sunset" }
    var presetCandle: String { isTurkish ? "Mum" : "Candle" }

    var perDisplayFilter: String { isTurkish ? "Ekran Bazlı Filtre" : "Per-Display Filter" }
    var displaysShort: String { isTurkish ? "ekran" : "disp" }

    var engine: String { isTurkish ? "Motor" : "Engine" }
    var engineOverlay: String { isTurkish ? "Overlay (DisplayLink)" : "Overlay (DisplayLink)" }
    var engineGamma: String { isTurkish ? "Donanım Gamma" : "Hardware Gamma" }

    var languageLabel: String { isTurkish ? "Dil" : "Language" }
    var langSystem: String { isTurkish ? "Sistem" : "System" }

    var autoPauseApps: String { isTurkish ? "Tasarım/fotoğraf uygulamalarında duraklat" : "Auto-pause in design/photo apps" }
    var hideFromScreenshots: String { isTurkish ? "Ekran görüntüsünden gizle" : "Hide tint from screenshots" }
    var breakReminder: String { isTurkish ? "20-20-20 göz molası hatırlatıcısı" : "20-20-20 eye break reminder" }
    var launchAtLogin: String { isTurkish ? "Başlangıçta çalıştır" : "Launch at login" }
    var launchAtLoginMoveError: String {
        isTurkish
            ? "Girişte başlatma için Solis'i /Applications içine taşıyın."
            : "Move Solis to /Applications to enable Launch at Login."
    }
    var launchAtLoginApprovalNeeded: String {
        isTurkish
            ? "Sistem Ayarları → Genel → Giriş Öğeleri'nden Solis'e izin verin."
            : "Allow Solis in System Settings → General → Login Items."
    }
    var openLoginItems: String { isTurkish ? "Giriş Öğelerini Aç" : "Open Login Items" }

    func disableForApp(_ name: String) -> String {
        isTurkish ? "\(name) için kapat" : "Disable for \(name)"
    }

    func reenableForApp(_ name: String) -> String {
        isTurkish ? "\(name) için tekrar aç" : "Re-enable in \(name)"
    }

    var pause1h: String { isTurkish ? "1s Duraklat" : "Pause 1h" }
    var resume: String { isTurkish ? "Devam Et" : "Resume" }
    var sunLabel: String { isTurkish ? "Güneş" : "Sun" }
    var about: String { isTurkish ? "Hakkında" : "About" }
    var back: String { isTurkish ? "Geri" : "Back" }
    var quit: String { isTurkish ? "Çıkış" : "Quit" }

    var aboutSubtitle: String {
        isTurkish
            ? "DisplayLink ve Apple Silicon uyumlu, ultra hafif açık kaynak göz koruma ve mavi ışık filtresi."
            : "Ultra-lightweight open-source eye-care & blue-light filter for DisplayLink and Apple Silicon."
    }
    var versionLabel: String { isTurkish ? "Sürüm" : "Version" }
    var authorLabel: String { isTurkish ? "Geliştirici" : "Author" }
    var licenseLabel: String { isTurkish ? "Lisans" : "License" }
    var openGitHub: String { isTurkish ? "GitHub Deposunu Aç" : "Open on GitHub" }
    var shortcutTip: String {
        isTurkish
            ? "İpucu: Menü çubuğu ikonuna sağ tıklayarak anında duraklatıp devam ettirebilirsiniz."
            : "Tip: Right-click the menu bar icon to quickly pause or resume."
    }

    var breakTitle: String {
        isTurkish ? "Solis — 20-20-20 Göz Molası" : "Solis — 20-20-20 Eye Break"
    }
    var breakBody: String {
        isTurkish
            ? "Gözlerinizi dinlendirmek için 20 saniye boyunca 6 metre uzağa bakın."
            : "Look at something 20 feet (6m) away for 20 seconds to relax your eyes."
    }

    func localizedPhase(_ raw: String) -> String {
        guard isTurkish else { return raw }
        switch raw {
        case "Daytime": return "Gündüz"
        case "Twilight": return "Alacakaranlık"
        case "Night": return "Gece"
        case "Manual": return "Manuel"
        case "Off": return "Kapalı"
        case "Paused": return "Duraklatıldı"
        case "Color-True App": return "Gerçek Renk"
        case "Preview": return "Önizleme"
        default: return raw
        }
    }
}
