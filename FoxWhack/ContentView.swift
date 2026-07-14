//
//  ContentView.swift
//  FoxWhack
//
//  Created by SHIH-YING PAN on 2026/7/14.
//

import SwiftUI

struct ContentView: View {
    @State private var game = GameModel()

    var body: some View {
        ZStack {
            ArcticBackground()

            GameScreen(game: game)
                .blur(radius: game.phase == .ready || game.phase == .gameOver ? 2 : 0)
                .allowsHitTesting(game.phase == .playing)

            if game.phase == .ready {
                WelcomeCard(bestScore: game.bestScore, onStart: game.startGame)
                    .transition(.scale(scale: 0.86).combined(with: .opacity))
            } else if game.phase == .countdown {
                CountdownView(value: game.countdownValue)
                    .transition(.opacity)
            } else if game.phase == .gameOver {
                ResultCard(
                    score: game.score,
                    bestScore: game.bestScore,
                    onReplay: game.startGame,
                    onHome: game.resetGame
                )
                .transition(.scale(scale: 0.86).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.45, dampingFraction: 0.78), value: game.phase)
        .sensoryFeedback(.impact(weight: .medium), trigger: game.hitFeedback)
        .preferredColorScheme(.dark)
    }
}

private struct GameScreen: View {
    let game: GameModel

    var body: some View {
        GeometryReader { proxy in
            ScrollView {
                VStack(spacing: 18) {
                    GameHeader(
                        score: game.score,
                        bestScore: game.bestScore,
                        timeRemaining: game.timeRemaining,
                        combo: game.combo
                    )

                    GameBoard(
                        activeHole: game.activeHole,
                        foxKind: game.activeFox,
                        hitHole: game.hitHole,
                        hitPoints: game.hitPoints,
                        onHit: game.hit
                    )
                    .frame(maxWidth: 430)

                    GameTip(combo: game.combo)
                }
                .frame(minHeight: proxy.size.height)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 18)
                .padding(.vertical, 14)
            }
            .scrollIndicators(.hidden)
        }
    }
}

private struct GameHeader: View {
    let score: Int
    let bestScore: Int
    let timeRemaining: Int
    let combo: Int

    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: "snowflake")
                    .foregroundStyle(.cyan)
                Text("極地狐出沒！")
                    .font(.title2.weight(.black))
                Image(systemName: "snowflake")
                    .foregroundStyle(.cyan)
            }

            HStack(spacing: 10) {
                StatPill(icon: "star.fill", title: "分數", value: score, tint: .yellow)
                StatPill(icon: "crown.fill", title: "最高", value: bestScore, tint: .orange)
                TimePill(timeRemaining: timeRemaining)
            }

            if combo >= 2 {
                Text("連擊 x\(combo)", comment: "Current consecutive hit count.")
                    .font(.headline.weight(.black))
                    .foregroundStyle(.yellow)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 6)
                    .background(.orange.opacity(0.22), in: Capsule())
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .animation(.bouncy, value: combo)
    }
}

private struct StatPill: View {
    let icon: String
    let title: LocalizedStringKey
    let value: Int
    let tint: Color

    var body: some View {
        HStack(spacing: 7) {
            Image(systemName: icon)
                .foregroundStyle(tint)
            VStack(alignment: .leading, spacing: 0) {
                Text(title)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.65))
                Text(value, format: .number)
                    .font(.headline.monospacedDigit().weight(.black))
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 9)
        .background(.white.opacity(0.1), in: RoundedRectangle(cornerRadius: 16))
        .overlay {
            RoundedRectangle(cornerRadius: 16)
                .stroke(.white.opacity(0.12), lineWidth: 1)
        }
    }
}

private struct TimePill: View {
    let timeRemaining: Int

    var body: some View {
        HStack(spacing: 7) {
            Image(systemName: "timer")
                .foregroundStyle(timeRemaining <= 5 ? .red : .cyan)
            VStack(alignment: .leading, spacing: 0) {
                Text("時間")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.65))
                Text("\(timeRemaining) 秒", comment: "Remaining seconds in the game.")
                    .font(.headline.monospacedDigit().weight(.black))
                    .foregroundStyle(timeRemaining <= 5 ? .red : .white)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 9)
        .background(.white.opacity(0.1), in: RoundedRectangle(cornerRadius: 16))
        .overlay {
            RoundedRectangle(cornerRadius: 16)
                .stroke(timeRemaining <= 5 ? .red.opacity(0.6) : .white.opacity(0.12), lineWidth: 1)
        }
        .animation(.easeInOut(duration: 0.2), value: timeRemaining)
    }
}

private struct GameBoard: View {
    let activeHole: HoleSlot?
    let foxKind: FoxKind
    let hitHole: HoleSlot?
    let hitPoints: Int
    let onHit: (HoleSlot) -> Void

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: 3)

    var body: some View {
        LazyVGrid(columns: columns, spacing: 4) {
            ForEach(HoleSlot.allCases) { hole in
                FoxHole(
                    isActive: activeHole == hole,
                    isHit: hitHole == hole,
                    foxKind: foxKind,
                    hitPoints: hitPoints,
                    onTap: { onHit(hole) }
                )
                .aspectRatio(0.95, contentMode: .fit)
            }
        }
        .padding(10)
        .background(.blue.opacity(0.1), in: RoundedRectangle(cornerRadius: 30))
        .overlay {
            RoundedRectangle(cornerRadius: 30)
                .stroke(.white.opacity(0.12), lineWidth: 1)
        }
    }
}

private struct FoxHole: View {
    let isActive: Bool
    let isHit: Bool
    let foxKind: FoxKind
    let hitPoints: Int
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            ZStack(alignment: .bottom) {
                SnowBank()

                Ellipse()
                    .fill(Color(red: 0.03, green: 0.1, blue: 0.18))
                    .frame(height: 32)
                    .padding(.horizontal, 10)
                    .offset(y: -18)

                ArcticFox(kind: foxKind, isBonked: isHit)
                    .frame(width: 82, height: 86)
                    .offset(y: isActive || isHit ? -25 : 62)
                    .opacity(isActive || isHit ? 1 : 0)
                    .rotationEffect(.degrees(isHit ? 10 : 0))

                FrontSnowLip()

                if isHit {
                    HitEffect(points: hitPoints)
                        .offset(y: -73)
                        .transition(.scale(scale: 0.5).combined(with: .opacity))
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .animation(.spring(response: 0.27, dampingFraction: 0.62), value: isActive)
        .animation(.spring(response: 0.2, dampingFraction: 0.55), value: isHit)
        .accessibilityLabel(isActive ? "北極狐出現了" : "空的雪洞")
        .accessibilityHint(isActive ? "點兩下擊中北極狐" : "等待北極狐出現")
    }
}

private struct SnowBank: View {
    var body: some View {
        ZStack(alignment: .bottom) {
            RoundedRectangle(cornerRadius: 28)
                .fill(Color(red: 0.75, green: 0.9, blue: 0.98).opacity(0.55))
                .frame(height: 55)
            Circle()
                .fill(.white.opacity(0.88))
                .frame(width: 58, height: 58)
                .offset(x: -27, y: -5)
            Circle()
                .fill(.white.opacity(0.92))
                .frame(width: 70, height: 60)
                .offset(x: 26, y: -2)
        }
        .padding(.horizontal, 3)
        .padding(.bottom, 5)
    }
}

private struct FrontSnowLip: View {
    var body: some View {
        Capsule()
            .fill(
                LinearGradient(
                    colors: [.white, Color(red: 0.7, green: 0.88, blue: 0.97)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .frame(height: 24)
            .padding(.horizontal, 7)
            .offset(y: -9)
            .shadow(color: .blue.opacity(0.25), radius: 5, y: 4)
    }
}

private struct ArcticFox: View {
    let kind: FoxKind
    let isBonked: Bool

    var body: some View {
        ZStack {
            Image("ArcticFoxAI")
                .resizable()
                .interpolation(.high)
                .aspectRatio(contentMode: .fit)
                .colorMultiply(
                    kind == .golden
                        ? Color(red: 1, green: 0.78, blue: 0.22)
                        : .white
                )
                .shadow(color: .blue.opacity(0.25), radius: 5, y: 3)

            if isBonked {
                Text("×  ×")
                    .font(.headline.weight(.black))
                    .foregroundStyle(Color(red: 0.08, green: 0.16, blue: 0.22))
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2)
                    .background(
                        kind == .golden
                            ? Color(red: 1, green: 0.78, blue: 0.22).opacity(0.92)
                            : Color.white.opacity(0.92),
                        in: Capsule()
                    )
                    .offset(y: -6)
            }

            if kind == .golden {
                Image(systemName: "sparkles")
                    .font(.title3.weight(.bold))
                    .foregroundStyle(.white)
                    .offset(x: 34, y: -31)
            }
        }
        .accessibilityHidden(true)
    }
}

private struct HitEffect: View {
    let points: Int

    var body: some View {
        VStack(spacing: -7) {
            Text("🔨")
                .font(.title)
                .rotationEffect(.degrees(-24))
            Text("+\(points)", comment: "Points earned from the latest hit.")
                .font(.title3.monospacedDigit().weight(.black))
                .foregroundStyle(.yellow)
                .shadow(color: .orange, radius: 4)
        }
    }
}

private struct GameTip: View {
    let combo: Int

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "hand.tap.fill")
                .foregroundStyle(.cyan)
            Text(combo >= 4 ? "好手感！繼續連擊！" : "看到北極狐就快點敲下去！")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white.opacity(0.78))
        }
        .padding(.bottom, 4)
    }
}

private struct WelcomeCard: View {
    let bestScore: Int
    let onStart: () -> Void

    var body: some View {
        CardContainer {
            ArcticFox(kind: .arctic, isBonked: false)
                .frame(width: 110, height: 110)
                .padding(.top, 6)

            Text("打北極狐")
                .font(.largeTitle.weight(.black))
            Text("雪地裡的可愛反應力挑戰")
                .font(.headline)
                .foregroundStyle(.white.opacity(0.72))

            Label("最高分 \(bestScore)", systemImage: "crown.fill")
                .font(.subheadline.weight(.bold))
                .foregroundStyle(.yellow)
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .background(.yellow.opacity(0.14), in: Capsule())

            PrimaryButton(title: "開始遊戲", icon: "play.fill", action: onStart)

            Text("30 秒內盡量敲中更多狐狸，金色狐狸有額外分數！")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.58))
                .multilineTextAlignment(.center)
        }
    }
}

private struct CountdownView: View {
    let value: Int

    var body: some View {
        VStack(spacing: 12) {
            Text(value, format: .number)
                .font(.system(.largeTitle, design: .rounded, weight: .black))
                .foregroundStyle(.white)
                .frame(width: 120, height: 120)
                .background(.cyan.opacity(0.25), in: Circle())
                .overlay {
                    Circle().stroke(.cyan, lineWidth: 5)
                }
                .id(value)
                .transition(.scale.combined(with: .opacity))
            Text("準備好囉！")
                .font(.title2.weight(.bold))
        }
        .shadow(color: .cyan.opacity(0.7), radius: 18)
        .animation(.spring(response: 0.3, dampingFraction: 0.6), value: value)
    }
}

private struct ResultCard: View {
    let score: Int
    let bestScore: Int
    let onReplay: () -> Void
    let onHome: () -> Void

    var body: some View {
        CardContainer {
            Text(score >= bestScore && score > 0 ? "🏆" : "❄️")
                .font(.system(size: 58))
            Text("時間到！")
                .font(.largeTitle.weight(.black))
            Text("本次得分")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white.opacity(0.65))
            Text(score, format: .number)
                .font(.system(.largeTitle, design: .rounded, weight: .black))
                .foregroundStyle(.yellow)
            Text("最高分 \(bestScore)")
                .font(.headline.weight(.bold))

            PrimaryButton(title: "再玩一次", icon: "arrow.clockwise", action: onReplay)

            Button(action: onHome) {
                Label("回到首頁", systemImage: "house.fill")
                    .font(.headline.weight(.bold))
                    .foregroundStyle(.white.opacity(0.78))
            }
            .buttonStyle(.plain)
            .padding(.top, 2)
        }
    }
}

private struct CardContainer<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        VStack(spacing: 15) {
            content
        }
        .padding(26)
        .frame(maxWidth: 345)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 32))
        .overlay {
            RoundedRectangle(cornerRadius: 32)
                .stroke(.white.opacity(0.22), lineWidth: 1.5)
        }
        .shadow(color: .black.opacity(0.3), radius: 28, y: 16)
        .padding(24)
    }
}

private struct PrimaryButton: View {
    let title: LocalizedStringKey
    let icon: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.title3.weight(.black))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 15)
                .foregroundStyle(Color(red: 0.03, green: 0.14, blue: 0.22))
                .background(
                    LinearGradient(colors: [.white, .cyan.opacity(0.85)], startPoint: .top, endPoint: .bottom),
                    in: Capsule()
                )
        }
        .buttonStyle(.plain)
        .shadow(color: .cyan.opacity(0.35), radius: 10, y: 5)
    }
}

private struct ArcticBackground: View {
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.02, green: 0.08, blue: 0.17),
                    Color(red: 0.03, green: 0.22, blue: 0.34),
                    Color(red: 0.08, green: 0.35, blue: 0.45)
                ],
                startPoint: .top,
                endPoint: .bottom
            )

            RadialGradient(
                colors: [.cyan.opacity(0.28), .clear],
                center: .topTrailing,
                startRadius: 10,
                endRadius: 380
            )

            SnowfallPattern()
        }
        .ignoresSafeArea()
    }
}

private struct SnowfallPattern: View {
    private let flakes: [Snowflake] = [
        .init(x: 0.08, y: 0.09, size: 3), .init(x: 0.24, y: 0.17, size: 5),
        .init(x: 0.42, y: 0.08, size: 3), .init(x: 0.65, y: 0.14, size: 4),
        .init(x: 0.87, y: 0.07, size: 6), .init(x: 0.95, y: 0.27, size: 3),
        .init(x: 0.12, y: 0.36, size: 5), .init(x: 0.36, y: 0.31, size: 3),
        .init(x: 0.72, y: 0.37, size: 5), .init(x: 0.84, y: 0.49, size: 3),
        .init(x: 0.18, y: 0.59, size: 4), .init(x: 0.52, y: 0.54, size: 5),
        .init(x: 0.93, y: 0.68, size: 5), .init(x: 0.07, y: 0.78, size: 3),
        .init(x: 0.31, y: 0.86, size: 6), .init(x: 0.68, y: 0.81, size: 3),
        .init(x: 0.86, y: 0.92, size: 4)
    ]

    var body: some View {
        GeometryReader { proxy in
            ForEach(flakes) { flake in
                Circle()
                    .fill(.white.opacity(0.52))
                    .frame(width: flake.size, height: flake.size)
                    .position(x: proxy.size.width * flake.x, y: proxy.size.height * flake.y)
            }
        }
        .accessibilityHidden(true)
    }
}

private struct Snowflake: Identifiable {
    let id = UUID()
    let x: CGFloat
    let y: CGFloat
    let size: CGFloat
}

#Preview {
    ContentView()
}
