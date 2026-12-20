import SwiftUI
import Combine
import UIKit

@main
struct UndetectedApp: App {
    var body: some Scene { WindowGroup { Dashboard().preferredColorScheme(.dark).tint(.yellow) } }
}

struct Dashboard: View {
    var body: some View {
        TabView {
            NavigationStack { Home() }.tabItem { Label("Home", systemImage: "house.fill") }
            NavigationStack { Profiles() }.tabItem { Label("Profiles", systemImage: "slider.horizontal.3") }
            NavigationStack { Trainer() }.tabItem { Label("Training", systemImage: "scope") }
        }
    }
}

struct Home: View {
    @Environment(\.openURL) private var openURL
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Image(systemName: "scope").font(.system(size: 52, weight: .bold)).foregroundStyle(.yellow)
                Text("UNDETECTED").font(.system(size: 36, weight: .black, design: .monospaced)).minimumScaleFactor(0.5)
                Text("INDEPENDENT GAMING COMPANION").font(.caption.monospaced()).foregroundStyle(.yellow)
                VStack(alignment: .leading, spacing: 12) {
                    Label("Device: \(UIDevice.current.model)", systemImage: "iphone")
                    Label("iOS \(UIDevice.current.systemVersion)", systemImage: "gear")
                    Label("App version 1.0", systemImage: "info.circle")
                    Label("Local training and profiles", systemImage: "checkmark.shield")
                }.padding().frame(maxWidth: .infinity, alignment: .leading).background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 18))
                Button { if let url = URL(string: "https://apps.apple.com/app/id1330123889") { openURL(url) } } label: { Label("PUBG MOBILE on App Store", systemImage: "arrow.up.right").frame(maxWidth: .infinity).padding(8) }.buttonStyle(.borderedProminent).tint(.yellow).foregroundStyle(.black)
                Text("Independent app. Not affiliated with PUBG MOBILE. No game modification or in-game overlay.").font(.footnote).foregroundStyle(.secondary)
            }.padding(24)
        }.background(Color.black).navigationTitle("Control center").navigationBarTitleDisplayMode(.inline)
    }
}

struct Profiles: View {
    @AppStorage("camera") private var camera = 100.0
    @AppStorage("ads") private var ads = 80.0
    @AppStorage("gyro") private var gyro = 200.0
    var body: some View {
        Form {
            Section("Personal reference settings") {
                setting("Camera", value: $camera, range: 0...300)
                setting("ADS", value: $ads, range: 0...300)
                setting("Gyroscope", value: $gyro, range: 0...400)
            }
            Section {
                Button("Copy profile") { UIPasteboard.general.string = "Camera: \(Int(camera))\nADS: \(Int(ads))\nGyroscope: \(Int(gyro))" }
                Button("Reset profile", role: .destructive) { camera = 100; ads = 80; gyro = 200 }
            } footer: { Text("Saved locally. Enter your preferred settings manually in the game. Values are personal notes, not verified game presets.") }
        }.navigationTitle("Sensitivity")
    }
    func setting(_ title: String, value: Binding<Double>, range: ClosedRange<Double>) -> some View {
        VStack(alignment: .leading) {
            HStack { Text(title); Spacer(); Text("\(Int(value.wrappedValue))").monospacedDigit().foregroundStyle(.yellow) }
            Slider(value: value, in: range, step: 1)
        }
    }
}

struct Trainer: View {
    @State private var score = 0
    @State private var misses = 0
    @State private var remaining = 30
    @State private var running = false
    @State private var target = CGPoint(x: 0.5, y: 0.5)
    @State private var deadline = Date()
    @AppStorage("bestScore") private var best = 0
    private let timer = Timer.publish(every: 0.1, on: .main, in: .common).autoconnect()
    var body: some View {
        VStack(spacing: 16) {
            HStack { metric("HITS", score); metric("TIME", remaining); metric("BEST", best) }
            GeometryReader { geo in
                ZStack {
                    RoundedRectangle(cornerRadius: 18).fill(.white.opacity(0.07)).onTapGesture { if running { misses += 1 } }
                    if running {
                        Button { score += 1; target = CGPoint(x: Double.random(in: 0.12...0.88), y: Double.random(in: 0.12...0.88)) } label: {
                            Image(systemName: "scope").font(.system(size: 38, weight: .bold)).foregroundStyle(.black).frame(width: 54, height: 54).background(.yellow, in: Circle())
                        }.buttonStyle(.plain).position(x: 28 + max(0, geo.size.width - 56) * target.x, y: 28 + max(0, geo.size.height - 56) * target.y)
                    } else { Text("Tap the targets in 30 seconds").foregroundStyle(.secondary).padding() }
                }
            }.frame(minHeight: 220)
            Text("Accuracy: \(score + misses == 0 ? 0 : Int(Double(score) / Double(score + misses) * 100))%")
            Button(running ? "End session" : "Start training") { if running { finish() } else { score = 0; misses = 0; remaining = 30; deadline = Date().addingTimeInterval(30); running = true } }.buttonStyle(.borderedProminent).tint(.yellow).foregroundStyle(.black)
        }.padding().navigationTitle("Aim trainer").onReceive(timer) { _ in
            if running { remaining = max(0, Int(ceil(deadline.timeIntervalSinceNow))); if remaining == 0 { finish() } }
        }.onDisappear { if running { finish() } }
    }
    func finish() { running = false; best = max(best, score) }
    func metric(_ label: String, _ value: Int) -> some View {
        VStack { Text(label).font(.caption.monospaced()); Text("\(value)").font(.title.bold().monospacedDigit()).foregroundStyle(.yellow) }.frame(maxWidth: .infinity)
    }
}
