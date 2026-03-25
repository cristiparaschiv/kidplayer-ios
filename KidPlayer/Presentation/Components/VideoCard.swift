import SwiftUI

/// Kid-friendly video card with thumbnail, gradient overlay, and title.
/// 16:9 aspect ratio, rounded corners, bouncy tap animation.
struct VideoCard: View {
    let mediaItem: MediaItem
    let onTap: () -> Void
    var showFavorite: Bool = false
    var isFavorite: Bool = false
    var onFavoriteToggle: (() -> Void)? = nil
    var onDownload: (() -> Void)? = nil
    var isDownloaded: Bool = false
    var isDownloading: Bool = false
    var downloadProgress: Float = 0

    var body: some View {
        Button(action: { HapticFeedback.light(); onTap() }) {
            ZStack(alignment: .bottom) {
                // Thumbnail
                AsyncImage(url: URL(string: mediaItem.thumbnailUrl ?? "")) { phase in
                    switch phase {
                    case .success(let image):
                        image
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                    case .failure:
                        thumbnailPlaceholder
                    case .empty:
                        thumbnailPlaceholder
                            .overlay(ProgressView().tint(.white))
                    @unknown default:
                        thumbnailPlaceholder
                    }
                }
                .frame(maxWidth: .infinity)
                .aspectRatio(16.0/9.0, contentMode: .fit)
                .clipped()

                // Bottom gradient overlay
                LinearGradient(
                    colors: [.clear, .black.opacity(0.7)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: 80)

                // Title
                Text(mediaItem.displayTitle)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.white)
                    .lineLimit(2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(12)

                // Duration badge (top-right)
                if mediaItem.duration > 0 && !showFavorite {
                    VStack {
                        HStack {
                            Spacer()
                            Text(mediaItem.formattedDuration)
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(.black.opacity(0.7))
                                .clipShape(RoundedRectangle(cornerRadius: KPDimensions.chipCornerRadius))
                        }
                        Spacer()
                    }
                    .padding(8)
                }

                // Favorite button (top-right)
                if showFavorite, let onFavoriteToggle {
                    VStack {
                        HStack {
                            Spacer()
                            Button {
                                onFavoriteToggle()
                            } label: {
                                Image(systemName: isFavorite ? "heart.fill" : "heart")
                                    .font(.system(size: KPDimensions.iconLarge))
                                    .foregroundStyle(isFavorite ? .red : .white)
                                    .frame(width: KPDimensions.touchTargetMin, height: KPDimensions.touchTargetMin)
                                    .background(.black.opacity(0.6))
                                    .clipShape(Circle())
                            }
                            .accessibilityLabel(isFavorite ? "Remove from favorites" : "Add to favorites")
                        }
                        Spacer()
                    }
                    .padding(8)
                }

                // Download button (bottom-right)
                if let onDownload {
                    VStack {
                        Spacer()
                        HStack {
                            Spacer()
                            if isDownloaded {
                                // Downloaded checkmark
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.system(size: 24))
                                    .foregroundStyle(Color.kidPlayerTertiary)
                                    .background(Circle().fill(.white).padding(-2))
                            } else if isDownloading {
                                // Progress ring
                                ZStack {
                                    Circle()
                                        .stroke(.white.opacity(0.3), lineWidth: 3)
                                    Circle()
                                        .trim(from: 0, to: CGFloat(downloadProgress))
                                        .stroke(Color.kidPlayerPrimary, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                                        .rotationEffect(.degrees(-90))
                                    Text("\(Int(downloadProgress * 100))%")
                                        .font(.system(size: 9, weight: .bold))
                                        .foregroundStyle(.white)
                                }
                                .frame(width: 36, height: 36)
                                .background(.black.opacity(0.6))
                                .clipShape(Circle())
                            } else {
                                // Download button
                                Button {
                                    onDownload()
                                } label: {
                                    Image(systemName: "arrow.down.circle.fill")
                                        .font(.system(size: 28))
                                        .foregroundStyle(.white)
                                        .background(Circle().fill(.black.opacity(0.6)).padding(-4))
                                }
                                .accessibilityLabel("Download \(mediaItem.displayTitle)")
                            }
                        }
                        .padding(8)
                    }
                }

                // Watch progress bar (bottom edge)
                if mediaItem.watchedPercentage > 0.05 {
                    VStack {
                        Spacer()
                        GeometryReader { geo in
                            Rectangle()
                                .fill(Color.kidPlayerPrimary)
                                .frame(width: geo.size.width * CGFloat(mediaItem.watchedPercentage), height: 4)
                        }
                        .frame(height: 4)
                    }
                }
            }
        }
        .buttonStyle(.plain)
        .aspectRatio(16.0/9.0, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: KPDimensions.cardCornerRadius))
        .shadow(color: .black.opacity(0.15), radius: 4, y: 2)
        .accessibilityLabel({
            var label = mediaItem.displayTitle
            if mediaItem.duration > 0 { label += ", \(mediaItem.formattedDuration)" }
            if mediaItem.watchedPercentage > 0.9 { label += ", watched" }
            else if mediaItem.watchedPercentage > 0.05 { label += ", \(Int(mediaItem.watchedPercentage * 100))% watched" }
            if isFavorite { label += ", favorite" }
            return label
        }())
    }

    private var thumbnailPlaceholder: some View {
        Rectangle()
            .fill(Color.kidPlayerPrimary.opacity(0.2))
            .overlay(
                Image(systemName: "play.circle")
                    .font(.system(size: 40))
                    .foregroundStyle(Color.kidPlayerPrimary.opacity(0.5))
            )
    }
}
