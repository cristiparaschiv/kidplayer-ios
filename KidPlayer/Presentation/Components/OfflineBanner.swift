import SwiftUI

/// Banner displayed when the device is offline
struct OfflineBanner: View {
    let networkState: NetworkState

    var body: some View {
        if networkState == .offline {
            HStack(spacing: 8) {
                Image(systemName: "wifi.slash")
                    .font(.subheadline)
                Text("You're offline - Only downloaded videos can play")
                    .font(.subheadline)
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .background(Color.kidPlayerError)
            .accessibilityLabel("You are offline. Only downloaded videos can play.")
        }
    }
}
