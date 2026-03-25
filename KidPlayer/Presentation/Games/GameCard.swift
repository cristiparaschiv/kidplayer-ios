import SwiftUI

/// Square game card for the games hub grid.
struct GameCard: View {
    let gameInfo: GameInfo
    let onTap: () -> Void

    @State private var isPressed = false

    var body: some View {
        Button(action: { HapticFeedback.light(); onTap() }) {
            VStack(spacing: 16) {
                Spacer()

                // Game icon
                Image(gameInfo.iconName)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 100, height: 100)
                    .opacity(gameInfo.isAvailable ? 1.0 : 0.4)

                // Game name
                Text(gameInfo.name)
                    .font(.body.weight(.bold))
                    .foregroundStyle(gameInfo.isAvailable ? .primary : .secondary)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.75)

                Spacer()
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(
                RoundedRectangle(cornerRadius: KPDimensions.cardCornerRadius)
                    .fill(Color.white)
                    .shadow(color: Color(hex: String(format: "%06X", gameInfo.backgroundColor)).opacity(0.3), radius: 12, y: 4)
            )
            .overlay(
                Group {
                    if !gameInfo.isAvailable {
                        VStack {
                            HStack {
                                Spacer()
                                Text("SOON")
                                    .font(.caption2.weight(.black))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(Color.kidPlayerSecondary)
                                    .clipShape(Capsule())
                                    .padding(8)
                            }
                            Spacer()
                        }
                    }
                }
            )
            .clipShape(RoundedRectangle(cornerRadius: KPDimensions.cardCornerRadius))
        }
        .buttonStyle(.plain)
        .scaleEffect(isPressed ? 0.95 : 1.0)
        .animation(KPAnimations.bouncy, value: isPressed)
        .disabled(!gameInfo.isAvailable)
        .accessibilityLabel(gameInfo.isAvailable ? gameInfo.name : "\(gameInfo.name), coming soon")
    }
}
