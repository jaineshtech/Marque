import SwiftUI

struct ReticleView: View {
    enum Style {
        case looking
        case certain
        case bestGuess
    }

    var style: Style

    var body: some View {
        switch style {
        case .looking:
            LookingReticle()
        case .certain:
            RoundedRectangle(cornerRadius: MarqueRadius.sm, style: .continuous)
                .stroke(Color.white.opacity(0.9), lineWidth: 1.5)
        case .bestGuess:
            RoundedRectangle(cornerRadius: MarqueRadius.sm, style: .continuous)
                .stroke(
                    MarqueColor.brass.opacity(0.95),
                    style: StrokeStyle(lineWidth: 1.5, dash: [5, 4])
                )
        }
    }
}

/// Positions a reticle using a Vision-normalized box (origin bottom-left).
struct PositionedReticle: View {
    var box: CGRect?
    var style: ReticleView.Style

    var body: some View {
        GeometryReader { geo in
            let frame = Self.swiftUIRect(fromVision: box, in: geo.size)
            ReticleView(style: style)
                .frame(width: frame.width, height: frame.height)
                .position(x: frame.midX, y: frame.midY)
                .animation(.easeOut(duration: 0.18), value: box)
        }
        .allowsHitTesting(false)
    }

    static func swiftUIRect(fromVision box: CGRect?, in size: CGSize) -> CGRect {
        let fallback = CGRect(
            x: size.width * 0.18,
            y: size.height * 0.28,
            width: size.width * 0.64,
            height: size.height * 0.36
        )
        guard let box else { return fallback }

        // Vision: origin bottom-left, normalized → SwiftUI: origin top-left, points
        let x = box.origin.x * size.width
        let w = box.width * size.width
        let h = box.height * size.height
        let y = (1 - box.origin.y - box.height) * size.height
        return CGRect(x: x, y: y, width: max(w, 40), height: max(h, 40))
    }
}

private struct LookingReticle: View {
    @State private var sweepProgress: CGFloat = 0
    @State private var pulse = false

    var body: some View {
        GeometryReader { geo in
            let arm: CGFloat = min(28, min(geo.size.width, geo.size.height) * 0.16)
            let color = Color.white

            ZStack {
                corner(at: .topLeading, size: geo.size, arm: arm, color: color)
                corner(at: .topTrailing, size: geo.size, arm: arm, color: color)
                corner(at: .bottomLeading, size: geo.size, arm: arm, color: color)
                corner(at: .bottomTrailing, size: geo.size, arm: arm, color: color)

                Rectangle()
                    .fill(Color.white.opacity(0.85))
                    .frame(height: 1)
                    .padding(.horizontal, 6)
                    .offset(y: (sweepProgress - 0.5) * geo.size.height * 0.9)
                    .opacity(0.9)
            }
            .opacity(pulse ? 1 : 0.55)
            .onAppear {
                withAnimation(.easeInOut(duration: 2.4).repeatForever(autoreverses: true)) {
                    pulse = true
                }
                withAnimation(.timingCurve(0.4, 0, 0.6, 1, duration: 3.1).repeatForever(autoreverses: false)) {
                    sweepProgress = 1
                }
            }
        }
    }

    private enum Corner {
        case topLeading, topTrailing, bottomLeading, bottomTrailing
    }

    private func corner(at corner: Corner, size: CGSize, arm: CGFloat, color: Color) -> some View {
        Path { path in
            switch corner {
            case .topLeading:
                path.move(to: CGPoint(x: 0, y: arm))
                path.addLine(to: .zero)
                path.addLine(to: CGPoint(x: arm, y: 0))
            case .topTrailing:
                path.move(to: CGPoint(x: size.width - arm, y: 0))
                path.addLine(to: CGPoint(x: size.width, y: 0))
                path.addLine(to: CGPoint(x: size.width, y: arm))
            case .bottomLeading:
                path.move(to: CGPoint(x: 0, y: size.height - arm))
                path.addLine(to: CGPoint(x: 0, y: size.height))
                path.addLine(to: CGPoint(x: arm, y: size.height))
            case .bottomTrailing:
                path.move(to: CGPoint(x: size.width - arm, y: size.height))
                path.addLine(to: CGPoint(x: size.width, y: size.height))
                path.addLine(to: CGPoint(x: size.width, y: size.height - arm))
            }
        }
        .stroke(color, style: StrokeStyle(lineWidth: 1.5, lineCap: .square, lineJoin: .miter))
    }
}
