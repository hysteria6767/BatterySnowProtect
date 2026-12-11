import SwiftUI

struct TelegramIconView: View {
    var body: some View {
        ZStack {
            Circle()
                .fill(LinearGradient(colors: [Color(red: 0.16, green: 0.67, blue: 0.93), Color(red: 0.11, green: 0.56, blue: 0.85)], startPoint: .top, endPoint: .bottom))
                .frame(width: 28, height: 28)

            Path { p in
                p.move(to: CGPoint(x: 21.5, y: 7.5))
                p.addLine(to: CGPoint(x: 5.5, y: 13.7))
                p.addLine(to: CGPoint(x: 11.2, y: 15.7))
                p.addLine(to: CGPoint(x: 18.8, y: 10.6))
                p.addLine(to: CGPoint(x: 13.1, y: 16.5))
                p.addLine(to: CGPoint(x: 18.2, y: 20.4))
                p.closeSubpath()
            }
            .fill(Color.white)
            .frame(width: 28, height: 28)
        }
    }
}

struct GitHubIconView: View {
    var body: some View {
        OctocatShape()
            .fill(Color.primary)
            .frame(width: 28, height: 28)
    }
}

struct OctocatShape: Shape {
    func path(in rect: CGRect) -> Path {
        let s: CGFloat = min(rect.width, rect.height) / 24.0
        var p = Path()
        p.move(to: CGPoint(x: 12 * s, y: 0.5 * s))
        p.addCurve(to: CGPoint(x: 0, y: 12.5 * s), control1: CGPoint(x: 5.37 * s, y: 0.5 * s), control2: CGPoint(x: 0, y: 5.87 * s))
        p.addCurve(to: CGPoint(x: 8.21 * s, y: 23.89 * s), control1: CGPoint(x: 0, y: 17.8 * s), control2: CGPoint(x: 3.44 * s, y: 22.3 * s))
        p.addCurve(to: CGPoint(x: 9.03 * s, y: 23.31 * s), control1: CGPoint(x: 8.81 * s, y: 24.0 * s), control2: CGPoint(x: 9.03 * s, y: 23.63 * s))
        p.addLine(to: CGPoint(x: 9.03 * s, y: 21.28 * s))
        p.addCurve(to: CGPoint(x: 4.99 * s, y: 19.67 * s), control1: CGPoint(x: 5.69 * s, y: 22.01 * s), control2: CGPoint(x: 4.99 * s, y: 19.67 * s))
        p.addCurve(to: CGPoint(x: 3.65 * s, y: 17.91 * s), control1: CGPoint(x: 4.44 * s, y: 18.28 * s), control2: CGPoint(x: 3.65 * s, y: 17.91 * s))
        p.addCurve(to: CGPoint(x: 3.73 * s, y: 17.18 * s), control1: CGPoint(x: 2.56 * s, y: 17.16 * s), control2: CGPoint(x: 3.73 * s, y: 17.18 * s))
        p.addCurve(to: CGPoint(x: 5.57 * s, y: 18.42 * s), control1: CGPoint(x: 4.93 * s, y: 17.26 * s), control2: CGPoint(x: 5.57 * s, y: 18.42 * s))
        p.addCurve(to: CGPoint(x: 9.07 * s, y: 19.42 * s), control1: CGPoint(x: 6.64 * s, y: 20.25 * s), control2: CGPoint(x: 8.38 * s, y: 19.72 * s))
        p.addCurve(to: CGPoint(x: 9.83 * s, y: 17.82 * s), control1: CGPoint(x: 9.18 * s, y: 18.64 * s), control2: CGPoint(x: 9.49 * s, y: 18.12 * s))
        p.addCurve(to: CGPoint(x: 4.36 * s, y: 11.89 * s), control1: CGPoint(x: 7.16 * s, y: 17.52 * s), control2: CGPoint(x: 4.36 * s, y: 16.49 * s))
        p.addCurve(to: CGPoint(x: 5.6 * s, y: 8.67 * s), control1: CGPoint(x: 4.36 * s, y: 10.58 * s), control2: CGPoint(x: 4.83 * s, y: 9.51 * s))
        p.addCurve(to: CGPoint(x: 5.72 * s, y: 5.49 * s), control1: CGPoint(x: 5.48 * s, y: 8.37 * s), control2: CGPoint(x: 5.06 * s, y: 7.15 * s))
        p.addCurve(to: CGPoint(x: 9.02 * s, y: 6.72 * s), control1: CGPoint(x: 5.72 * s, y: 5.49 * s), control2: CGPoint(x: 6.73 * s, y: 5.17 * s))
        p.addCurve(to: CGPoint(x: 15.02 * s, y: 6.72 * s), control1: CGPoint(x: 10.98 * s, y: 6.18 * s), control2: CGPoint(x: 13.06 * s, y: 6.18 * s))
        p.addCurve(to: CGPoint(x: 18.32 * s, y: 5.49 * s), control1: CGPoint(x: 17.31 * s, y: 5.17 * s), control2: CGPoint(x: 18.32 * s, y: 5.49 * s))
        p.addCurve(to: CGPoint(x: 18.44 * s, y: 8.67 * s), control1: CGPoint(x: 18.98 * s, y: 7.15 * s), control2: CGPoint(x: 18.56 * s, y: 8.37 * s))
        p.addCurve(to: CGPoint(x: 19.68 * s, y: 11.89 * s), control1: CGPoint(x: 19.21 * s, y: 9.51 * s), control2: CGPoint(x: 19.68 * s, y: 10.58 * s))
        p.addCurve(to: CGPoint(x: 14.2 * s, y: 17.81 * s), control1: CGPoint(x: 19.68 * s, y: 16.5 * s), control2: CGPoint(x: 16.87 * s, y: 17.52 * s))
        p.addCurve(to: CGPoint(x: 15.01 * s, y: 20.03 * s), control1: CGPoint(x: 14.63 * s, y: 18.18 * s), control2: CGPoint(x: 15.01 * s, y: 18.91 * s))
        p.addLine(to: CGPoint(x: 15.01 * s, y: 23.32 * s))
        p.addCurve(to: CGPoint(x: 15.83 * s, y: 23.9 * s), control1: CGPoint(x: 15.01 * s, y: 23.64 * s), control2: CGPoint(x: 15.23 * s, y: 24.02 * s))
        p.addCurve(to: CGPoint(x: 24 * s, y: 12.5 * s), control1: CGPoint(x: 20.58 * s, y: 22.31 * s), control2: CGPoint(x: 24 * s, y: 17.8 * s))
        p.addCurve(to: CGPoint(x: 12 * s, y: 0.5 * s), control1: CGPoint(x: 24 * s, y: 5.87 * s), control2: CGPoint(x: 18.63 * s, y: 0.5 * s))
        p.closeSubpath()
        return p
    }
}
