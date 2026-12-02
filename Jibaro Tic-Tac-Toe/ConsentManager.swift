import SwiftUI
import UIKit
import UserMessagingPlatform
import AppTrackingTransparency
import GoogleMobileAds

// MARK: - Consent Manager
// Launch sequence: UMP consent info update -> consent form (if required)
// -> ATT prompt (only while the app is active) -> Mobile Ads SDK start.
// No ad request is made before MobileAds.shared.start has been called.

final class ConsentManager: ObservableObject {
    static let shared = ConsentManager()

    /// True once MobileAds.shared.start has been called. Ad views/loaders must wait for this.
    @Published private(set) var isMobileAdsStarted = false
    /// Drives the "Privacy options" button in Settings.
    @Published private(set) var isPrivacyOptionsRequired = false

    private var hasStartedFlow = false
    private var activeObserver: NSObjectProtocol?

    private init() {}

    var canRequestAds: Bool {
        ConsentInformation.shared.canRequestAds
    }

    /// Call when the UI is up. Runs the consent flow once per launch, only while the app is active.
    func startIfNeeded() {
        guard !hasStartedFlow else { return }
        guard UIApplication.shared.applicationState == .active else {
            waitForActive { [weak self] in self?.startIfNeeded() }
            return
        }
        hasStartedFlow = true

        let parameters = RequestParameters()
        ConsentInformation.shared.requestConsentInfoUpdate(with: parameters) { [weak self] error in
            DispatchQueue.main.async {
                guard let self else { return }
                if let error {
                    print("⚠️ UMP: consent info update failed: \(error.localizedDescription)")
                }
                ConsentForm.loadAndPresentIfRequired(from: UIApplication.shared.topViewController()) { [weak self] formError in
                    DispatchQueue.main.async {
                        guard let self else { return }
                        if let formError {
                            print("⚠️ UMP: consent form error: \(formError.localizedDescription)")
                        }
                        self.refreshPrivacyOptionsStatus()
                        self.consentFlowFinished()
                    }
                }
            }
        }
    }

    /// Presents the UMP privacy options form (from Settings).
    func presentPrivacyOptions() {
        ConsentForm.presentPrivacyOptionsForm(from: UIApplication.shared.topViewController()) { [weak self] error in
            DispatchQueue.main.async {
                if let error {
                    print("⚠️ UMP: privacy options form error: \(error.localizedDescription)")
                }
                self?.refreshPrivacyOptionsStatus()
                self?.startMobileAdsIfPossible()
            }
        }
    }

    // MARK: - Private

    private func consentFlowFinished() {
        requestTrackingAuthorizationIfNeeded { [weak self] in
            self?.startMobileAdsIfPossible()
        }
    }

    /// ATT must be requested while the app is active, otherwise iOS silently skips the prompt.
    private func requestTrackingAuthorizationIfNeeded(completion: @escaping () -> Void) {
        guard ATTrackingManager.trackingAuthorizationStatus == .notDetermined else {
            completion()
            return
        }
        guard UIApplication.shared.applicationState == .active else {
            waitForActive { [weak self] in
                self?.requestTrackingAuthorizationIfNeeded(completion: completion)
            }
            return
        }
        ATTrackingManager.requestTrackingAuthorization { status in
            DispatchQueue.main.async {
                print("🔐 ATT status: \(status.rawValue)")
                completion()
            }
        }
    }

    private func refreshPrivacyOptionsStatus() {
        isPrivacyOptionsRequired = ConsentInformation.shared.privacyOptionsRequirementStatus == .required
    }

    private func startMobileAdsIfPossible() {
        guard !isMobileAdsStarted else { return }
        guard canRequestAds else {
            print("🚫 UMP: cannot request ads yet; Mobile Ads SDK not started")
            return
        }
        isMobileAdsStarted = true
        MobileAds.shared.start { _ in
            print("🎯 Google Mobile Ads SDK started")
        }
        AdManager.shared.loadInterstitialAd()
    }

    private func waitForActive(_ action: @escaping () -> Void) {
        guard activeObserver == nil else { return }
        activeObserver = NotificationCenter.default.addObserver(
            forName: UIApplication.didBecomeActiveNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            DispatchQueue.main.async {
                guard let self else { return }
                if let observer = self.activeObserver {
                    NotificationCenter.default.removeObserver(observer)
                    self.activeObserver = nil
                }
                action()
            }
        }
    }
}

// MARK: - Top view controller helper
extension UIApplication {
    func topViewController() -> UIViewController? {
        let scenes = connectedScenes.compactMap { $0 as? UIWindowScene }
        let window = scenes
            .sorted { ($0.activationState == .foregroundActive ? 0 : 1) < ($1.activationState == .foregroundActive ? 0 : 1) }
            .flatMap { $0.windows }
            .first { $0.isKeyWindow } ?? scenes.first?.windows.first
        var top = window?.rootViewController
        while let presented = top?.presentedViewController {
            top = presented
        }
        return top
    }
}

// MARK: - Banner that waits for consent + SDK start
struct ConsentGatedBannerAdView: View {
    let adUnitID: String
    @ObservedObject private var consent = ConsentManager.shared

    var body: some View {
        if consent.isMobileAdsStarted {
            BannerAdView(adUnitID: adUnitID)
        } else {
            Color.clear
        }
    }
}
