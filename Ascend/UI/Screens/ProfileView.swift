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
                        iconPicker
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
            statCard("RACHA ACTUAL", String(format: "%03d", game.currentStreak), AscendColor.amber)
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
        let unlocked = Achievements.unlockedCount(game)
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("MEDALLAS").font(.system(size: 9, design: .monospaced)).tracking(2).foregroundStyle(AscendColor.textLow)
                Spacer()
                Text("\(unlocked)/\(Achievements.all.count)")
                    .font(.system(size: 9, weight: .bold, design: .monospaced)).tracking(1)
                    .foregroundStyle(AscendColor.textMid)
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 3), spacing: 14) {
                ForEach(Achievements.all) { badge($0) }
            }
        }
    }

    @ViewBuilder private func badgeIcon(_ a: Achievement, done: Bool) -> some View {
        Image(a.imageName).resizable().scaledToFit().padding(7)
            .grayscale(done ? 0 : 1).opacity(done ? 1 : 0.4)
    }

    private func badge(_ a: Achievement) -> some View {
        let val = a.current(game)
        let done = a.isUnlocked(game)
        return VStack(spacing: 6) {
            badgeIcon(a, done: done)
                .frame(maxWidth: .infinity).frame(height: 58)
                .background(RoundedRectangle(cornerRadius: 10).fill(done ? a.accent.opacity(0.14) : AscendColor.panel))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(done ? a.accent : AscendColor.border, lineWidth: 2))
                .compositingGroup().ascendHardShadow(offset: 3)
            Text(a.title)
                .font(.system(size: 7, weight: .bold, design: .monospaced)).tracking(0.5)
                .foregroundStyle(done ? AscendColor.textHi : AscendColor.textLow)
                .multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.75)
                .frame(height: 18)
            Text(done ? "✓" : "\(min(val, a.goal))/\(a.goal)")
                .font(.system(size: 8, weight: .bold, design: .monospaced))
                .foregroundStyle(done ? a.accent : AscendColor.textMid)
        }
    }

    // MARK: app icon picker

    /// Class-emblem alternate icons (Kling-generated). nil = default Visor icon.
    /// `preview` is a plain imageset copy — compiled alternate appiconsets can't
    /// be loaded via UIImage(named:).
    private static let icons: [(label: String, name: String?, preview: String)] = [
        ("VISOR", nil, "icon_preview_visor"),
        ("BASTIÓN", "AppIcon-Bastion", "icon_preview_bastion"),
        ("DEMOLEDOR", "AppIcon-Demolisher", "icon_preview_demolisher"),
        ("MENSAJERO", "AppIcon-Messenger", "icon_preview_messenger"),
        ("INGENIERO", "AppIcon-Engineer", "icon_preview_engineer"),
    ]

    @State private var currentIcon: String? = UIApplication.shared.alternateIconName

    private var iconPicker: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("ICONO DE LA APP")
                .font(.system(size: 9, design: .monospaced)).tracking(2)
                .foregroundStyle(AscendColor.textLow)
            HStack(spacing: 10) {
                ForEach(Self.icons, id: \.label) { icon in
                    Button {
                        UIApplication.shared.setAlternateIconName(icon.name) { error in
                            if error == nil { currentIcon = icon.name }
                        }
                    } label: {
                        VStack(spacing: 5) {
                            Image(icon.preview)
                                .resizable()
                                .frame(width: 52, height: 52)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .overlay(RoundedRectangle(cornerRadius: 12)
                                .stroke(currentIcon == icon.name ? AscendColor.green : AscendColor.border,
                                        lineWidth: currentIcon == icon.name ? 3 : 2))
                            Text(icon.label)
                                .font(.system(size: 7, weight: .bold, design: .monospaced)).tracking(1)
                                .foregroundStyle(currentIcon == icon.name ? AscendColor.green : AscendColor.textLow)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            .frame(maxWidth: .infinity)
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 10).fill(AscendColor.panel))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(AscendColor.border, lineWidth: 2))
        .compositingGroup().ascendHardShadow(offset: 4)
    }

    // MARK: settings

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

#Preview { ProfileView(game: GameState()).preferredColorScheme(.dark) }
