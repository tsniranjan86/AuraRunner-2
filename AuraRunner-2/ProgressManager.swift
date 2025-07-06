import Foundation

class ProgressManager: ObservableObject {
    static let shared = ProgressManager()

    @Published var badges: [Badge]
    @Published var dailyChallenges: [DailyChallenge]

    private let badgesKey = "badgesProgress"
    private let dailyChallengesKey = "dailyChallenges"
    private let lastChallengeDateKey = "lastChallengeDate"
    
    // Game stats that will be updated
    private var totalEnemiesDestroyed = 0
    private var totalOrbsCollected = 0
    private var totalBossesDefeated = 0
    private var highestScore = 0
    private var totalItemsUnlocked = 0

    private init() {
        self.badges = Self.loadBadges()
        self.dailyChallenges = Self.loadDailyChallenges()
        
        // Check if we need to generate new daily challenges
        checkForNewDailyChallenges()
    }

    // MARK: - Daily Challenges
    private func checkForNewDailyChallenges() {
        let today = Calendar.current.startOfDay(for: Date())
        let lastDate = UserDefaults.standard.object(forKey: lastChallengeDateKey) as? Date ?? Date.distantPast
        
        if today > lastDate {
            generateNewDailyChallenges()
            UserDefaults.standard.set(today, forKey: lastChallengeDateKey)
        }
    }
    
    private func generateNewDailyChallenges() {
        var challenges: [DailyChallenge] = []
        challenges.append(DailyChallenge(description: "Destroy 25 enemies", progress: 0, goal: 25, reward: 100))
        challenges.append(DailyChallenge(description: "Collect 200 orbs", progress: 0, goal: 200, reward: 150))
        challenges.append(DailyChallenge(description: "Score 1,000 points in one run", progress: 0, goal: 1000, reward: 200))
        
        self.dailyChallenges = challenges
        saveDailyChallenges()
    }
    
    // MARK: - Badges
    static func loadBadges() -> [Badge] {
        if let data = UserDefaults.standard.data(forKey: "badgesProgress") {
            if let decoded = try? JSONDecoder().decode([Badge].self, from: data) {
                return decoded
            }
        }
        // If no saved data, create a fresh set
        return BadgeType.allCases.map { Badge(id: $0, progress: 0) }
    }
    
    static func loadDailyChallenges() -> [DailyChallenge] {
        if let data = UserDefaults.standard.data(forKey: "dailyChallenges") {
            if let decoded = try? JSONDecoder().decode([DailyChallenge].self, from: data) {
                return decoded
            }
        }
        return []
    }
    
    // MARK: - Saving and Updating Progress
    private func saveBadges() {
        if let encoded = try? JSONEncoder().encode(badges) {
            UserDefaults.standard.set(encoded, forKey: badgesKey)
        }
    }
    
    private func saveDailyChallenges() {
        if let encoded = try? JSONEncoder().encode(dailyChallenges) {
            UserDefaults.standard.set(encoded, forKey: dailyChallengesKey)
        }
    }
}