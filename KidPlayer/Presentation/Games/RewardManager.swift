import Foundation
import SwiftData
import os

/// Manages persistent star rewards across all games.
final class RewardManager {
    private let modelContext: ModelContext
    private let logger = Logger(subsystem: "com.kidplayer.app", category: "Rewards")

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    /// Get total stars earned
    var totalStars: Int {
        let descriptor = FetchDescriptor<PlayerRewardModel>()
        guard let reward = try? modelContext.fetch(descriptor).first else { return 0 }
        return reward.totalStars
    }

    /// Add stars earned from a game
    func addStars(_ count: Int) {
        guard count > 0 else { return }

        let descriptor = FetchDescriptor<PlayerRewardModel>()
        if let reward = try? modelContext.fetch(descriptor).first {
            reward.totalStars += count
            reward.lastUpdated = Date()
        } else {
            let reward = PlayerRewardModel(totalStars: count)
            modelContext.insert(reward)
        }
        try? modelContext.save()
        logger.info("Added \(count) stars. Total: \(self.totalStars)")
    }
}
