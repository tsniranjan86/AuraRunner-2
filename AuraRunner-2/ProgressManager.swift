import Foundation

class ProgressManager: ObservableObject {
    static let shared = ProgressManager()

    @Published var badges: [Badge]
    @Published var dailyChallenges: [DailyChallenge]
    @Published var justUnlockedBadge: BadgeType? = nil
    
    private let badgesKey = "badgesProgress"
    private let dailyChallengesKey = "dailyChallenges"
    private let lastChallengeDateKey = "lastChallengeDate"

    private init() {
        self.badges = Self.loadBadges()
        self.dailyChallenges = Self.loadDailyChallenges()
        checkForNewDailyChallenges()
    }

    // MARK: - Public Game Event Handlers
    func enemyDestroyed() {
        updateDailyChallenge(description: "Destroy 25 enemies", value: 1)
        updateBadge(type: .topGun, value: 1)
    }
    
    func orbCollected() {
        updateDailyChallenge(description: "Collect 200 orbs", value: 1)
        updateBadge(type: .orbCollector, value: 1)
    }

    func bossDefeated() {
        updateBadge(type: .vanquisher, value: 1)
    }
    
    func scoreUpdated(newScore: Int) {
        updateDailyChallenge(description: "Score 1,000 points in one run", value: Double(newScore), isCumulative: false)
        updateBadge(type: .highFlyer, value: Double(newScore), isCumulative: false)
    }
    
    func itemsUnlocked() {
        let unlockedModels = CustomizationManager.loadUnlockedModels().count
        let unlockedManeuvers = CustomizationManager.loadUnlockedManeuvers().count
        let total = Double(unlockedModels + unlockedManeuvers)
        updateBadge(type: .fullArsenal, value: total, isCumulative: false)
    }
    
    func survivorLevelReached(_ level: Int) {
        updateBadge(type: .survivor, value: Double(level), isCumulative: false)
    }

    // MARK: - Daily Challenges Logic
    private func updateDailyChallenge(description: String, value: Double, isCumulative: Bool = true) {
        if let index = dailyChallenges.firstIndex(where: { $0.description == description && !$0.isCompleted }) {
            if isCumulative {
                dailyChallenges[index].progress += value
            } else {
                dailyChallenges[index].progress = max(dailyChallenges[index].progress, value)
            }
            
            if dailyChallenges[index].isCompleted {
                CustomizationManager.addOrbs(dailyChallenges[index].reward)
            }
            saveDailyChallenges()
        }
    }

    private func checkForNewDailyChallenges() {
        let today = Calendar.current.startOfDay(for: Date())
        let lastDate = UserDefaults.standard.object(forKey: lastChallengeDateKey) as? Date ?? Date.distantPast
        
        if today > lastDate || dailyChallenges.isEmpty {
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
    
    // MARK: - Badges Logic
    private func updateBadge(type: BadgeType, value: Double, isCumulative: Bool = true) {
        if let index = badges.firstIndex(where: { $0.id == type }) {
            // Only update if the badge is not already completed
            guard !badges[index].isCompleted else { return }

            let oldValue = badges[index].progress

            if isCumulative {
                badges[index].progress += value
            } else {
                badges[index].progress = max(badges[index].progress, value)
            }

            // Check if the badge was just completed
            if badges[index].isCompleted && oldValue < badges[index].id.goal {
                // Award the orbs
                CustomizationManager.addOrbs(badges[index].id.reward)

                // Set the published property to trigger the UI alert
                DispatchQueue.main.async {
                    self.justUnlockedBadge = type
                }
            }

            saveBadges()
        }
    }

    // MARK: - Data Persistence
    static func loadBadges() -> [Badge] {
        if let data = UserDefaults.standard.data(forKey: "badgesProgress") {
            if let decoded = try? JSONDecoder().decode([Badge].self, from: data) {
                return decoded
            }
        }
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
