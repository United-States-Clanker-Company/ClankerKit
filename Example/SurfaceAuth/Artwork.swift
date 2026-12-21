import SwiftUI

struct Artwork: View {
    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(.init(red: 0.13, green: 0.025, blue: 0.055)))
            for i in 0...68 {
                let t = CGFloat(i) / 68
                let left = h * (t * 1.13 - 0.14)
                let right = h * (t * 0.9 + 0.02)
                var fold = Path()
                fold.move(to: CGPoint(x: 0, y: left))
                fold.addCurve(
                    to: CGPoint(x: w, y: right),
                    control1: CGPoint(x: w * (0.72 - 0.44 * t), y: left + h * (0.56 - 0.84 * t)),
                    control2: CGPoint(x: w * (0.12 + 0.58 * t), y: right - h * (0.25 - 0.75 * t))
                )
                fold.addLine(to: CGPoint(x: w, y: h * 1.5))
                fold.addLine(to: CGPoint(x: 0, y: h * 1.5))
                fold.closeSubpath()
                let light = Gradient(colors: [
                    Color(red: 0.19, green: 0.015, blue: 0.075),
                    Color(red: 0.83, green: 0.055, blue: 0.085),
                    Color(red: 1, green: 0.32, blue: 0.07),
                    Color(red: 1, green: 0.67, blue: 0.34),
                    Color(red: 1, green: 0.25, blue: 0.05),
                    Color(red: 0.64, green: 0.02, blue: 0.055),
                    Color(red: 0.17, green: 0.005, blue: 0.08)
                ])
                let center = w * (1.25 - 1.6 * t)
                context.fill(fold, with: .linearGradient(light,
                    startPoint: CGPoint(x: center - w * 0.95, y: 0),
                    endPoint: CGPoint(x: center + w * 0.95, y: 0)))
                context.stroke(fold, with: .color(.black.opacity(0.18)), lineWidth: 1)
            }
        }
        .overlay {
            LinearGradient(stops: [
                .init(color: .black.opacity(0.36), location: 0),
                .init(color: .clear, location: 0.32),
                .init(color: .clear, location: 0.5),
                .init(color: .black.opacity(0.82), location: 1)
            ], startPoint: .top, endPoint: .bottom)
        }
        .accessibilityHidden(true)
    }
}
