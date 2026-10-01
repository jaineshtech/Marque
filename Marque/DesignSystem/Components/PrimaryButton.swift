import SwiftUI

struct PrimaryButton: View {
    let title: String
    var isEnabled: Bool = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(MarqueFont.body(14, weight: .medium))
                .tracking(1.4)
                .textCase(.uppercase)
                .foregroundStyle(isEnabled ? MarqueColor.cardLight : MarqueColor.textMuted)
                .frame(maxWidth: .infinity)
                .frame(height: 52)
                .background(isEnabled ? MarqueColor.accent : Color.clear)
                .clipShape(RoundedRectangle(cornerRadius: MarqueRadius.sm, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: MarqueRadius.sm, style: .continuous)
                        .stroke(isEnabled ? Color.clear : MarqueColor.hairline, lineWidth: 1)
                }
        }
        .disabled(!isEnabled)
        .buttonStyle(.plain)
    }
}

struct SecondaryButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(MarqueFont.body(14, weight: .medium))
                .tracking(1.4)
                .textCase(.uppercase)
                .foregroundStyle(MarqueColor.text)
                .frame(maxWidth: .infinity)
                .frame(height: 52)
                .overlay {
                    RoundedRectangle(cornerRadius: MarqueRadius.sm, style: .continuous)
                        .stroke(MarqueColor.text, lineWidth: 1)
                }
        }
        .buttonStyle(.plain)
    }
}

#Preview("Primary") {
    VStack(spacing: MarqueSpace.x3) {
        PrimaryButton(title: "Allow camera access") {}
        SecondaryButton(title: "Not now") {}
    }
    .padding()
    .background(MarqueColor.background)
}
