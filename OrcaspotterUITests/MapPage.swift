import SwiftUI
import MapKit
import CoreLocation
import Foundation

struct MapPage: View {
    @EnvironmentObject var store: WhaleStore
    @State private var selectedWhale: Whale? = nil

    @State private var cameraPosition: MapCameraPosition = .region(
        MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: 48.9, longitude: -123.2),
            span: .init(latitudeDelta: 3.0, longitudeDelta: 3.0)
        )
    )

    @StateObject private var location = LocationHelper()
    @State private var hasCenteredOnUser = false
    @State private var showError = false

    // Filter toggle for "NEW" sightings (≤ 7 days)
    @State private var showOnlyNew = false

    // Whales currently visible (respects the filter)
    private var visibleWhales: [Whale] {
        showOnlyNew ? store.whales.filter { $0.isNew() } : store.whales
    }

    var body: some View {
        ZStack {
            Map(position: $cameraPosition) {
                if location.lastCoordinate != nil {
                    UserAnnotation()
                }
                ForEach(visibleWhales) { whale in
                    Annotation(whale.name, coordinate: whale.coordinate) {
                        Button { selectedWhale = whale } label: {
                            WhalePinView(whale: whale) // draws your pin and "NEW" ring/badge if recent
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .ignoresSafeArea()
            .mapControls {
                MapCompass()
                MapUserLocationButton()
            }

            // Top-right controls: Refresh / Center / Filter chip
            VStack {
                HStack {
                    Spacer()
                    HStack(spacing: 10) {
                        Button {
                            Task {
                                await store.refresh()
                                fitRegionTo(visibleWhales)
                                updateErrorAlertFlag()
                            }
                        } label: {
                            Image(systemName: "arrow.clockwise")
                                .font(.system(size: 16, weight: .semibold))
                                .padding(10)
                                .background(Color.white, in: Circle())
                                .foregroundStyle(.blue)
                                .shadow(radius: 1)
                        }

                        Button { centerOnUser() } label: {
                            Image(systemName: "location.fill")
                                .font(.system(size: 16, weight: .semibold))
                                .padding(10)
                                .background(.ultraThinMaterial, in: Circle())
                                .shadow(radius: 1)
                        }

                        // NEW filter chip
                        Button {
                            withAnimation(.snappy) { showOnlyNew.toggle() }
                            fitRegionTo(visibleWhales)
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: showOnlyNew ? "clock.badge.checkmark" : "clock")
                                Text(showOnlyNew ? "NEW (7d)" : "All")
                                    .font(.system(size: 12, weight: .semibold))
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                            .background(showOnlyNew ? Color.yellow.opacity(0.95) : Color.white)
                            .foregroundStyle(showOnlyNew ? Color.black : Color.blue)
                            .clipShape(Capsule())
                            .shadow(radius: 1)
                        }
                    }
                    .padding(.top, 58)
                    .padding(.trailing, 12)
                }
                Spacer()
            }

            // Bottom-right Learn button
            VStack {
                Spacer()
                HStack {
                    Spacer()
                    NavigationLink { LearnPage() } label: {
                        Text("Learn About Whales")
                            .font(.subheadline.weight(.semibold))
                            .padding(.horizontal, 14).padding(.vertical, 10)
                            .background(Color.white, in: Capsule())
                            .foregroundStyle(Color.blue)
                            .shadow(radius: 3)
                    }
                    .padding(.bottom, 24)
                    .padding(.trailing, 16)
                }
            }

            // Optional legend
            VStack {
                HStack {
                    LegendView()
                        .padding(.leading, 12)
                        .padding(.top, 8)
                    Spacer()
                }
                Spacer()
            }
        }
        .sheet(item: $selectedWhale) { whale in
            WhaleDetailSheet(whale: whale)
        }
        .onAppear {
            Task {
                location.request()
                if let c = location.lastCoordinate, !hasCenteredOnUser {
                    withAnimation {
                        cameraPosition = .region(
                            MKCoordinateRegion(
                                center: c,
                                span: .init(latitudeDelta: 0.25, longitudeDelta: 0.25)
                            )
                        )
                    }
                    hasCenteredOnUser = true
                } else {
                    fitRegionTo(visibleWhales)
                }
                updateErrorAlertFlag()
            }
        }
        .onChange(of: store.whales) { _ in
            fitRegionTo(visibleWhales)
        }
        .alert("Note", isPresented: $showError, actions: {
            Button("OK", role: .cancel) { store.errorMessage = nil; showError = false }
        }, message: { Text(store.errorMessage ?? "") })
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text("Whale Tracker").font(.headline)
            }
        }
    }

    // MARK: - Helpers

    private func updateErrorAlertFlag() { showError = (store.errorMessage != nil) }

    private func centerOnUser() {
        location.request()
        if let c = location.lastCoordinate {
            withAnimation {
                cameraPosition = .region(
                    MKCoordinateRegion(
                        center: c,
                        span: .init(latitudeDelta: 0.25, longitudeDelta: 0.25)
                    )
                )
            }
        }
    }

    private func fitRegionTo(_ whales: [Whale], padding: Double = 1.25) {
        guard !whales.isEmpty else { return }
        let lats = whales.map(\.latitude)
        let lons = whales.map(\.longitude)
        guard let minLat = lats.min(), let maxLat = lats.max(),
              let minLon = lons.min(), let maxLon = lons.max() else { return }

        let center = CLLocationCoordinate2D(
            latitude: (minLat + maxLat)/2,
            longitude: (minLon + maxLon)/2
        )
        var latDelta = max(0.02, (maxLat - minLat)) * padding
        var lonDelta = max(0.02, (maxLon - minLon)) * padding
        latDelta = min(latDelta, 10)
        lonDelta = min(lonDelta, 10)

        withAnimation {
            cameraPosition = .region(
                MKCoordinateRegion(
                    center: center,
                    span: .init(latitudeDelta: latDelta, longitudeDelta: lonDelta)
                )
            )
        }
    }
}

// MARK: - Annotation Sheet

private struct WhaleDetailSheet: View {
    let whale: Whale
    var body: some View {
        VStack(spacing: 12) {
            Capsule().fill(Color.secondary.opacity(0.3))
                .frame(width: 40, height: 5)
                .padding(.top, 8)

            Text(whale.name)
                .font(.title3.weight(.semibold))
                .multilineTextAlignment(.center)

            HStack(spacing: 8) {
                TagPill(text: whale.tagText, colorKey: whale.tagColorKey)
                if let area = whale.area, !area.isEmpty { TagPill(text: area, colorKey: "gray") }
                TagPill(text: whale.date, colorKey: whale.isNew() ? "yellow" : "gray")
            }

            Text(whale.info)
                .font(.body)
                .multilineTextAlignment(.center)
                .padding(.horizontal)

            if let s = whale.source, let url = URL(string: s) {
                Link("Source", destination: url).font(.callout.weight(.semibold))
            }

            Spacer(minLength: 8)
        }
        .padding()
        .presentationDetents([.medium, .large])
    }
}

// MARK: - Legend

private struct LegendView: View {
    var body: some View {
        HStack(spacing: 10) {
            ZStack {
                Circle()
                    .strokeBorder(style: StrokeStyle(lineWidth: 3, dash: [4, 3]))
                    .foregroundStyle(.yellow)
                    .frame(width: 18, height: 18)
                Circle()
                    .fill(.gray.opacity(0.25))
                    .frame(width: 10, height: 10)
            }
            Text("= NEW (≤7d)")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 8).padding(.vertical, 6)
        .background(.ultraThinMaterial, in: Capsule())
    }
}

// MARK: - Tag Pill

private struct TagPill: View {
    let text: String
    let colorKey: String
    var body: some View {
        Text(text)
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .background(color, in: Capsule())
            .foregroundStyle(colorKey == "yellow" ? .black : .white)
    }
    private var color: Color {
        switch colorKey {
        case "blue": return .blue
        case "purple": return .purple
        case "yellow": return .yellow
        default: return .gray
        }
    }
}

// MARK: - Pin View with "NEW" Highlight

private struct WhalePinView: View {
    let whale: Whale

    var body: some View {
        ZStack {
            Image(whale.pinImageName)
                .resizable()
                .scaledToFit()
                .frame(width: 36, height: 36)
                .shadow(radius: 2)

            if whale.isNew() {
                Circle()
                    .strokeBorder(style: StrokeStyle(lineWidth: 3, dash: [4, 3]))
                    .foregroundStyle(.yellow)
                    .frame(width: 54, height: 54)

                Text("NEW")
                    .font(.system(size: 9, weight: .heavy, design: .rounded))
                    .padding(.horizontal, 6).padding(.vertical, 2)
                    .background(.yellow.opacity(0.95), in: Capsule())
                    .offset(y: -36)
                    .shadow(radius: 2)
                    .accessibilityHidden(true)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(whale.name) – \(whale.species)\(whale.isNew() ? ", NEW" : "")")
    }
}

// MARK: - Recency helpers for Whale (date-only)

private extension Whale {
    /// Parses "YYYY-MM-DD" as a Date in the user's current timezone.
    var sightingDate: Date? {
        let df = DateFormatter()
        df.calendar = Calendar(identifier: .gregorian)
        df.locale = Locale(identifier: "en_US_POSIX")
        df.timeZone = .current
        df.dateFormat = "yyyy-MM-dd"
        return df.date(from: self.date)
    }

    /// True if the sighting date is within the last `days` (default 7).
    func isNew(within days: Int = 7) -> Bool {
        guard let d = sightingDate else { return false }
        let now = Date()
        guard let start = Calendar.current.date(byAdding: .day, value: -days, to: now) else { return false }
        return d >= start && d <= now
    }
}

// MARK: - Location Helper

final class LocationHelper: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published var lastCoordinate: CLLocationCoordinate2D? = nil
    private let manager = CLLocationManager()

    func request() {
        manager.delegate = self
        manager.requestWhenInUseAuthorization()
        manager.startUpdatingLocation()
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        lastCoordinate = locations.last?.coordinate
        manager.stopUpdatingLocation()
    }
}
