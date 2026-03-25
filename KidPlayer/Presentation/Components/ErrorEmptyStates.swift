import SwiftUI

/// Full-screen error state with mascot and retry button
struct ErrorStateView: View {
    let errorType: ErrorType
    var message: String? = nil
    var onRetry: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: KPDimensions.spacingL) {
            // Mascot image - use system images until mascot assets are imported
            Image(systemName: mascotIcon)
                .font(.system(size: 80))
                .foregroundStyle(iconColor)

            Text(title)
                .font(.title.weight(.bold))
                .multilineTextAlignment(.center)

            Text(description)
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            if let onRetry {
                Button {
                    onRetry()
                } label: {
                    HStack(spacing: KPDimensions.spacingS) {
                        Image(systemName: "arrow.clockwise")
                        Text("Try Again")
                    }
                    .font(.title3.weight(.semibold))
                    .frame(minWidth: 200)
                    .frame(height: KPDimensions.touchTargetRecommended)
                }
                .buttonStyle(.borderedProminent)
                .tint(Color.kidPlayerPrimary)
                .clipShape(RoundedRectangle(cornerRadius: KPDimensions.buttonCornerRadius))
                .padding(.top, KPDimensions.spacingS)
            }
        }
        .padding(KPDimensions.paddingXXL)
        .frame(maxWidth: 500)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Error: \(title). \(description)")
    }

    private var mascotIcon: String {
        switch errorType {
        case .networkError: "wifi.slash"
        case .offline: "cloud.slash"
        case .noContent: "magnifyingglass"
        case .serverError: "exclamationmark.triangle"
        case .genericError: "exclamationmark.triangle"
        }
    }

    private var iconColor: Color {
        switch errorType {
        case .offline: .secondary
        case .noContent: .secondary
        default: Color.kidPlayerError
        }
    }

    private var title: String {
        switch errorType {
        case .networkError: "Can't Connect"
        case .offline: "You're Offline"
        case .noContent: "No Videos Found"
        case .serverError: "Server Problem"
        case .genericError: "Oops! Something Went Wrong"
        }
    }

    private var description: String {
        if let message { return message }
        switch errorType {
        case .networkError: return "We're having trouble connecting. Check your internet and try again!"
        case .offline: return "Connect to the internet to watch more videos. Downloaded videos are still available!"
        case .noContent: return "There are no videos available right now. Try again later!"
        case .serverError: return "The video server isn't responding. Please try again in a few moments!"
        case .genericError: return "We ran into a problem. Don't worry, let's try again!"
        }
    }
}

/// Empty state with sleeping mascot
struct EmptyStateView: View {
    var title: String = "No Videos Yet"
    var description: String = "Videos will appear here when they're added"

    var body: some View {
        VStack(spacing: KPDimensions.spacingL) {
            Image(systemName: "moon.zzz")
                .font(.system(size: 80))
                .foregroundStyle(.secondary.opacity(0.6))

            Text(title)
                .font(.title.weight(.bold))
                .multilineTextAlignment(.center)

            Text(description)
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(KPDimensions.paddingXXL)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title). \(description)")
    }
}
