import AVFoundation
import SwiftUI

struct OnboardingView: View {
    var onContinue: () -> Void

    @State private var isRequesting = false

    private let steps: [(number: String, text: String)] = [
        ("01", "Aim at the car — badge and grille help most"),
        ("02", "It reads the shape in about a second"),
        ("03", "Keep what you find in your garage"),
    ]

    var body: some View {
        ZStack {
            MarqueColor.background.ignoresSafeArea()

            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Marque")
                            .font(MarqueFont.label(12))
                            .tracking(3.2)
                            .textCase(.uppercase)
                            .foregroundStyle(MarqueColor.text)

                        Rectangle()
                            .fill(MarqueColor.brass)
                            .frame(width: 28, height: 1)
                    }

                    Text("Point.\nKnow.")
                        .font(MarqueFont.display(52))
                        .tracking(-1.1)
                        .foregroundStyle(MarqueColor.text)
                        .lineSpacing(0)

                    Text("Identify a car's make, model and generation from the camera. No account, no upload, no signal needed.")
                        .font(MarqueFont.body(16))
                        .foregroundStyle(MarqueColor.textMuted)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: 300, alignment: .leading)
                }
                .padding(.top, 28)

                VStack(alignment: .leading, spacing: 0) {
                    ForEach(steps, id: \.number) { step in
                        HStack(alignment: .firstTextBaseline, spacing: 16) {
                            Text(step.number)
                                .font(MarqueFont.label(12))
                                .tracking(1.1)
                                .foregroundStyle(MarqueColor.brass)
                                .frame(width: 28, alignment: .leading)
                            Text(step.text)
                                .font(MarqueFont.body(15))
                                .foregroundStyle(MarqueColor.text)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(.vertical, 16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .overlay(alignment: .bottom) {
                            Rectangle()
                                .fill(MarqueColor.hairline)
                                .frame(height: 1)
                        }
                    }
                }
                .padding(.top, 36)
                .overlay(alignment: .top) {
                    Rectangle()
                        .fill(MarqueColor.hairline)
                        .frame(height: 1)
                }

                Spacer(minLength: MarqueSpace.x6)

                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("On device · 46 MB")
                            .font(MarqueFont.label(11))
                            .tracking(1.3)
                            .textCase(.uppercase)
                            .foregroundStyle(MarqueColor.text)
                        Text("The model is already on this phone. Photos never leave it.")
                            .font(MarqueFont.body(13))
                            .foregroundStyle(MarqueColor.textMuted)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.top, 16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .overlay(alignment: .top) {
                        Rectangle()
                            .fill(MarqueColor.hairline)
                            .frame(height: 1)
                    }

                    PrimaryButton(
                        title: isRequesting ? "Checking…" : "Allow camera access",
                        isEnabled: !isRequesting
                    ) {
                        requestCamera()
                    }

                    Text("Used only while you are scanning")
                        .font(MarqueFont.label(11))
                        .tracking(0.6)
                        .foregroundStyle(MarqueColor.textMuted)
                        .frame(maxWidth: .infinity)
                }
            }
            .padding(.horizontal, 28)
            .padding(.bottom, 36)
        }
    }

    private func requestCamera() {
        isRequesting = true
        Task {
            _ = await CameraSession.checkAuthorization()
            isRequesting = false
            onContinue()
        }
    }
}

#Preview {
    OnboardingView(onContinue: {})
}
