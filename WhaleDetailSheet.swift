import SwiftUI
import MapKit
import CoreLocation

/// Full-screen detail sheet for a whale sighting.
/// Shows large photo, behaviors, source link, mini map, and similar nearby sightings.
struct WhaleDetailSheet: View {
    @EnvironmentObject var store: WhaleStore
    @Environment(\.dismiss) private var dismiss

    let whale: Whale

    /// Called when user taps a similar sighting — flies map to that pin and dismisses
    var onSelectSimilar: (Whale) -> Void

    @State private var showShareSheet = false
    @State private var shareItems: [Any] = []

    // MARK: - Nearby / similar

    private var similarSightings: [Whale] {
        store.whales
            .filter { $0.id != whale.id && $0.species == whale.species }
            .sorted {
                distance(from: whale, to: $0) < distance(from: whale, to: $1)
            }
            .prefix(5)
            .map { $0 }
    }

    private func distance(from a: Whale, to b: Whale) -> Double {
        let locA = CLLocation(latitude: a.latitude, longitude: a.longitude)
        let locB = CLLocation(latitude: b.latitude, longitude: b.longitude)
        return locA.distance(from: locB)
    }

    private func distanceText(_ other: Whale) -> String {
        let km = distance(from: whale, to: other) / 1000
        if km < 1 { return "<1 km away" }
        if km < 100 { return String(format: "%.0f km away", km) }
        return String(format: "%.0f km away", km)
    }

    // MARK: - Mini map region

    private var mapRegion: MKCoordinateRegion {
        MKCoordinateRegion(
            center: whale.coordinate,
            span: MKCoordinateSpan(latitudeDelta: 0.18, longitudeDelta: 0.18)
        )
    }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {

                    // ── Hero photo or species gradient ──────────────────
                    heroSection
                        .frame(maxWidth: .infinity)

                    // ── Content ─────────────────────────────────────────
                    VStack(alignment: .leading, spacing: 20) {

                        // Title block
                        VStack(alignment: .leading, spacing: 6) {
                            if let iname = whale.individualName {
                                HStack(spacing: 6) {
                                    Image(systemName: "person.crop.circle.fill")
                                        .foregroundStyle(.blue)
                                    Text(iname)
                                        .font(.system(size: 15, weight: .bold, design: .rounded))
                                        .foregroundStyle(.blue)
                                }
                            }
                            Text(whale.name)
                                .font(.system(size: 22, weight: .bold, design: .rounded))
                                .foregroundStyle(.primary)
                                .fixedSize(horizontal: false, vertical: true)

                            HStack(spacing: 8) {
                                SpeciesPill(text: whale.tagText, colorKey: whale.tagColorKey)
                                if let area = whale.area, !area.isEmpty {
                                    Text(area)
                                        .font(.footnote.weight(.semibold))
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)
                                }
                            }

                            Text("Spotted \(whale.date)")
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(.secondary)

                            if let status = whale.seasonalStatus {
                                Text("Seasonal range: \(status)")
                                    .font(.footnote.weight(.semibold))
                                    .foregroundStyle(.secondary)
                            }

                            if whale.notable == true {
                                Text("Unusual sighting")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(Color.orange, in: Capsule())
                            }
                        }

                        // ── Follow button — named whales use individualId, others use whale id ──
                        let followId = (whale.individualId ?? "").isEmpty ? "whale_\(whale.id)" : whale.individualId!
                        let followLabel = whale.individualName ?? whale.name
                        FollowButton(individualId: followId, displayName: followLabel)
                            .environmentObject(store)

                        Divider()

                        // ── Behaviors ───────────────────────────────────
                        if !whale.behaviors.isEmpty {
                            VStack(alignment: .leading, spacing: 10) {
                                SectionLabel(icon: "waveform.path.ecg", title: "Behaviors")
                                FlowLayout(spacing: 8) {
                                    ForEach(whale.behaviors, id: \.self) { behavior in
                                        BehaviorPill(text: behavior)
                                    }
                                }
                            }
                        }

                        Divider()

                        // ── Mini map ────────────────────────────────────
                        VStack(alignment: .leading, spacing: 10) {
                            SectionLabel(icon: "map.fill", title: "Location")

                            Map(initialPosition: .region(mapRegion)) {
                                Annotation("", coordinate: whale.coordinate) {
                                    Image(whale.pinImageName)
                                        .resizable()
                                        .scaledToFit()
                                        .frame(width: 32, height: 32)
                                        .shadow(radius: 3)
                                }
                            }
                            .frame(height: 180)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .stroke(Color(uiColor: .separator), lineWidth: 1)
                            )
                            .allowsHitTesting(false) // preview only

                            Text(String(format: "%.4f°, %.4f°", whale.latitude, whale.longitude))
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                        }

                        // ── Similar sightings ───────────────────────────
                        if !similarSightings.isEmpty {
                            Divider()
                            VStack(alignment: .leading, spacing: 10) {
                                SectionLabel(icon: "mappin.and.ellipse", title: "Similar sightings nearby")
                                VStack(spacing: 8) {
                                    ForEach(similarSightings) { similar in
                                        Button {
                                            dismiss()
                                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                                                onSelectSimilar(similar)
                                            }
                                        } label: {
                                            SimilarSightingRow(whale: similar, distanceText: distanceText(similar))
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                        }

                        Color.clear.frame(height: 20)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 20)
                }
                // iPad max width
                .frame(maxWidth: 600)
                .frame(maxWidth: .infinity)
            }
            .navigationTitle(whale.tagText)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(.secondary)
                            .frame(width: 28, height: 28)
                            .background(Color(uiColor: .systemFill), in: Circle())
                    }
                    .buttonStyle(.plain)
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        shareItems = buildShareItems()
                        showShareSheet = true
                    } label: {
                        Image(systemName: "square.and.arrow.up")
                            .font(.system(size: 15, weight: .semibold))
                    }
                }
            }
        }
        .sheet(isPresented: $showShareSheet) {
            ShareSheet(items: shareItems)
        }
    }

    // MARK: - Hero

    @ViewBuilder
    private var heroSection: some View {
        if let url = whale.photoImageURL {
            AsyncImage(url: url) { phase in
                switch phase {
                case .success(let image):
                    image
                        .resizable()
                        .scaledToFill()
                        .frame(maxWidth: .infinity)
                        .frame(height: 280)
                        .clipped()
                case .empty:
                    speciesGradient.frame(height: 280).overlay(ProgressView().tint(.white))
                default:
                    speciesGradient.frame(height: 280)
                }
            }
        } else {
            speciesGradient
                .frame(height: 200)
                .overlay(
                    Image(whale.pinImageName)
                        .resizable()
                        .scaledToFit()
                        .frame(height: 90)
                        .shadow(color: .black.opacity(0.20), radius: 8, x: 0, y: 4)
                )
        }
    }

    private var speciesGradient: some View {
        LinearGradient(
            colors: gradientColors,
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    private var gradientColors: [Color] {
        switch whale.tagColorKey {
        case "red":    return [Color(red: 0.55, green: 0.10, blue: 0.10), Color(red: 0.85, green: 0.20, blue: 0.20)]
        case "purple": return [Color(red: 0.18, green: 0.10, blue: 0.45), Color(red: 0.35, green: 0.20, blue: 0.80)]
        case "blue":   return [Color(red: 0.05, green: 0.20, blue: 0.55), Color(red: 0.10, green: 0.45, blue: 0.90)]
        default:       return [Color(red: 0.15, green: 0.30, blue: 0.50), Color(red: 0.25, green: 0.50, blue: 0.75)]
        }
    }

    // MARK: - Share

    private func buildShareItems() -> [Any] {
        var items: [Any] = []
        let text = """
🐋 \(whale.name)
Species: \(whale.species)
\(whale.area.map { "Area: \($0)" } ?? "")
Date: \(whale.date)
\(whale.behaviors.isEmpty ? "" : "Behaviors: \(whale.behaviors.joined(separator: ", "))")
Spotted on Whale Tracker 🌊
"""
        items.append(text)
        return items
    }
}

// MARK: - Follow Button

private struct FollowButton: View {
    @EnvironmentObject var store: WhaleStore
    let individualId: String
    var displayName: String = ""

    @State private var justFollowed = false

    private var isFollowed: Bool { store.isFollowed(id: individualId) }

    private var label: String {
        displayName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? individualId : displayName
    }

    var body: some View {
        VStack(spacing: 10) {
            Button {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.70)) {
                    if isFollowed {
                        store.unfollow(id: individualId)
                        justFollowed = false
                    } else {
                        store.follow(id: individualId)
                        justFollowed = true
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                    }
                }
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: isFollowed ? "star.fill" : "star")
                        .font(.system(size: 17, weight: .semibold))
                        .symbolEffect(.bounce, value: justFollowed)
                    Text(isFollowed ? "Following" : "Follow This Whale")
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                }
                .foregroundStyle(isFollowed ? Color(red: 0.10, green: 0.10, blue: 0.10) : .white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(
                    isFollowed
                        ? Color(red: 1.00, green: 0.82, blue: 0.10)
                        : Color(red: 0.18, green: 0.52, blue: 0.96),
                    in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(
                            isFollowed
                                ? Color(red: 0.90, green: 0.72, blue: 0.00).opacity(0.55)
                                : Color.white.opacity(0.20),
                            lineWidth: 1
                        )
                )
                .shadow(
                    color: (isFollowed ? Color.yellow : Color.blue).opacity(0.35),
                    radius: 8, y: 3
                )
                .animation(.easeInOut(duration: 0.20), value: isFollowed)
            }
            .buttonStyle(.plain)

            HStack(spacing: 6) {
                Image(systemName: "info.circle")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(.secondary)
                Text(isFollowed
                     ? "You'll be notified the next time \(label) is spotted."
                     : "Get push alerts whenever \(label) is reported.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

// MARK: - Similar sighting row

private struct SimilarSightingRow: View {
    let whale: Whale
    let distanceText: String

    var body: some View {
        HStack(spacing: 12) {
            Image(whale.pinImageName)
                .resizable()
                .scaledToFit()
                .frame(width: 32, height: 32)

            VStack(alignment: .leading, spacing: 3) {
                Text(whale.name)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                HStack(spacing: 6) {
                    Text(whale.date)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Text("·")
                        .foregroundStyle(.secondary)
                    Text(distanceText)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
        }
        .padding(12)
        .background(Color(uiColor: .secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

// MARK: - Reusable UI pieces

private struct SectionLabel: View {
    let icon: String
    let title: String

    var body: some View {
        Label(title, systemImage: icon)
            .font(.footnote.weight(.bold))
            .foregroundStyle(.secondary)
            .textCase(.uppercase)
            .tracking(0.5)
    }
}

private struct SpeciesPill: View {
    let text: String
    let colorKey: String

    private var color: Color {
        switch colorKey {
        case "red":    return .red
        case "purple": return .purple
        case "blue":   return .blue
        default:       return .gray
        }
    }

    var body: some View {
        Text(text)
            .font(.caption.weight(.bold))
            .foregroundStyle(color)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(color.opacity(0.12), in: Capsule())
            .overlay(Capsule().stroke(color.opacity(0.25), lineWidth: 1))
    }
}

struct BehaviorPill: View {
    let text: String

    private var icon: String {
        switch text.lowercased() {
        case "breaching":   return "arrow.up"
        case "feeding":     return "fork.knife"
        case "hunting":     return "scope"
        case "traveling":   return "arrow.right"
        case "vocalizing":  return "waveform"
        case "reported":    return "mappin"
        default:            return "circle.fill"
        }
    }

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
                .font(.system(size: 10, weight: .bold))
            Text(text.capitalized)
                .font(.caption.weight(.semibold))
        }
        .foregroundStyle(.primary)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Color(uiColor: .secondarySystemGroupedBackground),
                    in: Capsule())
        .overlay(Capsule().stroke(Color(uiColor: .separator), lineWidth: 1))
    }
}

// MARK: - Flow layout (wrapping pills)

struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = computeRows(proposal: proposal, subviews: subviews)
        let height = rows.map { row in row.map { $0.sizeThatFits(.unspecified).height }.max() ?? 0 }
            .reduce(0) { $0 + $1 + spacing } - spacing
        return CGSize(width: proposal.width ?? 0, height: max(0, height))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let rows = computeRows(proposal: proposal, subviews: subviews)
        var y = bounds.minY
        for row in rows {
            var x = bounds.minX
            let rowHeight = row.map { $0.sizeThatFits(.unspecified).height }.max() ?? 0
            for view in row {
                let size = view.sizeThatFits(.unspecified)
                view.place(at: CGPoint(x: x, y: y), proposal: .unspecified)
                x += size.width + spacing
            }
            y += rowHeight + spacing
        }
    }

    private func computeRows(proposal: ProposedViewSize, subviews: Subviews) -> [[LayoutSubview]] {
        let maxWidth = proposal.width ?? 0
        var rows: [[LayoutSubview]] = [[]]
        var rowWidth: CGFloat = 0

        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if rowWidth + size.width > maxWidth, !rows[rows.count - 1].isEmpty {
                rows.append([])
                rowWidth = 0
            }
            rows[rows.count - 1].append(view)
            rowWidth += size.width + spacing
        }
        return rows
    }
}

// MARK: - Share sheet wrapper

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
