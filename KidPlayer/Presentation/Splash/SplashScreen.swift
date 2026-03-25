import SwiftUI

/// Splash screen with animated logo and auto-session validation.
/// Navigates to Home (valid session) or Setup (no session).
struct SplashScreen: View {
    @Environment(DependencyContainer.self) private var deps
    let onNavigateToHome: () -> Void
    let onNavigateToSetup: () -> Void

    @State private var viewModel: SplashViewModel?
    @State private var iconScale: CGFloat = 1.0
    @State private var contentOpacity: Double = 0.0

    var body: some View {
        ZStack {
            Color.kidPlayerBackground
                .ignoresSafeArea()

            VStack(spacing: 0) {
                Spacer()

                // Animated app icon
                Image(systemName: "play.circle.fill")
                    .font(.system(size: 128))
                    .foregroundStyle(Color.kidPlayerPrimary)
                    .scaleEffect(iconScale)
                    .accessibilityLabel("Kid Player Logo")

                Spacer().frame(height: 32)

                // App name
                Text("Kid Player")
                    .font(.system(size: 48, weight: .bold))
                    .foregroundStyle(Color.kidPlayerPrimary)

                Spacer().frame(height: 16)

                // Tagline
                Text("Safe, Simple, Fun")
                    .font(.title)
                    .foregroundStyle(.secondary)

                Spacer().frame(height: 48)

                // Loading indicator
                if viewModel?.isValidating == true {
                    VStack(spacing: 16) {
                        ProgressView()
                            .controlSize(.large)
                            .tint(Color.kidPlayerPrimary)

                        Text("Connecting...")
                            .font(.body)
                            .foregroundStyle(.secondary)
                    }
                }

                // Error message
                if let error = viewModel?.errorMessage {
                    errorCard(message: error)
                        .padding(.top, 24)
                }

                Spacer()
            }
            .padding(48)
            .opacity(contentOpacity)
        }
        .onAppear {
            // Start breathing animation
            withAnimation(
                .easeInOut(duration: 1.5)
                .repeatForever(autoreverses: true)
            ) {
                iconScale = 1.15
            }

            // Fade in
            withAnimation(.easeIn(duration: 0.3)) {
                contentOpacity = 1.0
            }

            // Initialize view model and validate session
            let vm = SplashViewModel(repository: deps.jellyfinRepository)
            viewModel = vm

            Task {
                let result = await vm.validateSession()
                try? await Task.sleep(for: .milliseconds(800)) // minimum splash time

                switch result {
                case .navigateToHome:
                    onNavigateToHome()
                case .navigateToSetup:
                    onNavigateToSetup()
                }
            }
        }
    }

    @ViewBuilder
    private func errorCard(message: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(Color.kidPlayerError)

            Text(message)
                .font(.subheadline)
                .foregroundStyle(Color.kidPlayerOnErrorContainer)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(16)
        .background(Color.kidPlayerErrorContainer)
        .clipShape(RoundedRectangle(cornerRadius: KPDimensions.cardCornerRadiusSmall))
        .padding(.horizontal, 24)
    }
}
