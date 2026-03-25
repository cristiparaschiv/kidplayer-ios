import SwiftUI
import SwiftData

/// Favorites screen showing user's favorited videos.
struct FavoritesScreen: View {
    @Environment(DependencyContainer.self) private var deps
    @Environment(\.modelContext) private var modelContext
    let onVideoClick: (String) -> Void

    @State private var viewModel: FavoritesViewModel?

    var body: some View {
        let vm = viewModel ?? FavoritesViewModel(
            repository: deps.jellyfinRepository,
            modelContext: modelContext
        )

        NavigationStack {
            ZStack {
                Color.kidPlayerBackground.ignoresSafeArea()

                if vm.isLoading {
                    ProgressView()
                        .controlSize(.large)
                } else if vm.isEmpty {
                    emptyState
                } else {
                    favoritesGrid(vm: vm)
                }
            }
            .navigationTitle("Favorites")
            .navigationBarTitleDisplayMode(.large)
            .toolbarTitleMenu {}
            .toolbarBackground(Color.kidPlayerPrimaryContainer, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
        }
        .onAppear {
            if viewModel == nil {
                let newVM = FavoritesViewModel(
                    repository: deps.jellyfinRepository,
                    modelContext: modelContext
                )
                viewModel = newVM
                newVM.load()
            } else {
                viewModel?.refresh()
            }
        }
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: KPDimensions.spacingL) {
            Image(systemName: "heart")
                .font(.system(size: 80))
                .foregroundStyle(Color.kidPlayerError.opacity(0.4))

            Text("No Favorites Yet")
                .font(.title.weight(.bold))

            Text("Tap the heart on any video to add it here")
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Grid

    @ViewBuilder
    private func favoritesGrid(vm: FavoritesViewModel) -> some View {
        GeometryReader { geo in
            let columns = KPDimensions.gridColumns(for: geo.size.width)
            let spacing = KPDimensions.gridSpacing(for: geo.size.width)
            let gridColumns = Array(repeating: GridItem(.flexible(), spacing: spacing), count: columns)

            ScrollView {
                LazyVGrid(columns: gridColumns, spacing: spacing) {
                    ForEach(vm.favorites) { item in
                        VideoCard(
                            mediaItem: item,
                            onTap: { onVideoClick(item.id) },
                            showFavorite: true,
                            isFavorite: true,
                            onFavoriteToggle: { vm.toggleFavorite(item.id) }
                        )
                    }
                }
                .padding(spacing)
            }
        }
    }
}
