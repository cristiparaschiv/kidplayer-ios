import SwiftUI
import SwiftData

/// Search screen with search bar, results grid, and search history.
struct SearchScreen: View {
    @Environment(DependencyContainer.self) private var deps
    @Environment(\.modelContext) private var modelContext
    let onVideoClick: (String) -> Void

    @State private var viewModel: SearchViewModel?
    @FocusState private var isSearchFocused: Bool

    var body: some View {
        let vm = viewModel ?? SearchViewModel(
            repository: deps.jellyfinRepository,
            modelContext: modelContext
        )

        NavigationStack {
            ZStack {
                Color.kidPlayerBackground.ignoresSafeArea()

                VStack(spacing: 0) {
                    // Search bar
                    searchBar(vm: vm)

                    // Content
                    if vm.isSearching {
                        Spacer()
                        VStack(spacing: 16) {
                            ProgressView()
                                .controlSize(.large)
                            Text("Searching...")
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                    } else if vm.hasSearched && vm.results.isEmpty {
                        Spacer()
                        noResultsState(query: vm.query)
                        Spacer()
                    } else if vm.hasSearched {
                        searchResults(vm: vm)
                    } else if !vm.searchHistory.isEmpty {
                        searchHistoryList(vm: vm)
                    } else {
                        Spacer()
                        initialState
                        Spacer()
                    }
                }
            }
            .navigationTitle("Search")
            .navigationBarTitleDisplayMode(.large)
            .toolbarTitleMenu {}
            .toolbarBackground(Color.kidPlayerPrimaryContainer, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
        }
        .onAppear {
            if viewModel == nil {
                viewModel = SearchViewModel(
                    repository: deps.jellyfinRepository,
                    modelContext: modelContext
                )
            }
            isSearchFocused = true
        }
    }

    // MARK: - Search Bar

    @ViewBuilder
    private func searchBar(vm: SearchViewModel) -> some View {
        HStack(spacing: KPDimensions.spacingM) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: KPDimensions.iconMedium))
                .foregroundStyle(.secondary)

            TextField("Search videos...", text: Binding(
                get: { vm.query },
                set: { vm.onQueryChange($0) }
            ))
            .font(.title3)
            .focused($isSearchFocused)
            .submitLabel(.search)
            .onSubmit { vm.search() }

            if !vm.query.isEmpty {
                Button {
                    vm.clearSearch()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: KPDimensions.iconMedium))
                        .foregroundStyle(.secondary)
                }
                .accessibilityLabel("Clear search")
            }
        }
        .padding(.horizontal, KPDimensions.paddingL)
        .frame(height: 64)
        .background(Color.kidPlayerSurface)
    }

    // MARK: - Search Results Grid

    @ViewBuilder
    private func searchResults(vm: SearchViewModel) -> some View {
        GeometryReader { geo in
            let columns = KPDimensions.gridColumns(for: geo.size.width)
            let spacing = KPDimensions.gridSpacing(for: geo.size.width)
            let gridColumns = Array(repeating: GridItem(.flexible(), spacing: spacing), count: columns)

            ScrollView {
                LazyVGrid(columns: gridColumns, spacing: spacing) {
                    ForEach(vm.results) { item in
                        VideoCard(
                            mediaItem: item,
                            onTap: { onVideoClick(item.id) }
                        )
                    }
                }
                .padding(spacing)

                Text("\(vm.results.count) result\(vm.results.count == 1 ? "" : "s") found")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.bottom, KPDimensions.paddingL)
            }
        }
    }

    // MARK: - Search History

    @ViewBuilder
    private func searchHistoryList(vm: SearchViewModel) -> some View {
        List {
            Section {
                ForEach(vm.searchHistory, id: \.self) { historyQuery in
                    Button {
                        vm.searchFromHistory(historyQuery)
                    } label: {
                        HStack(spacing: KPDimensions.spacingM) {
                            Image(systemName: "clock.arrow.circlepath")
                                .foregroundStyle(.secondary)
                            Text(historyQuery)
                                .foregroundStyle(.primary)
                            Spacer()
                            Image(systemName: "arrow.up.left")
                                .font(.caption)
                                .foregroundStyle(.tertiary)
                        }
                    }
                    .swipeActions(edge: .trailing) {
                        Button(role: .destructive) {
                            vm.removeHistoryItem(historyQuery)
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                    }
                }
            } header: {
                HStack {
                    Text("Recent Searches")
                    Spacer()
                    Button("Clear All") {
                        vm.clearHistory()
                    }
                    .font(.caption)
                }
            }
        }
        .listStyle(.insetGrouped)
    }

    // MARK: - States

    private var initialState: some View {
        VStack(spacing: KPDimensions.spacingL) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 64))
                .foregroundStyle(Color.kidPlayerPrimary.opacity(0.5))

            Text("Start Searching")
                .font(.title2.weight(.bold))

            Text("Find your favorite videos")
                .font(.body)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private func noResultsState(query: String) -> some View {
        VStack(spacing: KPDimensions.spacingL) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 64))
                .foregroundStyle(.secondary.opacity(0.5))

            Text("No Results Found")
                .font(.title2.weight(.bold))

            Text("No videos match \"\(query)\"")
                .font(.body)
                .foregroundStyle(.secondary)
        }
    }
}
