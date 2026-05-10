import SwiftUI

struct ContentView: View {
    var body: some View {
        NavigationStack {
            ZStack {
                // Background image
                Image("backround")
                    .resizable()
                    .scaledToFill()
                    .ignoresSafeArea()

                Rectangle()
                    .fill(.black.opacity(0.25))
                    .ignoresSafeArea()

                VStack {
                    Spacer()

                    VStack(spacing: 16) {
                        Image("orcahome")
                            .resizable()
                            .scaledToFit()
                            .frame(height: 220)
                            .shadow(radius: 8)

                        Text("Whale Tracker")
                            .font(
                                Font.custom("AvenirNext-Heavy", size: 44, relativeTo: .largeTitle)
                                    .weight(.heavy)
                            )
                            .foregroundStyle(.white)
                            .shadow(radius: 6)
                            .minimumScaleFactor(0.8)

                        Text("Marine-biologist sourced data bringing you exciting whale sightings.")
                            .font(.subheadline)
                            .multilineTextAlignment(.center)
                            .foregroundStyle(.white.opacity(0.9))
                            .padding(.horizontal, 32)
                    }

                    Spacer()

                    // --- Bottom button ---
                    NavigationLink {
                        MapPage()
                    } label: {
                        HStack(spacing: 10) {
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

                            Text("Find Whales")
                                .foregroundStyle(.white)
                                .font(.headline.weight(.semibold))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(Color.blue, in: Capsule())
                        .shadow(radius: 4)
                    }
                    .padding(.horizontal, 40)
                    .padding(.bottom, 40)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
        }
    }
}

#if DEBUG
#Preview { ContentView().environmentObject(WhaleStore()) }
#endif
