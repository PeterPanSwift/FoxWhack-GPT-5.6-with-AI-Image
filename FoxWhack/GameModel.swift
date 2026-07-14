import Foundation
import Observation

enum GamePhase: Equatable {
    case ready
    case countdown
    case playing
    case gameOver
}

enum FoxKind: Equatable {
    case arctic
    case golden

    var points: Int {
        switch self {
        case .arctic: 10
        case .golden: 25
        }
    }
}

enum HoleSlot: Int, CaseIterable, Identifiable {
    case topLeading
    case topCenter
    case topTrailing
    case middleLeading
    case middleCenter
    case middleTrailing
    case bottomLeading
    case bottomCenter
    case bottomTrailing

    var id: Int { rawValue }
}

@MainActor
@Observable
final class GameModel {
    private static let roundDuration = 30.0
    private static let bestScoreKey = "bestScore"

    var phase: GamePhase = .ready
    var score = 0
    var combo = 0
    var timeRemaining = Int(roundDuration)
    var countdownValue = 3
    var activeHole: HoleSlot?
    var activeFox: FoxKind = .arctic
    var hitHole: HoleSlot?
    var hitPoints = 0
    var hitFeedback = 0
    var bestScore: Int

    @ObservationIgnored private var countdownTask: Task<Void, Never>?
    @ObservationIgnored private var clockTask: Task<Void, Never>?
    @ObservationIgnored private var spawnTask: Task<Void, Never>?
    @ObservationIgnored private var effectTask: Task<Void, Never>?
    @ObservationIgnored private var roundEndDate: Date?
    @ObservationIgnored private var previousHole: HoleSlot?

    init() {
        bestScore = UserDefaults.standard.integer(forKey: Self.bestScoreKey)
    }

    deinit {
        countdownTask?.cancel()
        clockTask?.cancel()
        spawnTask?.cancel()
        effectTask?.cancel()
    }

    func startGame() {
        cancelTasks()
        score = 0
        combo = 0
        timeRemaining = Int(Self.roundDuration)
        countdownValue = 3
        activeHole = nil
        hitHole = nil
        previousHole = nil
        phase = .countdown

        countdownTask = Task { [weak self] in
            guard let self else { return }

            for value in stride(from: 3, through: 1, by: -1) {
                guard !Task.isCancelled else { return }
                countdownValue = value
                try? await Task.sleep(for: .milliseconds(720))
            }

            guard !Task.isCancelled else { return }
            beginRound()
        }
    }

    func resetGame() {
        cancelTasks()
        phase = .ready
        score = 0
        combo = 0
        timeRemaining = Int(Self.roundDuration)
        activeHole = nil
        hitHole = nil
    }

    func hit(_ hole: HoleSlot) {
        guard phase == .playing, activeHole == hole else { return }

        let basePoints = activeFox.points
        let comboBonus = min(combo, 8) * 2
        hitPoints = basePoints + comboBonus
        score += hitPoints
        combo += 1
        hitHole = hole
        activeHole = nil
        hitFeedback += 1

        effectTask?.cancel()
        effectTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(430))
            guard !Task.isCancelled else { return }
            self?.hitHole = nil
        }
    }

    private func beginRound() {
        phase = .playing
        roundEndDate = Date().addingTimeInterval(Self.roundDuration)
        spawnFox()

        clockTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self, let roundEndDate else { return }
                let seconds = max(0, roundEndDate.timeIntervalSinceNow)
                timeRemaining = Int(ceil(seconds))

                if seconds <= 0 {
                    finishRound()
                    return
                }
                try? await Task.sleep(for: .milliseconds(100))
            }
        }

        spawnTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self, let roundEndDate else { return }
                let elapsed = Self.roundDuration - roundEndDate.timeIntervalSinceNow
                let interval = max(0.38, 0.78 - elapsed * 0.012)
                try? await Task.sleep(for: .seconds(interval))
                guard !Task.isCancelled, phase == .playing else { return }
                spawnFox()
            }
        }
    }

    private func spawnFox() {
        if activeHole != nil {
            combo = 0
        }

        let candidates = HoleSlot.allCases.filter { $0 != previousHole }
        let nextHole = candidates.randomElement() ?? .middleCenter
        previousHole = nextHole
        activeFox = Int.random(in: 0..<7) == 0 ? .golden : .arctic
        activeHole = nextHole
    }

    private func finishRound() {
        clockTask?.cancel()
        spawnTask?.cancel()
        activeHole = nil
        hitHole = nil
        combo = 0
        phase = .gameOver

        if score > bestScore {
            bestScore = score
            UserDefaults.standard.set(bestScore, forKey: Self.bestScoreKey)
        }
    }

    private func cancelTasks() {
        countdownTask?.cancel()
        clockTask?.cancel()
        spawnTask?.cancel()
        effectTask?.cancel()
        countdownTask = nil
        clockTask = nil
        spawnTask = nil
        effectTask = nil
        roundEndDate = nil
    }
}
