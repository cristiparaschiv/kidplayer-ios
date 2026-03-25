import SwiftUI
import SwiftData

struct SlidingPuzzleScreen: View {
    @Environment(\.modelContext) private var modelContext
    let onBack: () -> Void
    @State private var viewModel = SlidingPuzzleViewModel()
    @State private var showSelection = true

    var body: some View {
        GameScaffold(
            gameName: "Sliding Puzzle", gameId: "sliding", gameState: viewModel.gameState, onBack: onBack,
            onPause: { viewModel.pause() }, onResume: { viewModel.resume() },
            onRestart: { showSelection = true; viewModel.gameState = .ready }
        ) {
            if showSelection { selectionView } else { puzzleView }
        }
        .onChange(of: viewModel.gameState) { _, s in
            if case .completed(_, _, let stars, _, _) = s { RewardManager(modelContext: modelContext).addStars(stars) }
        }
    }

    private var selectionView: some View {
        ScrollView {
            VStack(spacing: 24) {
                Text("🧩").font(.system(size: 80))
                Text("Sliding Puzzle").font(.largeTitle.weight(.bold))
                Text("Slide tiles to restore the picture").font(.title3).foregroundStyle(.secondary)

                ForEach(["Animals", "Cars", "Space"], id: \.self) { category in
                    let images = SlidingPuzzleViewModel.puzzleImages.filter { $0.0 == category }
                    VStack(alignment: .leading, spacing: 12) {
                        Text(category).font(.title3.weight(.bold)).padding(.horizontal, 24)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 16) {
                                ForEach(images, id: \.1) { _, imageName, label in
                                    imageCard(imageName: imageName, label: label)
                                }
                            }.padding(.horizontal, 24)
                        }
                    }
                }
            }.padding(.vertical, 24)
        }
    }

    private func imageCard(imageName: String, label: String) -> some View {
        VStack(spacing: 8) {
            Image(imageName).resizable().aspectRatio(contentMode: .fill)
                .frame(width: 140, height: 100).clipShape(RoundedRectangle(cornerRadius: 12)).shadow(radius: 4)
            Text(label).font(.caption.weight(.medium))

            HStack(spacing: 8) {
                ForEach([Difficulty.easy, .medium, .hard], id: \.self) { diff in
                    Button {
                        viewModel.selectImage(imageName, difficulty: diff)
                        showSelection = false
                    } label: {
                        Text(diff.rawValue).font(.caption2.weight(.bold))
                            .padding(.horizontal, 10).padding(.vertical, 6)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(diff == .easy ? Color.kidPlayerTertiary : (diff == .medium ? Color.kidPlayerSecondary : Color.kidPlayerError))
                }
            }
        }
    }

    private var puzzleView: some View {
        VStack(spacing: KPDimensions.spacingM) {
            HStack {
                Text("\(viewModel.moves) moves").font(.headline)
                Spacer()
                Button { viewModel.togglePreview() } label: {
                    Label(viewModel.showPreview ? "Hide" : "Preview", systemImage: "eye")
                }.font(.subheadline)
            }
            .padding(.horizontal, KPDimensions.paddingL)
            .padding(.top, KPDimensions.paddingS)

            GeometryReader { geo in
                let size = min(geo.size.width - 32, geo.size.height - 16)

                ZStack {
                    // Puzzle grid
                    tileGrid(size: size)

                    // Preview overlay
                    if viewModel.showPreview, let preview = viewModel.previewImage {
                        Image(uiImage: preview).resizable().aspectRatio(contentMode: .fit)
                            .frame(width: size, height: size).opacity(0.7)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .allowsHitTesting(false)
                    }
                }
                .frame(width: size, height: size)
                .position(x: geo.size.width / 2, y: geo.size.height / 2)
            }
        }
    }

    private func tileGrid(size: CGFloat) -> some View {
        let gs = viewModel.gridSize
        let spacing: CGFloat = 3
        let tileSize = (size - spacing * CGFloat(gs - 1)) / CGFloat(gs)

        return ZStack {
            RoundedRectangle(cornerRadius: 12).fill(Color.gray.opacity(0.2))

            ForEach(viewModel.tiles) { tile in
                if let image = tile.image {
                    let row = tile.currentPos / gs
                    let col = tile.currentPos % gs
                    let x = CGFloat(col) * (tileSize + spacing) + tileSize / 2
                    let y = CGFloat(row) * (tileSize + spacing) + tileSize / 2

                    Image(uiImage: image).resizable().aspectRatio(contentMode: .fill)
                        .frame(width: tileSize, height: tileSize)
                        .clipShape(RoundedRectangle(cornerRadius: 4))
                        .position(x: x, y: y)
                        .onTapGesture { viewModel.tapTile(at: tile.currentPos) }
                        .animation(.easeInOut(duration: 0.15), value: tile.currentPos)
                }
            }
        }
        .frame(width: size, height: size)
    }
}
