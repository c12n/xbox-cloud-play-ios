import SwiftUI

extension Color {
    static let xboxGreen = Color(red: 0.07, green: 0.62, blue: 0.14)
    static let xboxBright = Color(red: 0.35, green: 0.95, blue: 0.25)
    static let deepGreen = Color(red: 0.01, green: 0.08, blue: 0.03)
}

/// Liquid Glass on iOS 26+, material fallback on iOS 17 to 25.
struct GlassCard: ViewModifier {
    var cornerRadius: CGFloat = 22
    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content.glassEffect(.regular, in: RoundedRectangle(cornerRadius: cornerRadius))
        } else {
            content
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: cornerRadius))
                .overlay(RoundedRectangle(cornerRadius: cornerRadius)
                    .strokeBorder(Color.white.opacity(0.16), lineWidth: 1))
        }
    }
}

extension View {
    func glassCard(cornerRadius: CGFloat = 22) -> some View {
        modifier(GlassCard(cornerRadius: cornerRadius))
    }
}

struct AppBackground: View {
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        ZStack {
            LinearGradient(
                colors: scheme == .dark
                    ? [Color.deepGreen, Color(red: 0.02, green: 0.16, blue: 0.06),
                       Color(red: 0.03, green: 0.10, blue: 0.14)]
                    : [Color(red: 0.92, green: 0.98, blue: 0.93),
                       Color(red: 0.85, green: 0.96, blue: 0.88),
                       Color(red: 0.88, green: 0.95, blue: 0.97)],
                startPoint: .topLeading, endPoint: .bottomTrailing)
            Circle().fill(Color.xboxGreen.opacity(0.35))
                .frame(width: 360, height: 360).blur(radius: 100)
                .offset(x: 150, y: -280)
            Circle().fill(Color.cyan.opacity(0.16))
                .frame(width: 300, height: 300).blur(radius: 100)
                .offset(x: -170, y: 320)
        }
        .ignoresSafeArea()
    }
}

struct IconBadge: View {
    var symbol: String
    var tint: Color = .xboxGreen
    var size: CGFloat = 44
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.28)
                .fill(tint.gradient)
                .frame(width: size, height: size)
            Image(systemName: symbol)
                .font(.system(size: size * 0.46, weight: .semibold))
                .foregroundStyle(.white)
        }
        .accessibilityHidden(true)
    }
}

struct SectionHeader: View {
    var title: String
    var symbol: String
    var body: some View {
        Label(title, systemImage: symbol)
            .font(.headline)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct StatTile: View {
    var symbol: String
    var label: String
    var value: String
    var detail: String
    var tint: Color = .xboxGreen
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: symbol).foregroundStyle(tint)
                Text(label).font(.caption).foregroundStyle(.secondary)
            }
            Text(value).font(.title3.bold()).lineLimit(1).minimumScaleFactor(0.7)
            Text(detail).font(.caption2).foregroundStyle(.secondary).lineLimit(2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .glassCard(cornerRadius: 18)
        .accessibilityElement(children: .combine)
    }
}
