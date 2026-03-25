import Foundation
import SwiftData
import os

@Observable
final class SearchViewModel {
    private let repository: JellyfinRepositoryProtocol
    private let modelContext: ModelContext
    private let logger = Logger(subsystem: "com.kidplayer.app", category: "Search")

    var query = ""
    var results: [MediaItem] = []
    var searchHistory: [String] = []
    var isSearching = false
    var hasSearched = false
    var error: String?

    private let maxHistoryItems = 20

    init(repository: JellyfinRepositoryProtocol, modelContext: ModelContext) {
        self.repository = repository
        self.modelContext = modelContext
        loadHistory()
    }

    // MARK: - Search

    func search() {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        saveToHistory(trimmed)

        Task { @MainActor in
            isSearching = true
            hasSearched = true
            error = nil

            switch await repository.searchMediaItems(query: trimmed) {
            case .success(let items):
                results = items
                logger.info("Search '\(trimmed)' returned \(items.count) results")
            case .error(let message):
                error = message
                logger.error("Search failed: \(message ?? "")")
            case .loading:
                break
            }

            isSearching = false
        }
    }

    func onQueryChange(_ newQuery: String) {
        query = newQuery
        if newQuery.isEmpty {
            results = []
            hasSearched = false
            error = nil
        }
    }

    func clearSearch() {
        query = ""
        results = []
        hasSearched = false
        error = nil
    }

    func searchFromHistory(_ historyQuery: String) {
        query = historyQuery
        search()
    }

    // MARK: - History

    private func loadHistory() {
        let descriptor = FetchDescriptor<SearchHistoryModel>(
            sortBy: [SortDescriptor(\.searchedAt, order: .reverse)]
        )
        let models = (try? modelContext.fetch(descriptor)) ?? []
        searchHistory = models.prefix(maxHistoryItems).map(\.query)
    }

    private func saveToHistory(_ query: String) {
        // Remove existing entry if present
        let descriptor = FetchDescriptor<SearchHistoryModel>()
        if let existing = try? modelContext.fetch(descriptor) {
            for item in existing where item.query == query {
                modelContext.delete(item)
            }
        }

        // Add new entry
        let model = SearchHistoryModel(query: query)
        modelContext.insert(model)
        try? modelContext.save()

        // Reload
        loadHistory()
    }

    func clearHistory() {
        try? modelContext.delete(model: SearchHistoryModel.self)
        try? modelContext.save()
        searchHistory = []
    }

    func removeHistoryItem(_ query: String) {
        let descriptor = FetchDescriptor<SearchHistoryModel>()
        if let items = try? modelContext.fetch(descriptor) {
            for item in items where item.query == query {
                modelContext.delete(item)
            }
        }
        try? modelContext.save()
        loadHistory()
    }
}
