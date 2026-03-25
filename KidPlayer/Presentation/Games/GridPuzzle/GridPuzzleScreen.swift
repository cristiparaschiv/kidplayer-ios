import SwiftUI
import SwiftData

struct GridPuzzleScreen: View {
    @Environment(\.modelContext) private var modelContext
    let onBack: () -> Void
    @State private var viewModel = GridPuzzleViewModel()
    @State private var showSelection = true

    var body: some View {
        GameScaffold(
            gameName: "Grid Puzzle", gameId: "gridpuzzle", gameState: viewModel.gameState, onBack: onBack,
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
                Text("🖼️").font(.system(size: 80))
                Text("Grid Puzzle").font(.largeTitle.weight(.bold))
                Text("Swap pieces to reconstruct the picture").font(.title3).foregroundStyle(.secondary)

                ForEach(["Animals", "Cars", "Space"], id: \.self) { category in
                    let images = SlidingPuzzleViewModel.puzzleImages.filter { $0.0 == category }
                    VStack(alignment: .leading, spacing: 12) {
                        Text(category).font(.title3.weight(.bold)).padding(.horizontal, 24)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 16) {
                                ForEach(images, id: \.1) { _, imageName, label in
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
                            }.padding(.horizontal, 24)
                        }
                    }
                }
            }.padding(.vertical, 24)
        }
    }

    private var puzzleView: some View {
        VStack(spacing: KPDimensions.spacingM) {
            HStack {
                Text("\(viewModel.moves) moves").font(.headline)
                Spacer()
                if viewModel.selectedPieceIndex != nil {
                    Text("Now tap where to swap").font(.subheadline).foregroundStyle(Color.kidPlayerPrimary)
                } else {
                    Text("Tap a piece to select").font(.subheadline).foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, KPDimensions.paddingL)
            .padding(.top, KPDimensions.paddingS)

            GeometryReader { geo in
                let size = min(geo.size.width - 32, geo.size.height - 16)
                let gs = viewModel.gridSize
                let spacing: CGFloat = 3
                let tileSize = (size - spacing * CGFloat(gs - 1)) / CGFloat(gs)

                ZStack {
                    RoundedRectangle(cornerRadius: 12).fill(Color.gray.opacity(0.15))

                    ForEach(viewModel.pieces) { piece in
                        let row = piece.currentPos / gs
                        let col = piece.currentPos % gs
                        let x = CGFloat(col) * (tileSize + spacing) + tileSize / 2
                        let y = CGFloat(row) * (tileSize + spacing) + tileSize / 2
                        let isSelected = viewModel.selectedPieceIndex.flatMap { viewModel.pieces[$0].currentPos == piece.currentPos } ?? false

                        Image(uiImage: piece.image).resizable().aspectRatio(contentMode: .fill)
                            .frame(width: tileSize, height: tileSize)
                            .clipShape(RoundedRectangle(cornerRadius: 4))
                            .overlay(
                                RoundedRectangle(cornerRadius: 4)
                                    .stroke(isSelected ? Color.kidPlayerPrimary : .clear, lineWidth: 4)
                            )
                            .scaleEffect(isSelected ? 1.05 : 1.0)
                            .position(x: x, y: y)
                            .onTapGesture { viewModel.tapPiece(at: piece.currentPos) }
                            .animation(.easeInOut(duration: 0.2), value: piece.currentPos)
                    }
                }
                .frame(width: size, height: size)
                .position(x: geo.size.width / 2, y: geo.size.height / 2)
            }
        }
    }
}
