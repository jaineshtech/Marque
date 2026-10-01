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
                    .padding(.bottom, 10)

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
        .alert("On this phone", isPresented: $viewModel.showInfoAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Marque matches cars entirely offline. Photos never leave this device.")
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
            OfflineBadge()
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
                    StatusPill(text: "Looking for a car…", pulsing: true)
                    Spacer()
                }
                .padding(14)
                Spacer()
                CoachingBanner(text: "Get the whole car in frame. It reads shape first, badge second.")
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

    private var footer: some View {
        Group {
            switch viewModel.overlayState {
            case .looking:
                if viewModel.usingMockIdentifier {
                    Label("Demo mode · mock identifier", systemImage: "cpu")
                } else if viewModel.onlineIdentificationEnabled {
                    Label("Online identification when connected", systemImage: "wifi")
                } else {
                    Label("196 models recognised on this phone", systemImage: "cpu")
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
                    Label("Matched on device, entirely offline", systemImage: "cpu")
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
}

#Preview {
    CameraView()
}
