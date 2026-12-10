import SwiftUI
import UIKit

struct CameraView: View {
    @State private var viewModel = CameraViewModel()

    var body: some View {
        ZStack {
            MarqueColor.cameraChrome.ignoresSafeArea()

            VStack(spacing: 0) {
                header
                    .padding(.horizontal, 8)
                    .padding(.top, 6)
                    .padding(.bottom, viewModel.usingMockIdentifier ? 10 : 8)

                if !viewModel.usingMockIdentifier {
                    ClassificationModeSwitch(
                        mode: viewModel.classificationMode,
                        onSelect: { viewModel.setClassificationMode($0) }
                    )
                    .padding(.horizontal, 12)
                    .padding(.bottom, 10)
                }

                viewfinder
                    .padding(.horizontal, 12)

                footer
                    .padding(.top, 16)
                    .padding(.bottom, 20)
            }
            .padding(.top, 8)

            if let notice = viewModel.saveNotice {
                VStack {
                    Spacer()
                    Text(notice)
                        .font(MarqueFont.label(11))
                        .tracking(1.2)
                        .textCase(.uppercase)
                        .foregroundStyle(MarqueColor.text)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(MarqueColor.cardLight)
                        .clipShape(RoundedRectangle(cornerRadius: MarqueRadius.sm, style: .continuous))
                        .padding(.bottom, 100)
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .onAppear { viewModel.onAppear() }
        .onDisappear { viewModel.onDisappear() }
        .sheet(isPresented: Binding(
            get: { viewModel.showResultSheet },
            set: { if !$0 { viewModel.dismissResultSheet() } }
        )) {
            if let result = viewModel.currentResult {
                ResultSheetView(
                    result: result,
                    thumbnail: viewModel.frameThumbnail,
                    onSelectAlternate: { viewModel.selectAlternate($0) },
                    onSave: { viewModel.saveToGarageTapped() },
                    onInfo: { viewModel.showInfoAlert = true }
                )
                .presentationDetents([.large])
                .presentationDragIndicator(.hidden)
                .presentationBackground(MarqueColor.background)
            }
        }
        .alert(identificationInfo.title, isPresented: $viewModel.showInfoAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(identificationInfo.message)
        }
        .animation(.easeOut(duration: 0.25), value: viewModel.saveNotice)
    }

    private var header: some View {
        HStack {
            Text("Marque")
                .font(MarqueFont.label(13))
                .tracking(3.2)
                .textCase(.uppercase)
                .foregroundStyle(MarqueColor.cardLight)
            Spacer()
            if viewModel.usingMockIdentifier {
                OfflineBadge()
            }
        }
    }

    private var viewfinder: some View {
        ZStack {
            CameraPreview(
                session: viewModel.camera.session,
                isPlaceholder: viewModel.camera.isSimulatorPlaceholder
            )
            .clipShape(RoundedRectangle(cornerRadius: MarqueRadius.lg, style: .continuous))

            if viewModel.permissionDenied {
                permissionDeniedOverlay
            } else {
                overlayContent
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipShape(RoundedRectangle(cornerRadius: MarqueRadius.lg, style: .continuous))
    }

    @ViewBuilder
    private var overlayContent: some View {
        switch viewModel.overlayState {
        case .looking(let box):
            lookingOverlay(box: box)
        case .locked(let result, let box):
            lockedOverlay(result, box: box)
        }
    }

    private func lookingOverlay(box: CGRect?) -> some View {
        ZStack {
            PositionedReticle(box: box, style: .looking)

            VStack {
                HStack {
                    StatusPill(text: lookingStatus, pulsing: viewModel.classificationHold == nil)
                    Spacer()
                }
                .padding(14)
                Spacer()
                CoachingBanner(text: lookingCoaching)
                    .padding(.horizontal, 24)
                    .padding(.bottom, 22)
            }
        }
    }

    private func lockedOverlay(_ result: IdentificationResult, box: CGRect) -> some View {
        let isWeak = result.confidence.isWeakOrUnknown

        return ZStack {
            PositionedReticle(box: box, style: isWeak ? .bestGuess : .certain)

            VStack {
                HStack {
                    StatusPill(
                        text: statusText(for: result.confidence),
                        color: isWeak ? MarqueColor.brass : Color.white,
                        pulsing: isWeak
                    )
                    Spacer()
                }
                .padding(14)

                Spacer()

                GeometryReader { geo in
                    let reticle = PositionedReticle.swiftUIRect(fromVision: box, in: geo.size)
                    VStack(alignment: .leading, spacing: 0) {
                        Rectangle()
                            .fill(Color.white.opacity(0.7))
                            .frame(width: 1, height: 18)
                            .padding(.leading, 22)

                        LiveResultCard(result: result) {
                            viewModel.openResultSheet()
                        }
                    }
                    .padding(.horizontal, 16)
                    .position(
                        x: geo.size.width / 2,
                        y: min(reticle.maxY + 70, geo.size.height - 90)
                    )
                }

                if isWeak, let hint = result.coachingHint {
                    CoachingBanner(text: hint, systemImage: "info.circle")
                        .padding(.horizontal, 24)
                        .padding(.bottom, 22)
                } else {
                    CoachingBanner(
                        text: "Tap the label for the full detail",
                        systemImage: "checkmark"
                    )
                    .padding(.horizontal, 24)
                    .padding(.bottom, 22)
                }
            }
        }
    }

    private func statusText(for confidence: Confidence) -> String {
        switch confidence {
        case .certain, .prettySure:
            return "Car locked"
        case .bestGuess:
            return "Partial view"
        case .unknown:
            return "Unrecognized"
        }
    }

    private var permissionDeniedOverlay: some View {
        VStack(spacing: MarqueSpace.x4) {
            Image(systemName: "camera.fill")
                .font(.system(size: 28))
                .foregroundStyle(MarqueColor.cardLight.opacity(0.7))
            Text("Camera access is off")
                .font(MarqueFont.bodySemibold)
                .foregroundStyle(MarqueColor.cardLight)
            Text("Enable it in Settings to identify cars.")
                .font(MarqueFont.bodyMedium)
                .foregroundStyle(MarqueColor.cardLight.opacity(0.7))
                .multilineTextAlignment(.center)
            Button("Open Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
            .font(MarqueFont.body(14, weight: .medium))
            .tracking(1.2)
            .textCase(.uppercase)
            .foregroundStyle(MarqueColor.cardLight)
        }
        .padding(32)
    }

    private var lookingStatus: String {
        switch viewModel.classificationHold {
        case .none:
            "Looking for a car…"
        case .resolvingNetwork:
            "Checking connection…"
        case .offline:
            "Waiting for a connection"
        case .cloudFailed:
            "Online request failed"
        case .noCredentials:
            "No API key for online"
        }
    }

    private var lookingCoaching: String {
        switch viewModel.classificationHold {
        case .none:
            "Get the whole car in frame. It reads shape first, badge second."
        case .resolvingNetwork:
            "The box is locked. Naming waits until the connection is known."
        case .offline:
            "Online only needs a connection. Switch to On device or Hybrid to name it here."
        case .cloudFailed:
            "The request failed. Marque tries again in a few seconds, with no on-device fallback."
        case .noCredentials:
            "Add a key in Secrets.plist, or switch to On device."
        }
    }

    private var identificationInfo: (title: String, message: String) {
        let provider = viewModel.cloudProviderName
        switch viewModel.classificationMode {
        case .onDevice:
            return (
                "On this phone",
                "This mode matches cars entirely on device. Photos never leave the phone."
            )
        case .online:
            if let provider {
                return (
                    "Online only",
                    "The cropped car is sent to \(provider). A failed or offline request does not fall back to the on-device catalogue."
                )
            }
            return (
                "Online only",
                "This mode needs an API key in Secrets.plist. Until then, a framed car is not named."
            )
        case .hybrid:
            if let provider {
                return (
                    "Hybrid",
                    "When connected, the crop goes to \(provider). If that fails or the phone is offline, the on-device catalogue answers."
                )
            }
            return (
                "Hybrid",
                "No API key is set, so this mode uses the on-device catalogue."
            )
        }
    }

    private var footer: some View {
        Group {
            switch viewModel.overlayState {
            case .looking:
                if viewModel.usingMockIdentifier {
                    Label("Demo mode · mock identifier", systemImage: "cpu")
                } else {
                    Label(modeFooter, systemImage: modeFooterIcon)
                }
            case .locked(let result, _) where result.confidence == .unknown:
                Text(result.source == .onDevice
                     ? "Car found · model not in catalogue"
                     : "Car found · model still unclear")
            case .locked(let result, _) where result.confidence == .bestGuess:
                Text("Two candidates still live")
            case .locked(let result, _):
                switch result.source {
                case .onDevice:
                    Label(onDeviceLockFooter, systemImage: "cpu")
                case .online(let provider):
                    Label("Identified online with \(provider)", systemImage: "wifi")
                }
            }
        }
        .font(MarqueFont.label(11))
        .tracking(0.8)
        .textCase(.uppercase)
        .foregroundStyle(Color.white.opacity(0.45))
        .labelStyle(.titleAndIcon)
        .symbolRenderingMode(.hierarchical)
    }

    private var onDeviceLockFooter: String {
        switch viewModel.classificationMode {
        case .onDevice:
            "Matched on device, entirely offline"
        case .hybrid:
            "Hybrid used the on-device catalogue"
        case .online:
            "Matched on device"
        }
    }

    private var modeFooter: String {
        switch viewModel.classificationMode {
        case .onDevice:
            "On device · 196 models on this phone"
        case .online:
            if let provider = viewModel.cloudProviderName {
                "Online only · \(provider), no on-device fallback"
            } else {
                "Online only · no API key"
            }
        case .hybrid:
            if let provider = viewModel.cloudProviderName {
                "Hybrid · \(provider) first, then this phone"
            } else {
                "Hybrid · on device until a key is added"
            }
        }
    }

    private var modeFooterIcon: String {
        switch viewModel.classificationMode {
        case .onDevice: "cpu"
        case .online: "wifi"
        case .hybrid: "arrow.triangle.branch"
        }
    }
}

private struct ClassificationModeSwitch: View {
    let mode: ClassificationMode
    var onSelect: (ClassificationMode) -> Void

    var body: some View {
        HStack(spacing: 0) {
            ForEach(ClassificationMode.allCases) { item in
                Button {
                    onSelect(item)
                } label: {
                    Text(item.title)
                        .font(MarqueFont.label(11))
                        .tracking(1.1)
                        .textCase(.uppercase)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .foregroundStyle(item == mode ? MarqueColor.cameraChrome : Color.white.opacity(0.55))
                        .background(item == mode ? Color.white : Color.clear)
                }
                .buttonStyle(.plain)
            }
        }
        .background(Color.white.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: MarqueRadius.sm, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: MarqueRadius.sm, style: .continuous)
                .stroke(Color.white.opacity(0.28), lineWidth: 1)
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Classification mode")
    }
}

#Preview {
    CameraView()
}
