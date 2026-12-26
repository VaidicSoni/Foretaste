import SwiftUI

/// The Foretaste mascot: a pot whose lid lifts so two eyes can peek out —
/// "know before you bite". Drawn as vector shapes (the same geometry as the
/// app icon) so it is sharp at any size and the lid and eyes can animate.
struct PeekLogo: View {
    /// 0 = lid closed, 1 = lid lifted.
    var lidOpen: Double = 1
    /// 1 = eyes open, 0 = mid-blink.
    var eyesOpen: Double = 1
    /// Overrides the theme's colours, e.g. to preview another theme in Settings.
    var palette: MascotPalette?

    @Environment(\.theme) private var theme
    private var colors: MascotPalette { palette ?? theme.mascot }

    var body: some View {
        // Drawn on a 1024-point canvas, then scaled to fit.
        GeometryReader { proxy in
            let side = min(proxy.size.width, proxy.size.height)
            canvas
                .frame(width: 1024, height: 1024)
                .scaleEffect(side / 1024)
                .frame(width: side, height: side)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }

    private var canvas: some View {
        ZStack(alignment: .topLeading) {
            // The dark gap under the lid, with the eyes inside it.
            // Hidden while the lid is shut, so its corners can't show
            // around the closed lid.
            Group {
                RoundedRectangle(cornerRadius: 56)
                    .fill(Color(hex: 0x1B1424))
                    .frame(width: 596, height: 160)
                    .offset(x: 214, y: 420)
                eye(x: 436)
                eye(x: 600)
            }
            .opacity(min(1, lidOpen * 2.5))

            // Handles, body and rim.
            handle(x: 104)
            handle(x: 800)
            PotShape()
                .fill(LinearGradient(colors: [Color(hex: colors.potTop), Color(hex: colors.potBottom)], startPoint: .top, endPoint: .bottom))
            RoundedRectangle(cornerRadius: 22)
                .fill(Color(hex: colors.rim))
                .frame(width: 704, height: 44)
                .offset(x: 160, y: 560)
            PotShineShape()
                .stroke(.white.opacity(0.35), style: StrokeStyle(lineWidth: 26, lineCap: .round))

            lid
                // Hinged near the right of the rim: it lifts and tips back.
                .rotationEffect(.degrees(-7 * lidOpen), anchor: UnitPoint(x: 512.0 / 1024, y: 548.0 / 1024))
                .offset(y: -132 * lidOpen)
        }
        .frame(width: 1024, height: 1024, alignment: .topLeading)
    }

    private var lid: some View {
        ZStack(alignment: .topLeading) {
            LidShape()
                .fill(LinearGradient(colors: [Color(hex: colors.lidTop), Color(hex: colors.lidBottom)], startPoint: .top, endPoint: .bottom))
            LidShineShape()
                .stroke(.white.opacity(0.55), style: StrokeStyle(lineWidth: 20, lineCap: .round))
            RoundedRectangle(cornerRadius: 20)
                .fill(Color(hex: colors.lidRim))
                .frame(width: 728, height: 40)
                .offset(x: 148, y: 528)
            RoundedRectangle(cornerRadius: 26)
                .fill(Color(hex: colors.rim))
                .frame(width: 100, height: 58)
                .offset(x: 462, y: 368)
        }
        .frame(width: 1024, height: 1024, alignment: .topLeading)
    }

    private func eye(x: CGFloat) -> some View {
        ZStack {
            Ellipse().fill(.white).frame(width: 108, height: 84)
            Circle().fill(Color(hex: 0x1B1424)).frame(width: 46, height: 46).offset(x: 16, y: -10)
            Circle().fill(.white).frame(width: 16, height: 16).offset(x: 25, y: -19)
        }
        .scaleEffect(x: 1, y: max(0.08, eyesOpen))
        .position(x: x, y: 508)
        .frame(width: 1024, height: 1024, alignment: .topLeading)
    }

    private func handle(x: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: 28)
            .fill(Color(hex: colors.handle))
            .frame(width: 120, height: 56)
            .offset(x: x, y: 622)
    }
}

// MARK: - Shapes (coordinates on the 1024-point canvas)

private nonisolated struct PotShape: Shape {
    func path(in rect: CGRect) -> Path {
        Path { p in
            p.move(to: CGPoint(x: 176, y: 575))
            p.addLine(to: CGPoint(x: 848, y: 575))
            p.addLine(to: CGPoint(x: 848, y: 735))
            p.addCurve(to: CGPoint(x: 660, y: 900), control1: CGPoint(x: 848, y: 840), control2: CGPoint(x: 770, y: 900))
            p.addLine(to: CGPoint(x: 364, y: 900))
            p.addCurve(to: CGPoint(x: 176, y: 735), control1: CGPoint(x: 254, y: 900), control2: CGPoint(x: 176, y: 840))
            p.closeSubpath()
        }
    }
}

private nonisolated struct PotShineShape: Shape {
    func path(in rect: CGRect) -> Path {
        Path { p in
            p.move(to: CGPoint(x: 248, y: 650))
            p.addCurve(to: CGPoint(x: 290, y: 835), control1: CGPoint(x: 236, y: 720), control2: CGPoint(x: 250, y: 790))
        }
    }
}

private nonisolated struct LidShape: Shape {
    func path(in rect: CGRect) -> Path {
        Path { p in
            p.move(to: CGPoint(x: 170, y: 540))
            p.addCurve(to: CGPoint(x: 854, y: 540), control1: CGPoint(x: 200, y: 380), control2: CGPoint(x: 824, y: 380))
            p.closeSubpath()
        }
    }
}

private nonisolated struct LidShineShape: Shape {
    func path(in rect: CGRect) -> Path {
        Path { p in
            p.move(to: CGPoint(x: 260, y: 470))
            p.addCurve(to: CGPoint(x: 520, y: 405), control1: CGPoint(x: 330, y: 420), control2: CGPoint(x: 430, y: 405))
        }
    }
}
