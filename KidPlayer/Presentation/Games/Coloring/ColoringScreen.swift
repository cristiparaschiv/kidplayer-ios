import SwiftUI
import SwiftData

struct ColoringScreen: View {
    @Environment(\.modelContext) private var modelContext
    let onBack: () -> Void
    @State private var viewModel = ColoringViewModel()

    var body: some View {
        GameScaffold(
            gameName: "Coloring", gameId: "coloring", gameState: viewModel.gameState, onBack: onBack,
            onPause: { viewModel.pause() }, onResume: { viewModel.resume() },
            onRestart: { viewModel.gameState = .ready; viewModel.selectedCategory = nil }
        ) {
            if viewModel.gameState == .ready || viewModel.selectedImageName == nil {
                selectionView
            } else {
                coloringView
            }
        }
        .onChange(of: viewModel.gameState) { _, s in
            if case .completed(_, _, let stars, _, _) = s { RewardManager(modelContext: modelContext).addStars(stars) }
        }
    }

    // MARK: - Selection

    private var selectionView: some View {
        ScrollView {
            VStack(spacing: 24) {
                Text("🎨").font(.system(size: 80))
                Text("Coloring").font(.largeTitle.weight(.bold))
                Text("Choose a picture to color!").font(.title3).foregroundStyle(.secondary)

                ForEach(ColoringViewModel.categories, id: \.0) { category, images in
                    VStack(alignment: .leading, spacing: 12) {
                        Text(category).font(.title3.weight(.bold)).padding(.horizontal, 24)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 16) {
                                ForEach(images, id: \.0) { imageName, label in
                                    Button {
                                        viewModel.selectedCategory = category
                                        viewModel.selectImage(imageName)
                                    } label: {
                                        VStack(spacing: 8) {
                                            Image(imageName)
                                                .resizable()
                                                .aspectRatio(contentMode: .fit)
                                                .frame(width: 160, height: 120)
                                                .clipShape(RoundedRectangle(cornerRadius: 12))
                                                .shadow(radius: 4)
                                            Text(label).font(.caption.weight(.medium))
                                        }
                                    }
                                    .foregroundStyle(.primary)
                                }
                            }
                            .padding(.horizontal, 24)
                        }
                    }
                }
            }
            .padding(.vertical, 24)
        }
    }

    // MARK: - Coloring Canvas

    private var coloringView: some View {
        VStack(spacing: 0) {
            // Toolbar
            HStack(spacing: 16) {
                Button { viewModel.undo() } label: {
                    Label("Undo", systemImage: "arrow.uturn.backward")
                }.disabled(viewModel.undoStack.isEmpty)

                Button { viewModel.reset() } label: {
                    Label("Reset", systemImage: "arrow.counterclockwise")
                }

                Spacer()

                Button { viewModel.finishColoring() } label: {
                    Label("Done", systemImage: "checkmark.circle.fill")
                        .font(.headline)
                }
                .buttonStyle(.borderedProminent).tint(Color.kidPlayerTertiary)
            }
            .padding(.horizontal, KPDimensions.paddingL)
            .padding(.vertical, KPDimensions.paddingS)

            // Canvas
            GeometryReader { geo in
                if let image = viewModel.coloredImage {
                    let imageAspect = image.size.width / image.size.height
                    let displayWidth = min(geo.size.width - 32, (geo.size.height - 80) * imageAspect)
                    let displayHeight = displayWidth / imageAspect

                    Image(uiImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(width: displayWidth, height: displayHeight)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                        .shadow(radius: 4)
                        .onTapGesture { location in
                            viewModel.tapAt(point: location, in: CGSize(width: displayWidth, height: displayHeight))
                        }
                        .position(x: geo.size.width / 2, y: (geo.size.height - 70) / 2)
                }
            }

            // Color palette
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(ColoringViewModel.palette, id: \.1) { color, name in
                        Button {
                            viewModel.selectedColor = color
                        } label: {
                            Circle()
                                .fill(color)
                                .frame(width: 44, height: 44)
                                .overlay(
                                    Circle().stroke(.white, lineWidth: viewModel.selectedColor == color ? 4 : 0)
                                )
                                .overlay(
                                    Circle().stroke(.black.opacity(0.3), lineWidth: 1)
                                )
                                .scaleEffect(viewModel.selectedColor == color ? 1.15 : 1.0)
                        }
                        .accessibilityLabel(name)
                    }
                }
                .padding(.horizontal, KPDimensions.paddingL)
                .padding(.vertical, KPDimensions.paddingS)
            }
            .background(Color.white.opacity(0.9))
        }
    }
}
