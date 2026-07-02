import SwiftUI

/// Survivor profile — identity, XP, stats, this week, medals, settings.
struct ProfileView: View {
    @ObservedObject var game: GameState
    var onTab: (Int) -> Void = { _ in }

    var body: some View {
        ArcadeScreen(background: AscendColor.screen) {
            VStack(spacing: 0) {
                FakeStatusBar()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 18) {
                        identity
                        xpBar
                        statsGrid
                        thisWeek
                        medals
                        settingsRow
                    }
                    .padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 20)
                }
                AscendTabBar(tabs: ["SECTOR", "REFUGIO", "PERFIL"], activeIndex: 2, onTap: onTab)
            }
        }
    }

    private var identity: some View {
        HStack(spacing: 16) {
            ClassAvatar(klass: game.klass, size: 72, glow: true)
            VStack(alignment: .leading, spacing: 5) {
                Text("SUPERVIVIENTE")
                    .font(.system(size: 19, weight: .bold, design: .monospaced)).tracking(2)
                    .foregroundStyle(AscendColor.textHi)
                HStack(spacing: 7) {
                    ClassEmblem(klass: game.klass, size: 16)
                    Text("\(game.klass.name) · NV \(String(format: "%02d", game.level))")
                        .font(.system(size: 10, weight: .bold, design: .monospaced)).tracking(2)
                        .foregroundStyle(AscendColor.textMid)
                }
            }
            Spacer()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var xpBar: some View {
        VStack(spacing: 6) {
            HStack {
                Text("XP").font(.system(size: 9, design: .monospaced)).tracking(2).foregroundStyle(AscendColor.textLow)
                Spacer()
                Text("\(String(format: "%05d", game.xp)) / \(String(format: "%05d", game.levelCeilXP)) → NV \(String(format: "%02d", game.level + 1))")
                    .font(.system(size: 9, design: .monospaced)).tracking(1).foregroundStyle(AscendColor.cyan)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 6).fill(AscendColor.panelDeep)
                    RoundedRectangle(cornerRadius: 6).fill(AscendColor.cyan)
                        .frame(width: max(6, geo.size.width * game.levelProgress))
                }
            }
            .frame(height: 16)
            .overlay(RoundedRectangle(cornerRadius: 6).stroke(AscendColor.border, lineWidth: 2))
            .compositingGroup().ascendHardShadow(offset: 3)
        }
    }

    private var statsGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
            statCard("RACHA ACTUAL", String(format: "%03d", game.streak), AscendColor.amber)
            statCard("REPS TOTALES", String(format: "%05d", game.totalReps), AscendColor.green)
            statCard("SECTORES", String(format: "%03d", game.currentDay > game.totalDays ? 1 : 0), AscendColor.textHi)
            statCard("INCURSIONES", String(format: "%03d", game.raidsWon), AscendColor.red)
        }
    }

    private func statCard(_ label: LocalizedStringKey, _ value: String, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label).font(.system(size: 9, design: .monospaced)).tracking(2).foregroundStyle(AscendColor.textLow)
            Text(value).font(.system(size: 24, weight: .bold, design: .monospaced)).foregroundStyle(color)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 14).padding(.vertical, 12)
        .background(RoundedRectangle(cornerRadius: 10).fill(AscendColor.panel))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(AscendColor.border, lineWidth: 2))
        .compositingGroup().ascendHardShadow(offset: 4)
    }

    private var thisWeek: some View {
        let cal = Calendar.current
        let letters = cal.veryShortWeekdaySymbols   // locale-aware, Sun..Sat
        return VStack(alignment: .leading, spacing: 8) {
            Text("ESTA SEMANA").font(.system(size: 9, design: .monospaced)).tracking(2).foregroundStyle(AscendColor.textLow)
            HStack(spacing: 8) {
                ForEach(0..<7, id: \.self) { i in
                    let date = cal.date(byAdding: .day, value: i - 6, to: Date()) ?? Date()
                    let isToday = i == 6
                    let done = game.playedDates.contains(GameState.dayString(date))
                    let wd = (cal.component(.weekday, from: date) - 1) % 7
                    VStack(spacing: 4) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 6)
                                .fill(isToday ? AscendColor.cardSelBg : (done ? AscendColor.greenDeep : AscendColor.panelDeep))
                            RoundedRectangle(cornerRadius: 6)
                                .stroke(isToday || done ? AscendColor.green : AscendColor.border, lineWidth: 2)
                            if isToday { Text("HOY").font(.system(size: 9, weight: .bold, design: .monospaced)).foregroundStyle(AscendColor.green) }
                            else if done { Text("✓").font(.system(size: 12, weight: .bold)).foregroundStyle(AscendColor.ink) }
                        }
                        .frame(height: 34)
                        Text(letters[wd]).font(.system(size: 8, design: .monospaced)).foregroundStyle(AscendColor.textLow)
                    }
                }
            }
        }
    }

    private var medals: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("MEDALLAS").font(.system(size: 9, design: .monospaced)).tracking(2).foregroundStyle(AscendColor.textLow)
            HStack(spacing: 12) {
                medal("★", "PERFECTO", AscendColor.amber, unlocked: game.streak > 0)
                medal("▦", "MURO x100", AscendColor.green, unlocked: game.totalReps >= 100)
                medal("▓", "1ª INCURSIÓN", AscendColor.red, unlocked: game.raidsWon >= 1)
                lockedMedal()
                lockedMedal()
            }
        }
    }

    private func medal(_ icon: String, _ label: String, _ color: Color, unlocked: Bool) -> some View {
        VStack(spacing: 2) {
            Text(unlocked ? icon : "?").font(.system(size: 16, weight: .bold)).foregroundStyle(unlocked ? color : AscendColor.textFaint)
            if unlocked {
                Text(LocalizedStringKey(label)).font(.system(size: 6, design: .monospaced)).tracking(1)
                    .foregroundStyle(AscendColor.textMid).lineLimit(1).minimumScaleFactor(0.7)
            }
        }
        .frame(width: 58, height: 58)
        .background(RoundedRectangle(cornerRadius: 10).fill(AscendColor.panel))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(unlocked ? color : AscendColor.border, lineWidth: 2))
        .compositingGroup().ascendHardShadow(offset: 3)
        .opacity(unlocked ? 1 : 0.7)
    }

    private func lockedMedal() -> some View { medal("", "", AscendColor.textFaint, unlocked: false) }

    private var settingsRow: some View {
        HStack {
            Text("AJUSTES · CÁMARA · AVISOS")
                .font(.system(size: 11, design: .monospaced)).tracking(2).foregroundStyle(AscendColor.textMid)
            Spacer()
            Text("►").font(.system(size: 12)).foregroundStyle(AscendColor.textLow)
        }
        .padding(.horizontal, 16).padding(.vertical, 13)
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(AscendColor.border, lineWidth: 2))
    }
}

/// Refugio (shelter) — not designed yet; placeholder so the tab is real.
struct ShelterView: View {
    var onTab: (Int) -> Void = { _ in }
    var body: some View {
        ArcadeScreen(background: AscendColor.screen) {
            VStack(spacing: 0) {
                FakeStatusBar()
                Spacer()
                VStack(spacing: 14) {
                    Image(systemName: "house.fill").font(.system(size: 44)).foregroundStyle(AscendColor.green).ascendGlow()
                    Text("REFUGIO").font(.system(size: 22, weight: .bold, design: .monospaced)).tracking(3).foregroundStyle(AscendColor.textHi)
                    Text("PRÓXIMAMENTE").font(.system(size: 11, design: .monospaced)).tracking(3).foregroundStyle(AscendColor.textLow)
                }
                Spacer()
                AscendTabBar(tabs: ["SECTOR", "REFUGIO", "PERFIL"], activeIndex: 1, onTap: onTab)
            }
        }
    }
}

#Preview { ProfileView(game: GameState()).preferredColorScheme(.dark) }
