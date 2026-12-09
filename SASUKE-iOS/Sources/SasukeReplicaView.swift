import SwiftUI
import UIKit

// ============================================================
//  SASUKE iOS – SwiftUI (iOS 16+)
//  Cần thêm ảnh nền vào Assets.xcassets với tên: "SasukeBG"
// ============================================================

// CÁCH DÙNG trong app có sẵn (không có @main ở file này, nên không đụng App của bạn):
//
//   WindowGroup {
//       SasukeRootView(
//           username: "𝑻𝒊𝒏𝒉𝑩𝒂𝒕𝑳𝒖𝒄",
//           keyEnd: Date().addingTimeInterval(86400),   // nil = "--:--:--"
//           onMenu: { menu in                            // .account / .settings / .help
//               // điều hướng sang màn của bạn ở đây
//           }
//       )
//       .preferredColorScheme(.dark)
//   }
//
// Hoặc nhúng ở bất kỳ đâu: NavigationStack { SasukeRootView(...) }

// MARK: - Theme

extension Color {
    static let neon = Color(red: 0.66, green: 0.33, blue: 0.97)
    static let neonPink = Color(red: 0.85, green: 0.27, blue: 0.94)
    static let cardFill = Color(red: 0.10, green: 0.05, blue: 0.19).opacity(0.62)
    static let subText = Color(red: 0.79, green: 0.72, blue: 0.90)
    static let lavender = Color(red: 0.85, green: 0.71, blue: 1.0)
}

/// Số ngẫu nhiên cố định theo (i, seed) để hạt lửa không nhảy lung tung
func rnd(_ i: Int, _ s: Double) -> Double {
    let x = sin(Double(i) * 12.9898 + s * 78.233) * 43758.5453
    return x - floor(x)
}

enum SasukeMenu { case account, settings, help }

enum AppTab: Int, CaseIterable {
    case home, settings
    var title: String { self == .home ? "Trang chủ" : "Cài đặt" }
    var icon: String { self == .home ? "house.fill" : "gearshape.fill" }
}

// MARK: - Root

struct SasukeRootView: View {
    @State private var tab: AppTab = .home
    @State private var toast: String?
    /// Đặt mốc hết hạn key, ví dụ: Date().addingTimeInterval(86400). nil = "--:--:--"
    var username: String = "𝑻𝒊𝒏𝒉𝑩𝒂𝒕𝑳𝒖𝒄"
    var keyEnd: Date? = nil
    var onMenu: (SasukeMenu) -> Void = { _ in }
    var onLogout: () -> Void = {}

    var body: some View {
        ZStack {
            BackgroundView().ignoresSafeArea()
            VStack(spacing: 0) {
                Group {
                    if tab == .home {
                        HomeView(keyEnd: keyEnd, username: username, onMenu: onMenu, open: showToast)
                    } else {
                        SettingsView(keyEnd: keyEnd)
                    }
                }
                TabBar(selection: $tab) { showToast("Chuyển tới: \($0.title)") }
            }
            if let toast {
                ToastView(text: toast)
                    .frame(maxHeight: .infinity, alignment: .top)
                    .padding(.top, 60)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .allowsHitTesting(false)
            }
        }
    }

    func showToast(_ text: String) {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        withAnimation(.spring()) { toast = text }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
            withAnimation { toast = nil }
        }
    }
}

struct ToastView: View {
    let text: String
    var body: some View {
        Text(text)
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 18).padding(.vertical, 10)
            .background(Color(red: 0.16, green: 0.06, blue: 0.31).opacity(0.95), in: Capsule())
            .overlay(Capsule().stroke(Color.neon))
            .shadow(color: .neon, radius: 12)
    }
}

// MARK: - Background (ảnh + mắt/trăng phát sáng + lửa + sương)

struct BackgroundView: View {
    @State private var breathe = false
    var body: some View {
        GeometryReader { geo in
            ZStack {
                Color.black
                Group {
                    if let path = Bundle.main.path(forResource: "sasuke", ofType: "PNG"),
                       let image = UIImage(contentsOfFile: path) {
                        Image(uiImage: image).resizable().scaledToFill()
                    } else {
                        Image("SasukeBG").resizable().scaledToFill()
                    }
                }
                .frame(width: geo.size.width, height: geo.size.height)
                .overlay(GlowSpots())
                .clipped()
                .scaleEffect(breathe ? 1.07 : 1.0)
                FireView().blendMode(.screen)
                LinearGradient(colors: [.black.opacity(0.5), .clear, .clear, .black.opacity(0.65)],
                               startPoint: .top, endPoint: .bottom)
            }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 16).repeatForever(autoreverses: true)) { breathe = true }
        }
        .allowsHitTesting(false)
    }
}

/// Vầng sáng nhấp nháy ở mắt và mặt trăng (toạ độ theo tỉ lệ ảnh)
struct GlowSpots: View {
    struct Spot { let x, y, size: Double; let color: Color; let dur, delay: Double }
    @State private var on = false
    let spots: [Spot] = [
        Spot(x: 0.31, y: 0.28, size: 0.62, color: Color(red: 0.7, green: 0.45, blue: 1), dur: 7, delay: 0),
        Spot(x: 0.40, y: 0.06, size: 0.50, color: Color(red: 0.7, green: 0.45, blue: 1), dur: 7, delay: 3),
        Spot(x: 0.789, y: 0.342, size: 0.15, color: Color(red: 1, green: 0.2, blue: 0.35), dur: 2.8, delay: 0),
        Spot(x: 0.812, y: 0.116, size: 0.17, color: Color(red: 0.9, green: 0.75, blue: 1), dur: 3.6, delay: 0.6),
        Spot(x: 0.381, y: 0.206, size: 0.09, color: Color(red: 1, green: 0.2, blue: 0.35), dur: 2.8, delay: 1),
    ]
    var body: some View {
        GeometryReader { g in
            ForEach(spots.indices, id: \.self) { i in
                let s = spots[i]
                let d = g.size.width * s.size
                Circle()
                    .fill(RadialGradient(colors: [s.color.opacity(0.9), s.color.opacity(0.3), .clear],
                                         center: .center, startRadius: 0, endRadius: d / 2))
                    .frame(width: d, height: d)
                    .position(x: g.size.width * s.x, y: g.size.height * s.y)
                    .scaleEffect(on ? 1.25 : 0.75)
                    .opacity(on ? 1 : 0.25)
                    .blendMode(.screen)
                    .animation(.easeInOut(duration: s.dur).repeatForever(autoreverses: true).delay(s.delay), value: on)
            }
        }
        .onAppear { on = true }
    }
}

/// Lửa tím bốc lên + tàn lửa
struct FireView: View {
    var body: some View {
        TimelineView(.animation) { tl in
            Canvas { ctx, size in
                let t = tl.date.timeIntervalSinceReferenceDate
                ctx.blendMode = .plusLighter
                for i in 0..<70 {
                    let phase = (t * (0.03 + rnd(i, 1) * 0.05) + rnd(i, 2)).truncatingRemainder(dividingBy: 1)
                    let zone = rnd(i, 3)
                    var bx = rnd(i, 4) * size.width
                    var startY = size.height * 1.05
                    var rise = size.height * 0.55
                    if zone > 0.5 {
                        bx = (zone < 0.75 ? rnd(i, 4) * 0.28 : 0.72 + rnd(i, 4) * 0.28) * size.width
                        startY = size.height * (0.7 + rnd(i, 5) * 0.35)
                        rise = size.height * 0.4
                    }
                    let x = bx + sin(t * 0.8 + rnd(i, 6) * 6) * 18
                    let y = startY - phase * rise
                    let r = (50 + rnd(i, 7) * 80) * (0.7 + phase * 0.9) / 2
                    let a = sin(phase * .pi) * 0.24
                    let col = rnd(i, 8) < 0.3 ? Color.neonPink : Color(red: 0.6, green: 0.28, blue: 1)
                    ctx.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r)),
                             with: .radialGradient(Gradient(colors: [col.opacity(a), .clear]),
                                                   center: CGPoint(x: x, y: y), startRadius: 0, endRadius: r))
                }
                for i in 0..<50 {
                    let phase = (t * (0.05 + rnd(i, 11) * 0.08) + rnd(i, 12)).truncatingRemainder(dividingBy: 1)
                    let x = rnd(i, 13) * size.width + sin(t + rnd(i, 14) * 6) * 12
                    let y = size.height * (1.02 - phase * 1.05)
                    let r = 1 + rnd(i, 15) * 1.6
                    let flick = 0.4 + 0.5 * sin(t * 3 + rnd(i, 16) * 6)
                    ctx.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r)),
                             with: .color(Color(red: 0.91, green: 0.78, blue: 1).opacity(flick)))
                }
            }
        }
        .allowsHitTesting(false)
    }
}

// MARK: - Sharingan

struct TomoeShape: Shape {
    func path(in rect: CGRect) -> Path {
        let s = rect.width / 100
        func pt(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: rect.midX + x * s, y: rect.midY + y * s) }
        var p = Path()
        p.addEllipse(in: CGRect(x: rect.midX - 6.5 * s, y: rect.midY - 28.5 * s, width: 13 * s, height: 13 * s))
        p.move(to: pt(5.5, -24))
        p.addCurve(to: pt(3.5, -5), control1: pt(13, -20), control2: pt(13, -9))
        p.addCurve(to: pt(2, -19), control1: pt(9, -11), control2: pt(8, -17))
        p.closeSubpath()
        return p
    }
}

struct SharinganView: View {
    var size: CGFloat = 50
    var body: some View {
        TimelineView(.animation) { tl in
            let t = tl.date.timeIntervalSinceReferenceDate
            let cycle = t.truncatingRemainder(dividingBy: 5) / 5
            let p = min(cycle / 0.65, 1.0)
            let angle = (1 - pow(1 - p, 3)) * 720           // xoay nhanh rồi chậm dần, nghỉ
            let pulse = (sin(t * 2.4) + 1) / 2
            let ring = t.truncatingRemainder(dividingBy: 2.6) / 2.6
            let dark = Color(red: 0.07, green: 0.01, blue: 0.04)
            ZStack {
                Circle().stroke(Color(red: 1, green: 0.16, blue: 0.33), lineWidth: 2)
                    .scaleEffect(1 + ring * 0.45).opacity(0.9 - ring * 0.9)
                Circle().fill(RadialGradient(
                    colors: [Color(red: 1, green: 0.35, blue: 0.47), Color(red: 0.85, green: 0.08, blue: 0.24), Color(red: 0.43, green: 0.04, blue: 0.13)],
                    center: .center, startRadius: 0, endRadius: size / 2))
                Circle().stroke(dark, lineWidth: 1.5)
                Circle().stroke(dark, lineWidth: 1).padding(size * 0.16)
                ZStack {
                    ForEach(0..<3, id: \.self) { i in
                        TomoeShape().fill(dark).rotationEffect(.degrees(Double(i) * 120))
                    }
                }
                .rotationEffect(.degrees(angle))
                Circle().fill(dark).frame(width: size * 0.15, height: size * 0.15)
            }
            .shadow(color: Color.red.opacity(0.5 + 0.5 * pulse), radius: 4 + 8 * pulse)
        }
        .frame(width: size, height: size)
    }
}

struct UchihaFan: View {
    var size: CGFloat = 26
    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                Circle().fill(Color(red: 0.71, green: 0.07, blue: 0.18))
                Circle().trim(from: 0, to: 0.5).fill(Color(white: 0.95))
                Circle().fill(Color(white: 0.95)).frame(width: size * 0.25)
            }
            .frame(width: size, height: size)
            RoundedRectangle(cornerRadius: 2).fill(Color(white: 0.8)).frame(width: size * 0.16, height: size * 0.3)
        }
    }
}

// MARK: - Fonts (chỉnh ở đây nếu bạn có font riêng)

enum SasukeFonts {
    /// Tên PostScript của font chữ brush "SASUKE" (đã thêm vào project + Info.plist). Không có thì dùng font hệ thống.
    static let brushName = "PermanentMarker-Regular"
    /// Font chữ tiêu đề "Sẵn sàng khám phá?". Để trống = New York nghiêng.
    static let scriptName = ""
    static func brush(_ s: CGFloat) -> Font {
        UIFont(name: brushName, size: s) != nil ? .custom(brushName, size: s) : .system(size: s, weight: .black).italic()
    }
    static func script(_ s: CGFloat) -> Font {
        (!scriptName.isEmpty && UIFont(name: scriptName, size: s) != nil) ? .custom(scriptName, size: s) : .system(size: s, weight: .bold, design: .serif).italic()
    }
}

// MARK: - Components

struct SpinBorder: View {
    let radius: CGFloat
    var period: Double = 4
    var body: some View {
        TimelineView(.animation) { tl in
            let a = tl.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: period) / period * 360
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .strokeBorder(AngularGradient(colors: [.clear, .clear, Color.neonPink, .white, .clear],
                                              center: .center, angle: .degrees(a)), lineWidth: 2)
        }
        .allowsHitTesting(false)
    }
}

struct GlowCard<Content: View>: View {
    var radius: CGFloat = 24
    let content: Content
    init(radius: CGFloat = 24, @ViewBuilder content: () -> Content) {
        self.radius = radius
        self.content = content()
    }
    var body: some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        content
            .background(shape.fill(Color.cardFill).background(.ultraThinMaterial, in: shape))
            .overlay(shape.strokeBorder(Color(red: 0.62, green: 0.32, blue: 1).opacity(0.9), lineWidth: 1.5))
            .overlay(shape.inset(by: 3).strokeBorder(Color.neon.opacity(0.18), lineWidth: 1))
            .overlay(SpinBorder(radius: radius))
            .shadow(color: Color.neon.opacity(0.55), radius: 12)
    }
}

struct PressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .brightness(configuration.isPressed ? 0.15 : 0)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

struct AnimatedName: View {
    var name: String = "𝑻𝒊𝒏𝒉𝑩𝒂𝒕𝑳𝒖𝒄"
    var size: CGFloat = 13
    var body: some View {
        TimelineView(.animation) { tl in
            let t = tl.date.timeIntervalSinceReferenceDate
            let phase = t.truncatingRemainder(dividingBy: 3.2) / 3.2
            let glow = (sin(t * 2.4) + 1) / 2
            HStack(spacing: 2) {
                Text(name).font(.system(size: size))
                    .foregroundStyle(Color(white: 0.93))
                    .overlay(
                        GeometryReader { g in
                            LinearGradient(colors: [.clear, .neon, .white, .neonPink, .clear],
                                           startPoint: .leading, endPoint: .trailing)
                                .frame(width: g.size.width * 1.2)
                                .offset(x: -g.size.width * 1.2 + phase * g.size.width * 2.4)
                        }
                        .mask(Text(name).font(.system(size: size)))
                    )
                    .shadow(color: Color.neonPink.opacity(0.35 + 0.5 * glow), radius: 2 + 5 * glow)
                Text("🪽").font(.system(size: size - 1))
                    .rotationEffect(.degrees(sin(t * 2.6) * 10), anchor: .bottomLeading)
                    .offset(y: -sin(t * 2.6) * 1.5)
            }
        }
    }
}

struct KeyTimeText: View {
    let end: Date?
    private func text(_ now: Date) -> String {
        guard let end else { return "--:--:--" }
        let s = max(0, Int(end.timeIntervalSince(now)))
        return String(format: "%02d:%02d:%02d", s / 3600, s / 60 % 60, s % 60)
    }
    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { tl in
            let even = Int(tl.date.timeIntervalSince1970) % 2 == 0
            Text(text(tl.date))
                .font(.system(size: 17, weight: .heavy, design: .rounded)).monospacedDigit()
                .foregroundStyle(Color.lavender)
                .opacity(even ? 1 : 0.55)
                .animation(.easeInOut(duration: 0.8), value: even)
        }
    }
}

struct PulseDot: View {
    @State private var on = false
    var body: some View {
        Circle().fill(Color.green).frame(width: 8, height: 8)
            .shadow(color: .green, radius: on ? 8 : 2)
            .overlay(Circle().stroke(Color.green.opacity(0.6)).scaleEffect(on ? 2.2 : 1).opacity(on ? 0 : 1))
            .onAppear { withAnimation(.easeOut(duration: 1.5).repeatForever(autoreverses: false)) { on = true } }
    }
}

/// Biểu tượng tròn có quầng lửa tím xoay quanh
struct IconBadge: View {
    let name: String
    var size: CGFloat = 44
    var body: some View {
        TimelineView(.animation) { tl in
            let a = tl.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 6) / 6 * 360
            ZStack {
                Circle().fill(RadialGradient(colors: [Color(red: 0.4, green: 0.2, blue: 0.9).opacity(0.55), .clear],
                                             center: .center, startRadius: 0, endRadius: size * 0.8))
                Circle().strokeBorder(AngularGradient(colors: [.clear, .neon, .neonPink, .clear],
                                                      center: .center, angle: .degrees(a)), lineWidth: 2.5)
                    .blur(radius: 1.5).scaleEffect(1.14)
                Circle().strokeBorder(AngularGradient(colors: [.clear, .neonPink, .clear],
                                                      center: .center, angle: .degrees(-a * 1.3)), lineWidth: 1.5)
                    .scaleEffect(0.96)
                Image(systemName: name).font(.system(size: size * 0.46, weight: .medium)).foregroundStyle(.white)
            }
            .frame(width: size, height: size)
            .shadow(color: Color.neon.opacity(0.6), radius: 8)
        }
        .frame(width: size + 12, height: size + 12)
    }
}

// MARK: - Home

struct HeaderCard: View {
    let keyEnd: Date?
    let username: String
    var body: some View {
        GlowCard(radius: 28) {
            HStack(spacing: 0) {
                HStack(spacing: 9) {
                    SharinganView(size: 38)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("SASUKE")
                            .font(SasukeFonts.brush(32))
                            .foregroundStyle(LinearGradient(colors: [.white, Color(red: 0.77, green: 0.65, blue: 0.96)],
                                                            startPoint: .top, endPoint: .bottom))
                            .shadow(color: .neon, radius: 7)
                            .lineLimit(1).minimumScaleFactor(0.5)
                        Text("ADMIN").font(.system(size: 8.5, weight: .semibold)).tracking(3.5)
                            .foregroundStyle(Color.lavender)
                        AnimatedName(name: username)
                    }
                }
                .padding(.leading, 12)
                .frame(maxWidth: .infinity, alignment: .leading)

                Rectangle().fill(Color.neon.opacity(0.4)).frame(width: 1).padding(.vertical, 14)

                VStack(spacing: 7) {
                    Text("✦ KEY TIME").font(.system(size: 9.5, weight: .bold)).tracking(2)
                        .foregroundStyle(Color(red: 0.75, green: 0.52, blue: 0.99))
                    KeyTimeText(end: keyEnd)
                    Image(systemName: "crown.fill").font(.system(size: 14)).foregroundStyle(Color.neonPink)
                        .shadow(color: .neonPink, radius: 6)
                }
                .frame(maxWidth: .infinity)
            }
            .frame(height: 89)
        }
    }
}

struct MenuRow: View {
    let icon, title, subtitle: String
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            GlowCard(radius: 22) {
                HStack(spacing: 12) {
                    IconBadge(name: icon)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(title).font(.system(size: 16, weight: .semibold)).foregroundStyle(.white)
                        Text(subtitle).font(.system(size: 12)).foregroundStyle(Color.subText)
                            .lineLimit(1).minimumScaleFactor(0.8)
                    }
                    Spacer()
                    Image(systemName: "chevron.right").font(.system(size: 15, weight: .bold))
                        .foregroundStyle(Color.neonPink).shadow(color: .neonPink, radius: 5)
                }
                .padding(.leading, 12).padding(.trailing, 16).frame(height: 56)
            }
        }
        .buttonStyle(PressStyle())
    }
}

struct SectionTitle: View {
    var body: some View {
        HStack(spacing: 8) {
            Rectangle().fill(LinearGradient(colors: [.clear, .neon], startPoint: .leading, endPoint: .trailing)).frame(height: 1.5)
            Text("✦").font(.system(size: 8)).foregroundStyle(Color.neonPink)
            Text("TRUNG TÂM ỨNG DỤNG").font(.system(size: 10.5, weight: .bold)).tracking(4.5)
                .foregroundStyle(Color(red: 0.75, green: 0.35, blue: 0.95)).fixedSize()
            Text("✦").font(.system(size: 8)).foregroundStyle(Color.neonPink)
            Rectangle().fill(LinearGradient(colors: [.neon, .clear], startPoint: .leading, endPoint: .trailing)).frame(height: 1.5)
        }
    }
}

struct HomeView: View {
    let keyEnd: Date?
    let username: String
    let onMenu: (SasukeMenu) -> Void
    let open: (String) -> Void

    @State private var selectedFeatureTab = "FF VN"
    @State private var aimCoEnabled = SASUKEFeaturePatchAPI.isEnabled("aim-co")
    @State private var aimLockEnabled = SASUKEFeaturePatchAPI.isEnabled("aim-lock")
    @State private var aimHeadEnabled = SASUKEFeaturePatchAPI.isEnabled("aim-head")
    @State private var fixBanEnabled = false
    @State private var patchStatus = "Patch chỉ tác động đến cấu hình nội bộ SASUKE."

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 18) {
                HeaderCard(keyEnd: keyEnd, username: username)
                    .padding(.horizontal, 16)
                    .padding(.top, 24)

                VStack(alignment: .leading, spacing: 5) {
                    Text("CHÀO MỪNG TRỞ LẠI")
                        .font(.system(size: 10, weight: .bold)).tracking(3.2)
                        .foregroundStyle(Color.lavender)
                    Text("Sẵn sàng khám phá?")
                        .font(SasukeFonts.script(29))
                        .foregroundStyle(LinearGradient(colors: [.white, Color(red: 0.72, green: 0.61, blue: 0.94)], startPoint: .top, endPoint: .bottom))
                        .shadow(color: Color.neon.opacity(0.8), radius: 8)
                    Text("Quản lý các mục chức năng trong SASUKE.")
                        .font(.system(size: 12.5)).foregroundStyle(Color(white: 0.86))
                        .padding(.top, 2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 23)

                HStack(spacing: 8) {
                    featureTabButton("FF VN")
                    featureTabButton("FIX BAN")
                }
                .padding(5)
                .background(Color.black.opacity(0.48), in: Capsule())
                .overlay(Capsule().stroke(Color.neon.opacity(0.55), lineWidth: 1))
                .padding(.horizontal, 20)

                if selectedFeatureTab == "FF VN" {
                    VStack(spacing: 12) {
                        featureCard(title: "AIM CỔ", featureKey: "aim-co", isOn: $aimCoEnabled)
                        featureCard(title: "AIMLOCK", featureKey: "aim-lock", isOn: $aimLockEnabled)
                        featureCard(title: "AIMHEAD", featureKey: "aim-head", isOn: $aimHeadEnabled)
                        Text(patchStatus)
                            .font(.system(size: 10))
                            .foregroundStyle(Color.lavender.opacity(0.85))
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 5)
                    }
                    .padding(.horizontal, 18)
                } else {
                    GlowCard(radius: 22) {
                        HStack(spacing: 13) {
                            SharinganView(size: 46)
                            VStack(alignment: .leading, spacing: 5) {
                                Text("FIX BAN")
                                    .font(.system(size: 15, weight: .heavy))
                                    .tracking(1.5)
                                    .foregroundStyle(.white)
                                Text("Chưa có chức năng xử lý được kết nối. Mục này chỉ hiển thị trạng thái, không can thiệp hoặc né hệ thống chống gian lận.")
                                    .font(.system(size: 11))
                                    .foregroundStyle(Color.subText)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            Spacer(minLength: 4)
                            Toggle("FIX BAN", isOn: $fixBanEnabled)
                                .labelsHidden()
                                .tint(.neonPink)
                                .scaleEffect(0.9)
                        }
                        .padding(14)
                        .overlay(alignment: .bottomLeading) {
                            Text(fixBanEnabled ? "ĐANG BẬT HIỂN THỊ" : "ĐANG TẮT")
                                .font(.system(size: 8, weight: .bold))
                                .tracking(1.2)
                                .foregroundStyle(Color.lavender.opacity(0.9))
                                .padding(.leading, 16)
                                .padding(.bottom, 5)
                        }
                    }
                    .padding(.horizontal, 18)
                }

                Text("✦  SASUKE • iOS  ✦")
                    .font(.system(size: 8, weight: .medium))
                    .tracking(3)
                    .foregroundStyle(Color(red: 0.65, green: 0.55, blue: 0.82))
                    .padding(.top, 4)
                    .padding(.bottom, 12)
            }
        }
    }

    private func featureTabButton(_ title: String) -> some View {
        let isSelected = selectedFeatureTab == title
        return Button {
            withAnimation(.spring(response: 0.32, dampingFraction: 0.78)) {
                selectedFeatureTab = title
            }
        } label: {
            Text(title)
                .font(.system(size: 12, weight: .heavy))
                .tracking(1.4)
                .foregroundStyle(isSelected ? .white : Color.subText)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background {
                    if isSelected {
                        Capsule()
                            .fill(LinearGradient(colors: [Color.neon.opacity(0.72), Color.neonPink.opacity(0.48)], startPoint: .leading, endPoint: .trailing))
                            .overlay(Capsule().stroke(Color.white.opacity(0.35), lineWidth: 1))
                            .shadow(color: Color.neon.opacity(0.45), radius: 8)
                    }
                }
        }
        .buttonStyle(.plain)
    }

    private func featureCard(title: String, featureKey: String, isOn: Binding<Bool>) -> some View {
        GlowCard(radius: 22) {
            HStack(spacing: 12) {
                SharinganView(size: 42)
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.system(size: 14, weight: .heavy))
                        .tracking(1.2)
                        .foregroundStyle(.white)
                    Text("Cấu hình nội bộ SASUKE")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(Color.subText)
                    Text("Không tác động đến Free Fire")
                        .font(.system(size: 9))
                        .foregroundStyle(Color.lavender.opacity(0.72))
                    Text(SASUKEFeatureAssetCatalog.summary(for: featureKey))
                        .font(.system(size: 8, weight: .medium))
                        .foregroundStyle(Color.lavender.opacity(0.62))
                        .lineLimit(2)
                }
                Spacer(minLength: 4)
                Toggle(title, isOn: isOn)
                    .labelsHidden()
                    .tint(.neonPink)
                    .scaleEffect(0.9)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 13)
        }
        .onChange(of: isOn.wrappedValue) { _, enabled in
            do {
                try SASUKEFeaturePatchAPI.set(featureKey, enabled: enabled)
                patchStatus = enabled
                    ? "Đã áp dụng cấu hình nội bộ: " + title
                    : "Đã khôi phục cấu hình trước đó: " + title
            } catch {
                isOn.wrappedValue = !enabled
                patchStatus = "Lỗi cập nhật cấu hình: " + error.localizedDescription
            }
        }
    }
}

// MARK: - Settings

struct SettingsView: View {
    let keyEnd: Date?

    var body: some View {
        VStack(spacing: 18) {
            Text("CÀI ĐẶT")
                .font(.system(size: 27, weight: .bold, design: .serif)).italic()
                .foregroundStyle(.white)
                .shadow(color: .neon, radius: 9)
                .padding(.top, 34)

            Link(destination: URL(string: "https://zalo.me/84362627341")!) {
                GlowCard(radius: 24) {
                    HStack(spacing: 14) {
                        IconBadge(name: "message.fill")
                        VStack(alignment: .leading, spacing: 5) {
                            Text("ZALO ADMIN")
                                .font(.system(size: 10, weight: .bold)).tracking(2)
                                .foregroundStyle(Color.lavender)
                            Text("Mờ TịnhVN")
                                .font(.system(size: 17, weight: .bold))
                                .foregroundStyle(.white)
                        }
                        Spacer()
                        Image(systemName: "arrow.up.right")
                            .foregroundStyle(Color.neonPink)
                    }
                    .padding(.horizontal, 14).frame(minHeight: 82)
                }
            }
            .buttonStyle(.plain)

            GlowCard(radius: 24) {
                HStack(spacing: 14) {
                    IconBadge(name: "key.fill")
                    VStack(alignment: .leading, spacing: 8) {
                        Text("THỜI HẠN KEY")
                            .font(.system(size: 10, weight: .bold)).tracking(2)
                            .foregroundStyle(Color.lavender)
                        if let keyEnd {
                            TimelineView(.periodic(from: .now, by: 1)) { timeline in
                                let remaining = max(0, Int(keyEnd.timeIntervalSince(timeline.date)))
                                if remaining == 0 {
                                    Text("KEY ĐÃ HẾT HẠN")
                                        .font(.system(size: 15, weight: .heavy))
                                        .foregroundStyle(.red)
                                } else {
                                    let days = remaining / 86_400
                                    let hours = (remaining % 86_400) / 3_600
                                    let minutes = (remaining % 3_600) / 60
                                    let seconds = remaining % 60
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text("Còn \(days) ngày \(String(format: "%02d:%02d:%02d", hours, minutes, seconds))")
                                            .font(.system(size: 17, weight: .heavy, design: .rounded))
                                            .monospacedDigit().foregroundStyle(Color.lavender)
                                        Text("Hết hạn: " + keyEnd.formatted(date: .long, time: .shortened))
                                            .font(.system(size: 11)).foregroundStyle(Color.subText)
                                    }
                                }
                            }
                        } else {
                            Text("Máy chủ chưa trả về ngày hết hạn KEY")
                                .font(.system(size: 12)).foregroundStyle(Color.subText)
                        }
                    }
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 14).padding(.vertical, 14)
            }
            Spacer()
        }
        .padding(.horizontal, 20)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }
}

// MARK: - Tab bar

struct TabBar: View {
    @Binding var selection: AppTab
    var onChange: (AppTab) -> Void
    @Namespace private var ns

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 28, style: .continuous)
        HStack(spacing: 0) {
            ForEach(AppTab.allCases, id: \.self) { t in
                let on = selection == t
                Button {
                    guard !on else { return }
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.75)) { selection = t }
                    onChange(t)
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: t.icon).font(.system(size: 20))
                            .shadow(color: on ? .neonPink : .clear, radius: 8)
                        Text(t.title).font(.system(size: 10.5, weight: .medium))
                    }
                    .foregroundStyle(on ? Color.neonPink : Color(red: 0.80, green: 0.72, blue: 0.92))
                    .frame(maxWidth: .infinity).padding(.vertical, 8)
                    .background {
                        if on {
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .fill(Color.neon.opacity(0.18))
                                .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(Color.neon.opacity(0.35)))
                                .overlay(alignment: .bottom) {
                                    Capsule().fill(Color.neonPink).frame(width: 24, height: 2.5)
                                        .shadow(color: .neonPink, radius: 5).padding(.bottom, 3)
                                }
                                .matchedGeometryEffect(id: "sel", in: ns)
                        }
                    }
                    .scaleEffect(on ? 1.04 : 1)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(5)
        .background(Color(red: 0.07, green: 0.03, blue: 0.14).opacity(0.82), in: shape)
        .overlay(shape.stroke(Color.neon.opacity(0.55), lineWidth: 1))
        .shadow(color: Color.neon.opacity(0.3), radius: 10, y: -2)
        .padding(.horizontal, 6).padding(.bottom, 2)
    }
}

#Preview { SasukeRootView().preferredColorScheme(.dark) }
