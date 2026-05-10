import SwiftUI
import AVFoundation
import UIKit

struct LearnPage: View {
    @StateObject private var audio = AudioHub()

    var body: some View {
        ZStack {
            // Water background
            Image("backround")
                .resizable()
                .scaledToFill()
                .ignoresSafeArea()

            // Soft blue gradient overlay for readability
            LinearGradient(
                colors: [Color.black.opacity(0.20), Color.blue.opacity(0.15), Color.black.opacity(0.15)],
                startPoint: .top, endPoint: .bottom
            )
            .ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    // Header
                    VStack(spacing: 6) {
                        Text("Learn")
                            .font(.system(size: 34, weight: .heavy, design: .rounded))
                            .foregroundStyle(.white)
                            .shadow(radius: 8)
                        Text("Explore species, calls, and where to spot them")
                            .font(.callout.weight(.semibold))
                            .foregroundStyle(.white.opacity(0.9))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 8)

                    // Humpback
                    SpeciesCard(
                        bannerIcon: "humpback_icon",
                        title: "Humpback Whales",
                        tint: .blue,
                        audioAction: { audio.play(name: "humpback_call", ext: "mp3") },
                        stopAction: { audio.stop() },
                        isPlaying: audio.isPlaying,
                        content: {
                            InfoRow(title: "Overview", text: "Large baleen whales famous for breaches and complex songs voiced mostly by males.")
                            InfoRow(title: "Size & ID", text: "12–16 m (40–52 ft), 25–40 tonnes. Long pectoral fins (up to 1/3 body), knobby tubercles, unique fluke patterns.")
                            InfoRow(title: "Diet & Feeding", text: "Krill and small schooling fish (herring, capelin, sand lance). Cooperative bubble-net feeding is common in SE Alaska & BC.")
                            InfoRow(title: "Migration", text:
"Summer feeding: Alaska, British Columbia, North Pacific.\nWinter breeding/calving: Hawaiʻi, Mexico (Baja/Revillagigedo), and Japan.\nRound trips can exceed 8,000 km (5,000 mi).")
                            InfoRow(title: "Social", text: "Mostly solitary or in short-lived groups; mother-calf bond ~1 year.")
                            InfoRow(title: "Behavior", text: "Breaches, tail/pectoral slaps, lunges; songs last 20+ minutes and evolve through the season.")
                            InfoRow(title: "When & Where to Look", text: "Late spring–early fall: Inside Passage, Glacier Bay, Sitka Sound, Haida Gwaii, outer Vancouver Island.")

                            CallVisualsCard(
                                title: "Photo Highlights — Humpbacks",
                                imageNames: ["humpback_photo_1", "humpback_photo_2"],
                                captions: ["Breaching humpback (pectoral fins visible)", "Mother with calf near the surface"]
                            )

                            Divider().overlay(.white.opacity(0.15)).padding(.vertical, 2)

                            VisitorTips(
                                items: [
                                    "Watch for blows and fluke patterns to ID individuals.",
                                    "Feeding hotspots often have birds circling and bait balls.",
                                    "Keep 100 m+ distance; never cut across a whale’s travel path."
                                ],
                                icon: "binoculars"
                            )
                            KidFacts(color: .blue.opacity(0.18), facts: [
                                "Humpbacks can hold their breath for 10–30 minutes.",
                                "Their songs can travel for kilometers underwater!",
                                "Each tail (fluke) pattern is unique—like a fingerprint."
                            ])
                        }
                    )

                    // Orca
                    SpeciesCard(
                        bannerIcon: "orca_icon",
                        title: "Orca (Killer Whales)",
                        tint: .black,
                        audioAction: { audio.play(name: "orca_call", ext: "mp3") },
                        stopAction: { audio.stop() },
                        isPlaying: audio.isPlaying,
                        content: {
                            InfoRow(title: "Overview", text: "Top social predators; technically the largest dolphin species.")
                            InfoRow(title: "Ecotypes (BC/WA)", text:
"• Northern & Southern Resident: salmon specialists, stable family pods.\n• Bigg’s (Transient): hunt seals/porpoises/whales; stealthy, smaller groups.\n• Offshore: roam far offshore; often prey on sharks & large fish.")
                            InfoRow(title: "Size & ID", text: "Males up to 8 m (26 ft) with tall dorsal fins; females smaller with curved fins. Black-white pattern; saddle patch aids ID.")
                            InfoRow(title: "Diet & Hunting", text: "Coordinated group tactics; Residents target Chinook runs; Bigg’s use silent shoreline approaches.")
                            InfoRow(title: "Movements", text:
"Residents track salmon across the Salish Sea & coastal BC (not true long-distance migrants). Bigg’s range widely along the West Coast following marine mammals.")
                            InfoRow(title: "Social", text: "Matriarchal families; calves remain with mothers. Pods have unique call dialects.")
                            InfoRow(title: "Behavior", text: "Spyhops, tail slaps, porpoising; breaches during social bouts.")
                            InfoRow(title: "Where to See Them", text: "Haro Strait & San Juan Islands, Johnstone Strait, Telegraph Cove, outer Vancouver Island.")

                            CallVisualsCard(
                                title: "Photo Highlights — Orcas",
                                imageNames: ["orca_photo_1", "orca_photo_2"],
                                captions: ["Breaching orcas in coastal waters", "Pair cruising beneath the surface"]
                            )

                            Divider().overlay(.white.opacity(0.15)).padding(.vertical, 2)

                            VisitorTips(
                                items: [
                                    "If porpoises scatter or gulls lift, scan for Bigg’s orcas.",
                                    "Give extra room near seal haul-outs—predation can happen fast.",
                                    "Neutral engines when whales approach; never chase or leapfrog pods."
                                ],
                                icon: "sailboat"
                            )
                            KidFacts(color: .black.opacity(0.15), facts: [
                                "Orcas sleep with half their brain at a time.",
                                "Each family has a ‘dialect’—their own set of calls.",
                                "Orcas are dolphins, not true whales."
                            ])
                        }
                    )

                    NavigationLink("About Us & Legal") { AboutPage() }
                        .buttonStyle(.borderedProminent)
                        .tint(.white.opacity(0.9))
                        .foregroundStyle(.black)
                        .buttonBorderShape(.roundedRectangle(radius: 12))
                }
                .padding(.horizontal)
                .padding(.bottom, 28)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarBackground(Color.black.opacity(0.15), for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
    }
}

//
// MARK: - Reusable Views
//

private struct SpeciesCard<Content: View>: View {
    let bannerIcon: String
    let title: String
    let tint: Color
    let audioAction: () -> Void
    let stopAction: () -> Void
    let isPlaying: Bool
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                Image(bannerIcon)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 60, height: 60)
                    .shadow(radius: 3)

                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.system(.title3, design: .rounded).weight(.bold))
                        .foregroundStyle(.white)
                        .shadow(radius: 6)

                    // UPDATED: Play/Stop buttons with orange-circle waveform
                    HStack(spacing: 10) {
                        Button(action: audioAction) {
                            HStack(spacing: 8) {
                                ZStack {
                                    Circle()
                                        .fill(Color.orange)
                                        .frame(width: 26, height: 26)
                                    Image(systemName: "waveform")
                                        .resizable()
                                        .scaledToFit()
                                        .frame(width: 14, height: 14)
                                        .foregroundColor(.white)
                                }
                                Text("Play Call")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundColor(.white)
                            }
                            .padding(.vertical, 6)
                            .padding(.horizontal, 10)
                            .background(Color.blue.opacity(0.85), in: Capsule())
                        }

                        if isPlaying {
                            Button(action: stopAction) {
                                HStack(spacing: 8) {
                                    Image(systemName: "stop.fill")
                                        .foregroundStyle(.white)
                                    Text("Stop")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.white)
                                }
                                .padding(.vertical, 6)
                                .padding(.horizontal, 10)
                                .background(Color.red.opacity(0.85), in: Capsule())
                            }
                        }
                    }
                }
                Spacer()
            }
            .padding(.bottom, 2)

            DisclosureGroup {
                content
                    .padding(.top, 6)
            } label: {
                Label("Deep Dive", systemImage: "chevron.down.circle")
                    .font(.headline)
                    .foregroundStyle(.white.opacity(0.95))
            }
            .tint(.white)
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay(
                    RoundedRectangle(cornerRadius: 18)
                        .strokeBorder(.white.opacity(0.18), lineWidth: 1)
                )
        )
    }
}

private struct InfoRow: View {
    let title: String
    let text: String
    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Circle().frame(width: 6, height: 6)
                .foregroundStyle(.white.opacity(0.7))
                .padding(.top, 7)
            VStack(alignment: .leading, spacing: 2) {
                Text(title + ":")
                    .font(.system(.body, design: .rounded).weight(.semibold))
                    .foregroundStyle(.white)
                Text(text)
                    .foregroundStyle(.white.opacity(0.9))
            }
        }
    }
}

private struct VisitorTips: View {
    let items: [String]
    let icon: String
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Visitor Tips", systemImage: icon)
                .font(.system(.headline, design: .rounded))
                .foregroundStyle(.white)
            ForEach(items, id: \.self) { tip in
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "checkmark.seal.fill")
                    Text(tip)
                }
                .foregroundStyle(.white.opacity(0.9))
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(.white.opacity(0.15)))
        )
    }
}

private struct KidFacts: View {
    let color: Color
    let facts: [String]
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Fun Facts for Kids", systemImage: "sparkles")
                .font(.system(.headline, design: .rounded))
            ForEach(facts, id: \.self) { f in
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "star.fill")
                    Text(f)
                }
            }
        }
        .foregroundStyle(.white)
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(color.blendMode(.overlay))
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14))
        )
    }
}

private struct CallVisualsCard: View {
    let title: String
    let imageNames: [String]
    let captions: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(title, systemImage: "photo.on.rectangle.angled")
                .font(.system(.headline, design: .rounded))
                .foregroundStyle(.white)

            TabView {
                ForEach(Array(zip(imageNames.indices, imageNames)), id: \.0) { idx, name in
                    VStack(spacing: 8) {
                        if let ui = UIImage(named: name) {
                            Image(uiImage: ui)
                                .resizable()
                                .scaledToFill()
                                .frame(maxWidth: .infinity)
                                .frame(height: 210)
                                .clipped()
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                                .overlay(RoundedRectangle(cornerRadius: 12).stroke(.white.opacity(0.2)))
                        } else {
                            MissingAssetPlaceholder(name: name)
                        }
                        if idx < captions.count {
                            Text(captions[idx])
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.9))
                        }
                    }
                    .padding(.horizontal, 2)
                }
            }
            .frame(height: 260)
            .tabViewStyle(.page(indexDisplayMode: .automatic))
            .indexViewStyle(.page)
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(.white.opacity(0.15)))
        )
    }
}

private struct MissingAssetPlaceholder: View {
    let name: String
    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: "photo").font(.largeTitle)
            Text("Add image named “\(name)” to Assets").font(.caption)
        }
        .foregroundStyle(.white.opacity(0.9))
        .frame(maxWidth: .infinity, minHeight: 210)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

//
// MARK: - Audio Player Helper
//
@MainActor
final class AudioHub: NSObject, ObservableObject, AVAudioPlayerDelegate {
    private var player: AVAudioPlayer?
    @Published var isPlaying = false

    func play(name: String, ext: String) {
        guard let url = Bundle.main.url(forResource: name, withExtension: ext) else { return }
        do {
            player = try AVAudioPlayer(contentsOf: url)
            player?.delegate = self
            player?.prepareToPlay()
            player?.play()
            isPlaying = true
        } catch {
            print("Audio error:", error)
            isPlaying = false
            player = nil
        }
    }

    func stop() {
        player?.stop()
        player = nil
        isPlaying = false
    }

    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        self.player = nil
        self.isPlaying = false
    }

    func audioPlayerDecodeErrorDidOccur(_ player: AVAudioPlayer, error: Error?) {
        self.player = nil
        self.isPlaying = false
    }
}
