import SwiftUI

/// Square status label used on the camera overlay.
struct GlassPill: View {
    let text: String
    var icon: String? = nil

    var body: some View {
        HStack(spacing: MarqueSpace.x2) {
            if let icon {
                Image(systemName: icon)
                    .font(.system(size: 11, weight: .medium))
            }
            Text(text)
                .font(MarqueFont.label(11))
                .tracking(1.2)
                .textCase(.uppercase)
        }
        .foregroundStyle(MarqueColor.cardLight.opacity(0.92))
        .padding(.horizontal, MarqueSpace.x3)
        .padding(.vertical, MarqueSpace.x2)
        .background(Color.black.opacity(0.45))
        .clipShape(RoundedRectangle(cornerRadius: MarqueRadius.sm, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: MarqueRadius.sm, style: .continuous)
                .stroke(Color.white.opacity(0.28), lineWidth: 1)
        }
    }
}

struct SheetDragHandle: View {
    var body: some View {
        Rectangle()
            .fill(MarqueColor.hairline)
            .frame(width: 36, height: 1)
            .padding(.top, MarqueSpace.x4)
            .padding(.bottom, MarqueSpace.x2)
    }
}

#Preview {
    ZStack {
        MarqueColor.cameraChrome.ignoresSafeArea()
        VStack(spacing: MarqueSpace.x3) {
            GlassPill(text: "Looking for a car…")
            GlassPill(text: "Offline · on device", icon: "antenna.radiowaves.left.and.right.slash")
            SheetDragHandle()
        }
    }
}
