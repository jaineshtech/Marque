import AVFoundation
import CoreGraphics
import Observation
import UIKit

@Observable
@MainActor
final class CameraViewModel {
    enum OverlayState: Equatable {
        case looking(box: CGRect?)
        case locked(IdentificationResult, box: CGRect)
    }

    private(set) var overlayState: OverlayState = .looking(box: nil)
    private(set) var permissionDenied = false
    private(set) var usingMockIdentifier = false
    let onlineIdentificationEnabled: Bool
    var showResultSheet = false
    var showInfoAlert = false
    var saveNotice: String?

    let camera = CameraSession()
    private let identifier: any CarIdentifier
    private var identifyTask: Task<Void, Never>?

    var currentResult: IdentificationResult? {
        if case .locked(let result, _) = overlayState { return result }
        return nil
    }

    var activeBox: CGRect? {
        switch overlayState {
        case .looking(let box):
            return box
        case .locked(_, let box):
            return box
        }
    }

    var frameThumbnail: UIImage? {
        camera.latestImage
    }

    init(identifier: (any CarIdentifier)? = nil) {
        onlineIdentificationEnabled = CloudCarCredentials.load() != nil
        if let identifier {
            self.identifier = identifier
            usingMockIdentifier = identifier is MockCarIdentifier
        } else {
            #if targetEnvironment(simulator)
            self.identifier = MockCarIdentifier()
            usingMockIdentifier = true
            #else
            if VisionCarIdentifier.isAvailable,
               let vision = try? VisionCarIdentifier() {
                self.identifier = vision
                usingMockIdentifier = false
            } else {
                self.identifier = MockCarIdentifier()
                usingMockIdentifier = true
            }
            #endif
        }
    }

    func onAppear() {
        Task {
            let allowed = await CameraSession.checkAuthorization()
            if !allowed {
                #if targetEnvironment(simulator)
                permissionDenied = false
                camera.start()
                startIdentifyLoop()
                #else
                permissionDenied = true
                #endif
                return
            }
            permissionDenied = false
            camera.start()
            startIdentifyLoop()
        }
    }

    func onDisappear() {
        identifyTask?.cancel()
        identifyTask = nil
        camera.stop()
    }

    func openResultSheet() {
        guard currentResult != nil else { return }
        showResultSheet = true
    }

    func dismissResultSheet() {
        showResultSheet = false
        Task {
            await restartScan()
        }
    }

    func selectAlternate(_ alternate: AlternateCandidate) {
        guard case .locked(var result, let box) = overlayState else { return }
        result.displayName = alternate.name
        result.confidence = .prettySure
        result.verdict = "Pretty sure — you corrected the match"
        if let hint = alternate.hint {
            result.bodyStyle = hint
        }
        result.runnersUp.removeAll { $0.name == alternate.name }
        overlayState = .locked(result, box: box)
    }

    func saveToGarageTapped() {
        saveNotice = "Garage saves arrive in the next update"
        Task {
            try? await Task.sleep(for: .seconds(2))
            if saveNotice != nil {
                saveNotice = nil
            }
        }
    }

    private func startIdentifyLoop() {
        identifyTask?.cancel()
        identifyTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { return }
                await self.tickIdentify()
                try? await Task.sleep(for: .milliseconds(150))
            }
        }
    }

    private func tickIdentify() async {
        guard !showResultSheet else { return }
        if case .locked = overlayState { return }

        let buffer = camera.latestPixelBuffer ?? CameraSession.makeDummyPixelBuffer()
        let step = await identifier.process(frame: buffer)
        switch step {
        case .scanning(let box):
            overlayState = .looking(box: box)
        case .identified(let result, let box):
            overlayState = .locked(result, box: box)
        }
    }

    private func restartScan() async {
        await identifier.reset()
        overlayState = .looking(box: nil)
    }
}
