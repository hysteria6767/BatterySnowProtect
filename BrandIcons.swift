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
        let s = min(rect.width, rect.height) / 24.0
        var p = Path()
        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x * s, y: y * s) }

        p.move(to: pt(12, 0.5))
        p.addCurve(to: pt(0, 12.5), control1: pt(5.37, 0.5), control2: pt(0, 5.87))
        p.addCurve(to: pt(8.21, 23.89), control1: pt(0, 17.8), control2: pt(3.44, 22.3))
        p.addCurve(to: pt(9.03, 23.31), control1: pt(8.81, 24.0), control2: pt(9.03, 23.63))
        p.addLine(to: pt(9.03, 21.28))
        p.addCurve(to: pt(4.99, 19.67), control1: pt(5.69, 22.01), control2: pt(4.99, 19.67))
        p.addCurve(to: pt(3.65, 17.91), control1: pt(4.44, 18.28), control2: pt(3.65, 17.91))
        p.addCurve(to: pt(3.73, 17.18), control1: pt(2.56, 17.16), control2: pt(3.73, 17.18))
        p.addCurve(to: pt(5.57, 18.42), control1: pt(4.93, 17.26), control2: pt(5.57, 18.42))
        p.addCurve(to: pt(9.07, 19.42), control1: pt(6.64, 20.25), control2: pt(8.38, 19.72))
        p.addCurve(to: pt(9.83, 17.82), control1: pt(9.18, 18.64), control2: pt(9.49, 18.12))
        p.addCurve(to: pt(4.36, 11.89), control1: pt(7.16, 17.52), control2: pt(4.36, 16.49))
        p.addCurve(to: pt(5.6, 8.67), control1: pt(4.36, 10.58), control2: pt(4.83, 9.51))
        p.addCurve(to: pt(5.72, 5.49), control1: pt(5.48, 8.37), control2: pt(5.06, 7.15))
        p.addCurve(to: pt(9.02, 6.72), control1: pt(5.72, 5.49), control2: pt(6.73, 5.17))
        p.addCurve(to: pt(15.02, 6.72), control1: pt(10.98, 6.18), control2: pt(13.06, 6.18))
        p.addCurve(to: pt(18.32, 5.49), control1: pt(17.31, 5.17), control2: pt(18.32, 5.49))
        p.addCurve(to: pt(18.44, 8.67), control1: pt(18.98, 7.15), control2: pt(18.56, 8.37))
        p.addCurve(to: pt(19.68, 11.89), control1: pt(19.21, 9.51), control2: pt(19.68, 10.58))
        p.addCurve(to: pt(14.2, 17.81), control1: pt(19.68, 16.5), control2: pt(16.87, 17.52))
        p.addCurve(to: pt(15.01, 20.03), control1: pt(14.63, 18.18), control2: pt(15.01, 18.91))
        p.addLine(to: pt(15.01, 23.32))
        p.addCurve(to: pt(15.83, 23.9), control1: pt(15.01, 23.64), control2: pt(15.23, 24.02))
        p.addCurve(to: pt(24, 12.5), control1: pt(20.58, 22.31), control2: pt(24, 17.8))
        p.addCurve(to: pt(12, 0.5), control1: pt(24, 5.87), control2: pt(18.63, 0.5))
        p.closeSubpath()
        return p
    }
}
