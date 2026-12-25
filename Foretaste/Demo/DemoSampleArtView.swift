import SwiftUI

/// Draws a demo sample. Rendered off-screen to an image, never shown live,
/// so it uses fixed sizes and fixed light colours (like a real package).
struct DemoSampleArtView: View {
    let art: DemoSample.Art

    var body: some View {
        switch art {
        case .label(let label):
            PackageLabelArt(label: label)
        case .cookieOnPlate:
            CookieArt()
        }
    }
}

private struct PackageLabelArt: View {
    let label: DemoLabelArt

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 6) {
                Text(label.brand)
                    .font(.system(size: 22, weight: .medium))
                Text(label.product)
                    .font(.system(size: 44, weight: .heavy))
                // Typed-ingredient cards have no flavour or footer line.
                if !label.flavor.isEmpty {
                    Text(label.flavor)
                        .font(.system(size: 26, weight: .semibold))
                        .opacity(0.85)
                }
            }
            .foregroundStyle(.white)
            .padding(32)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(label.tint)

            VStack(alignment: .leading, spacing: 18) {
                ForEach(label.bodyLines, id: \.self) { line in
                    Text(line)
                        .font(.system(size: 26))
                        .fixedSize(horizontal: false, vertical: true)
                }
                if !label.footer.isEmpty {
                    Text(label.footer)
                        .font(.system(size: 22, weight: .semibold))
                        .padding(.top, 8)
                }
            }
            .foregroundStyle(.black)
            .padding(32)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(white: 0.98))
        }
        .frame(width: 760)
        .background(Color(white: 0.98))
        .environment(\.colorScheme, .light)
    }
}

/// A chocolate-chip cookie on a plate: food with no label.
private struct CookieArt: View {
    private let chips: [CGPoint] = [
        CGPoint(x: -60, y: -40), CGPoint(x: 30, y: -70), CGPoint(x: 70, y: 10),
        CGPoint(x: -20, y: 30), CGPoint(x: -80, y: 50), CGPoint(x: 40, y: 75),
        CGPoint(x: 0, y: -10), CGPoint(x: 95, y: -45)
    ]

    var body: some View {
        ZStack {
            Color(red: 0.93, green: 0.9, blue: 0.85)
            Circle()
                .fill(.white)
                .frame(width: 520)
                .shadow(color: .black.opacity(0.15), radius: 20, y: 10)
            Circle()
                .fill(
                    RadialGradient(
                        colors: [Color(red: 0.86, green: 0.65, blue: 0.38), Color(red: 0.7, green: 0.47, blue: 0.24)],
                        center: .center, startRadius: 10, endRadius: 190
                    )
                )
                .frame(width: 340)
            ForEach(Array(chips.enumerated()), id: \.offset) { _, point in
                Ellipse()
                    .fill(Color(red: 0.25, green: 0.14, blue: 0.08))
                    .frame(width: 30, height: 24)
                    .offset(x: point.x, y: point.y)
            }
        }
        .frame(width: 760, height: 620)
    }
}

#Preview("Shortbread label") {
    DemoSampleArtView(art: DemoSample.peanutShortbread.art)
}

#Preview("Bakery cookie") {
    DemoSampleArtView(art: DemoSample.bakeryCookie.art)
}
