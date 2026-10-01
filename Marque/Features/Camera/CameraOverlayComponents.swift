import SwiftUI

struct LiveResultCard: View {
    let result: IdentificationResult
    var onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .center, spacing: MarqueSpace.x3) {
                    Rectangle()
                        .fill(confidenceMark)
                        .frame(width: 2, height: 36)

                    VStack(alignment: .leading, spacing: 4) {
                        Text(result.displayName)
                            .font(MarqueFont.heading(18))
                            .tracking(-0.3)
                            .foregroundStyle(MarqueColor.text)
                            .multilineTextAlignment(.leading)

                        HStack(spacing: 8) {
                            Text(result.confidence.label)
                                .font(MarqueFont.label(10))
                                .tracking(1.2)
                                .textCase(.uppercase)
                                .foregroundStyle(confidenceMark)
                            if let detail = result.generationDetail {
                                Text(detail)
                                    .font(MarqueFont.body(13))
                                    .foregroundStyle(MarqueColor.textMuted)
                                    .lineLimit(1)
                            }
                        }
                    }

                    Spacer(minLength: 0)

                    Image(systemName: "arrow.right")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(MarqueColor.text)
                }

                if result.confidence == .bestGuess || result.confidence == .unknown, !result.runnersUp.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(result.confidence == .unknown ? "Closest in catalogue" : "Could also be")
                            .font(MarqueFont.label(10))
                            .tracking(1.2)
                            .textCase(.uppercase)
                            .foregroundStyle(MarqueColor.textMuted)
                        Text(result.runnersUp.map(\.name).joined(separator: "  ·  "))
                            .font(MarqueFont.body(13))
                            .foregroundStyle(MarqueColor.text)
                            .multilineTextAlignment(.leading)
                    }
                    .padding(.top, 12)
                    .padding(.leading, 10)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(MarqueColor.cardLight)
            .clipShape(RoundedRectangle(cornerRadius: MarqueRadius.sm, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var confidenceMark: Color {
        result.confidence.isStrong ? MarqueColor.text : MarqueColor.brass
    }
}

struct StatusPill: View {
    let text: String
    var color: Color = .white
    var pulsing: Bool = false

    @State private var pulse = false

    var body: some View {
        HStack(spacing: 8) {
            Rectangle()
                .fill(color)
                .frame(width: 6, height: 6)
                .opacity(pulsing ? (pulse ? 1 : 0.35) : 1)
            Text(text)
                .font(MarqueFont.label(11))
                .tracking(1.3)
                .textCase(.uppercase)
                .foregroundStyle(MarqueColor.cardLight)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(Color.black.opacity(0.45))
        .clipShape(RoundedRectangle(cornerRadius: MarqueRadius.sm, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: MarqueRadius.sm, style: .continuous)
                .stroke(Color.white.opacity(0.28), lineWidth: 1)
        }
        .onAppear {
            guard pulsing else { return }
            withAnimation(.easeInOut(duration: 1.3).repeatForever(autoreverses: true)) {
                pulse = true
            }
        }
    }
}

struct OfflineBadge: View {
    var body: some View {
        HStack(spacing: 8) {
            Rectangle()
                .fill(Color.white)
                .frame(width: 6, height: 6)
            Text("Offline")
                .font(MarqueFont.label(11))
                .tracking(1.4)
                .textCase(.uppercase)
        }
        .foregroundStyle(MarqueColor.cardLight)
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .overlay {
            RoundedRectangle(cornerRadius: MarqueRadius.sm, style: .continuous)
                .stroke(Color.white.opacity(0.35), lineWidth: 1)
        }
    }
}

struct CoachingBanner: View {
    let text: String
    var systemImage: String? = nil

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            Rectangle()
                .fill(MarqueColor.brass)
                .frame(width: 1)

            if let systemImage {
                Image(systemName: systemImage)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(MarqueColor.cardLight.opacity(0.9))
                    .padding(.top, 1)
            }
            Text(text)
                .font(MarqueFont.body(13))
                .foregroundStyle(MarqueColor.cardLight.opacity(0.92))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.black.opacity(0.55))
        .clipShape(RoundedRectangle(cornerRadius: MarqueRadius.sm, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: MarqueRadius.sm, style: .continuous)
                .stroke(Color.white.opacity(0.16), lineWidth: 1)
        }
    }
}
