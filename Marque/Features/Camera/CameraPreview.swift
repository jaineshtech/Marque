import AVFoundation
import SwiftUI

struct CameraPreview: UIViewRepresentable {
    let session: AVCaptureSession
    var isPlaceholder: Bool

    func makeUIView(context: Context) -> PreviewView {
        let view = PreviewView()
        view.videoPreviewLayer.session = session
        view.videoPreviewLayer.videoGravity = .resizeAspectFill
        return view
    }

    func updateUIView(_ uiView: PreviewView, context: Context) {
        uiView.videoPreviewLayer.session = session
        uiView.isPlaceholder = isPlaceholder
    }
}

final class PreviewView: UIView {
    var isPlaceholder = false {
        didSet { setNeedsDisplay() }
    }

    override class var layerClass: AnyClass {
        AVCaptureVideoPreviewLayer.self
    }

    var videoPreviewLayer: AVCaptureVideoPreviewLayer {
        layer as! AVCaptureVideoPreviewLayer
    }

    override func draw(_ rect: CGRect) {
        super.draw(rect)
        guard isPlaceholder else { return }
        // Simulator: subtle gradient so chrome still reads as a viewfinder
        guard let ctx = UIGraphicsGetCurrentContext() else { return }
        let colors = [
            UIColor(red: 0.12, green: 0.11, blue: 0.10, alpha: 1).cgColor,
            UIColor(red: 0.22, green: 0.18, blue: 0.14, alpha: 1).cgColor,
        ]
        if let gradient = CGGradient(
            colorsSpace: CGColorSpaceCreateDeviceRGB(),
            colors: colors as CFArray,
            locations: [0, 1]
        ) {
            ctx.drawLinearGradient(
                gradient,
                start: .zero,
                end: CGPoint(x: bounds.maxX, y: bounds.maxY),
                options: []
            )
        }
    }
}
