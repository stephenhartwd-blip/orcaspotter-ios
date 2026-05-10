import SwiftUI
import PhotosUI
import CoreLocation

struct PostComposerView: View {
    @EnvironmentObject var auth: AuthStore
    @EnvironmentObject var community: CommunityStore
    @Environment(\.dismiss) private var dismiss

    @State private var caption: String = ""
    @State private var species: CommunitySpecies = .orca

    @State private var latitudeText: String = ""
    @State private var longitudeText: String = ""

    @StateObject private var locationHelper = LocationHelper()

    @State private var pickedItem: PhotosPickerItem? = nil
    @State private var pickedImage: Image? = nil
    @State private var pickedJPEGData: Data? = nil

    @State private var isSubmitting = false

    var body: some View {
        NavigationStack {
            ZStack {
                Image("backround")
                    .resizable()
                    .scaledToFill()
                    .ignoresSafeArea()

                LinearGradient(
                    colors: [
                        .black.opacity(0.15),
                        .black.opacity(0.35),
                        .black.opacity(0.55)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 16) {
                        header

                        photoSection

                        captionSection

                        locationSection

                        submitButton

                        if let err = community.lastError, !err.isEmpty {
                            Text(err)
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(.white.opacity(0.85))
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 24)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 14)
                }
                .scrollIndicators(.hidden)
            }
            .navigationTitle("Submit a Sighting")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(10)
                            .background(.black.opacity(0.45), in: Circle())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .onChange(of: pickedItem) { _, newItem in
            guard let newItem else { return }
            Task { await loadImage(from: newItem) }
        }
        .onChange(of: locationHelper.lastCoordinate) { _, new in
            guard let new else { return }
            latitudeText = String(format: "%.6f", new.latitude)
            longitudeText = String(format: "%.6f", new.longitude)
        }
    }

    private var header: some View {
        VStack(spacing: 8) {
            Text("This will post to the community feed and drop a pin on the map.")
                .font(.callout.weight(.semibold))
                .foregroundStyle(.white.opacity(0.90))
                .multilineTextAlignment(.center)

            Picker("Species", selection: $species) {
                ForEach(CommunitySpecies.allCases) { s in
                    Text(s.rawValue).tag(s)
                }
            }
            .pickerStyle(.menu)
            .tint(.white)
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(.white.opacity(0.10), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(.white.opacity(0.14), lineWidth: 1)
            )
        }
        .padding(.top, 6)
    }

    private var photoSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Photo (optional)")
                .font(.headline.weight(.bold))
                .foregroundStyle(.white)

            ZStack {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(.white.opacity(0.10))
                    .overlay(
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .stroke(.white.opacity(0.14), lineWidth: 1)
                    )

                VStack(spacing: 10) {
                    if let pickedImage {
                        pickedImage
                            .resizable()
                            .scaledToFill()
                            .frame(height: 220)
                            .clipped()
                            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                            .padding(12)
                    } else {
                        Image(systemName: "photo")
                            .font(.system(size: 34, weight: .regular))
                            .foregroundStyle(.white.opacity(0.85))
                        Text("Add a photo to show on the feed and the map card")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.white.opacity(0.80))
                    }

                    PhotosPicker(selection: $pickedItem, matching: .images) {
                        Text(pickedImage == nil ? "Choose Photo" : "Change Photo")
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 10)
                            .background(.black.opacity(0.40), in: Capsule())
                            .overlay(Capsule().stroke(.white.opacity(0.14), lineWidth: 1))
                    }
                    .padding(.bottom, 12)
                }
            }
        }
    }

    private var captionSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Caption")
                .font(.headline.weight(.bold))
                .foregroundStyle(.white)

            TextField("What did you see?", text: $caption, axis: .vertical)
                .lineLimit(3...6)
                .textInputAutocapitalization(.sentences)
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(.white.opacity(0.10), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(.white.opacity(0.14), lineWidth: 1)
                )
                .foregroundStyle(.white)
        }
    }

    private var locationSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Location")
                .font(.headline.weight(.bold))
                .foregroundStyle(.white)

            Button {
                locationHelper.request()
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "location.fill")
                    Text("Use my current location")
                }
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(.black.opacity(0.40), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(.white.opacity(0.14), lineWidth: 1)
                )
            }
            .buttonStyle(.plain)

            HStack(spacing: 12) {
                TextField("Latitude", text: $latitudeText)
                    .keyboardType(.decimalPad)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(.white.opacity(0.10), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(.white.opacity(0.14), lineWidth: 1)
                    )
                    .foregroundStyle(.white)

                TextField("Longitude", text: $longitudeText)
                    .keyboardType(.decimalPad)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(.white.opacity(0.10), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(.white.opacity(0.14), lineWidth: 1)
                    )
                    .foregroundStyle(.white)
            }
        }
    }

    private var submitButton: some View {
        Button {
            Task { await submit() }
        } label: {
            Text(isSubmitting ? "Posting…" : "Post Sighting")
                .font(.system(size: 17, weight: .heavy, design: .rounded))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(
                    LinearGradient(
                        colors: [Color.blue.opacity(0.88), Color.cyan.opacity(0.88)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    in: RoundedRectangle(cornerRadius: 26, style: .continuous)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .stroke(.white.opacity(0.18), lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
        .disabled(isSubmitting || !canSubmit)
        .padding(.top, 6)
    }

    private var canSubmit: Bool {
        if caption.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return false }
        guard Double(latitudeText) != nil, Double(longitudeText) != nil else { return false }
        return auth.hasProfile
    }

    private func submit() async {
        guard let lat = Double(latitudeText), let lng = Double(longitudeText) else { return }
        let coord = CLLocationCoordinate2D(latitude: lat, longitude: lng)

        isSubmitting = true
        defer { isSubmitting = false }

        let ok = await community.createPost(
            caption: caption.trimmingCharacters(in: .whitespacesAndNewlines),
            species: species,
            coordinate: coord,
            imageJPEGData: pickedJPEGData
        )

        if ok {
            dismiss()
        }
    }

    private func loadImage(from item: PhotosPickerItem) async {
        do {
            if let data = try await item.loadTransferable(type: Data.self) {
                pickedJPEGData = data
                if let ui = UIImage(data: data) {
                    pickedImage = Image(uiImage: ui)
                }
            }
        } catch {
            // ignore
        }
    }
}
