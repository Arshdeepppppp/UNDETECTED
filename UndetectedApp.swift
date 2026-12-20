import SwiftUI
import UIKit
import Combine

private let accent = Color(red: 0.96, green: 0.92, blue: 0.08)
@main struct UndetectedApp: App {
    var body: some Scene { WindowGroup { Dashboard().preferredColorScheme(.dark) } }
}
struct Dashboard: View {
    @AppStorage("mode") private var mode = "TDM"
    @AppStorage("radius") private var radius = 36.0
    @AppStorage("speed") private var speed = 1.0
    @AppStorage("labels") private var labels = true
    @AppStorage("items") private var items = true
    @AppStorage("alerts") private var alerts = true
    @AppStorage("recoil") private var recoil = 0.3
    @AppStorage("best") private var best = 0
    @State private var training = false
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    HStack { Image(systemName: "scope").font(.system(size: 42)); VStack(alignment: .leading) { Text("UNDETECTED").font(.system(size: 28, weight: .black, design: .monospaced)); Text("V2.0 / OFFLINE TRAINING LAB").font(.caption.monospaced()) } }.foregroundStyle(accent)
                    Text("Independent simulator • No live game connection").font(.caption).foregroundStyle(.secondary)
                    panel("PRACTICE MODE") {
                        Picker("Mode", selection: $mode) { ForEach(["WOW", "TDM", "Classic"], id: \.self) { Text($0) } }.pickerStyle(.segmented)
                        Text(mode == "WOW" ? "Static accuracy drills" : mode == "TDM" ? "Fast moving targets" : "Moving targets and timed hazard drills").font(.caption).foregroundStyle(.secondary)
                    }
                    panel("TRAINING SETTINGS") {
                        Text("Target radius: \(Int(radius)) pt"); Slider(value: $radius, in: 16...55)
                        Text("Target speed: \(speed, specifier: "%.1f")x"); Slider(value: $speed, in: 0.5...2.0, step: 0.1)
                        Text("Simulated recoil: \(Int(recoil * 100))%"); Slider(value: $recoil, in: 0...1)
                        Toggle("Target labels", isOn: $labels)
                        Toggle("Practice item markers", isOn: $items)
                        Toggle("Simulated hazard alerts", isOn: $alerts)
                    }
                    panel("SESSION") { Text("Personal best: \(best) hits"); Text("iOS \(UIDevice.current.systemVersion)").foregroundStyle(.secondary) }
                    Button { training = true } label: { Label("START TRAINING", systemImage: "play.fill").font(.headline).frame(maxWidth: .infinity).padding().background(accent, in: RoundedRectangle(cornerRadius: 12)).foregroundStyle(.black) }
                }.padding()
            }.background(Color.black).tint(accent)
            .fullScreenCover(isPresented: $training) { Arena(mode: mode, radius: radius, speed: speed, labels: labels, items: items, alerts: alerts, recoil: recoil, best: $best) }
        }
    }
    private func panel<C: View>(_ title: String, @ViewBuilder content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 12) { Text(title).font(.caption.bold().monospaced()).foregroundStyle(accent); content() }.frame(maxWidth: .infinity, alignment: .leading).padding().background(Color.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 14))
    }
}
struct Arena: View {
    let mode: String; let radius: Double; let speed: Double; let labels: Bool; let items: Bool; let alerts: Bool; let recoil: Double
    @Binding var best: Int
    @Environment(\.dismiss) private var dismiss
    @State private var hits = 0
    @State private var shots = 0
    @State private var elapsed = 0.0
    @State private var phase = 0.0
    @State private var shift = 0.0
    @State private var seed = 0.4
    @State private var reactionStart = Date()
    @State private var totalReaction = 0.0
    private let timer = Timer.publish(every: 0.05, on: .main, in: .common).autoconnect()
    var body: some View {
        VStack(spacing: 12) {
            HStack { Button("Exit") { finish() }; Spacer(); Text("\(mode) / PRACTICE").font(.headline.monospaced()); Spacer(); Text("\(max(0, Int(ceil(30-elapsed))))s").monospacedDigit() }.foregroundStyle(accent)
            HStack { Text("HITS \(hits)"); Spacer(); Text("ACC \(shots == 0 ? 0 : hits * 100 / shots)%") }.font(.caption.monospaced())
            GeometryReader { geo in
                let x = geo.size.width * (0.5 + 0.28 * sin(phase + seed * 6))
                let y = geo.size.height * (0.5 + 0.26 * cos(phase * 0.72 + seed * 4)) + shift
                ZStack {
                    RoundedRectangle(cornerRadius: 16).fill(Color(white: 0.08))
                    Path { p in for i in 1..<8 { let f = CGFloat(i)/8; p.move(to: CGPoint(x: geo.size.width*f,y: 0)); p.addLine(to: CGPoint(x: geo.size.width*f,y: geo.size.height)); p.move(to: CGPoint(x: 0,y: geo.size.height*f)); p.addLine(to: CGPoint(x: geo.size.width,y: geo.size.height*f)) } }.stroke(.white.opacity(0.08))
                    if items { Image(systemName: "shippingbox.fill").foregroundStyle(.cyan).position(x: geo.size.width*0.18, y: geo.size.height*0.76) }
                    if elapsed < 30 {
                        VStack(spacing: 3) { if labels { Text("BOT • 100 HP").font(.caption2.monospaced()).foregroundStyle(accent) }; ZStack { Circle().strokeBorder(accent, lineWidth: 3); Circle().fill(accent.opacity(0.2)); Circle().fill(accent).frame(width: 9,height: 9) }.frame(width: radius*2,height: radius*2) }.position(x: x,y: y).allowsHitTesting(false)
                    } else { VStack { Text("SESSION COMPLETE").font(.title2.bold()).foregroundStyle(accent); Text("Average reaction: \(hits == 0 ? 0 : Int(totalReaction / Double(hits) * 1000)) ms"); Text("Best: \(best)"); Button("DONE") { finish() }.buttonStyle(.borderedProminent).tint(accent).foregroundStyle(.black) } }
                    if alerts && mode == "Classic" && elapsed < 30 && Int(elapsed) % 9 >= 7 { VStack { Label("SIMULATED GRENADE ALERT", systemImage: "exclamationmark.triangle.fill").font(.caption.bold()).foregroundStyle(.orange); Spacer() }.padding() }
                }.clipShape(RoundedRectangle(cornerRadius: 16)).contentShape(Rectangle())
                .gesture(SpatialTapGesture().onEnded { tap in
                    guard elapsed < 30 else { return }; shots += 1
                    let dx = tap.location.x - x; let dy = tap.location.y - y
                    if hypot(dx,dy) <= radius { hits += 1; totalReaction += Date().timeIntervalSince(reactionStart); reactionStart = Date(); seed = Double.random(in: 0...1); if hits > best { best = hits } }
                    shift = -recoil * 28
                })
            }
            Text("Tap the target. All objects are simulated.").font(.caption).foregroundStyle(.secondary)
        }.padding().background(.black).onReceive(timer) { _ in
            guard elapsed < 30 else { return }; elapsed += 0.05
            if mode != "WOW" { phase += 0.05 * speed * (mode == "TDM" ? 2.6 : 1.3) }
            shift *= 0.78
        }
    }
    private func finish() { best = max(best,hits); dismiss() }
}
