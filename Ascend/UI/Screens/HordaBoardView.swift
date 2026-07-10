import SwiftUI

/// CLASIFICACIÓN — the global La Horda board (CloudKit public DB, no Game
/// Center). First open asks for an alias; after that it shows HOY (today's
/// runs) and SIEMPRE (all-time bests), top 100, with the player highlighted.
struct HordaBoardView: View {
    @ObservedObject var game: GameState
    var onDone: () -> Void = {}

    @ObservedObject private var board = HordaBoard.shared
    @State private var tab = 0   // 0 HOY · 1 SIEMPRE
    @State private var aliasDraft = ""

    var body: some View {
        ArcadeScreen(background: AscendColor.screen) {
            VStack(spacing: 0) {
                header
                if game.hordaAlias == nil {
                    aliasForm
                } else {
                    tabs
                    boardList
                }
            }
        }
        .onAppear { board.load(day: GameState.dayString()) }
    }

    // MARK: header

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("∞ LA HORDA ∞").font(.system(size: 9, design: .monospaced)).tracking(3)
                    .foregroundStyle(AscendColor.textLow)
                Text("CLASIFICACIÓN").font(.system(size: 22, weight: .bold, design: .monospaced))
                    .tracking(2).foregroundStyle(AscendColor.cyan)
            }
            Spacer()
            Button(action: onDone) {
                Text("✕").font(.system(size: 18, weight: .bold, design: .monospaced))
                    .foregroundStyle(AscendColor.textMid)
                    .frame(width: 44, height: 44)
                    .background(RoundedRectangle(cornerRadius: 8).fill(AscendColor.panel))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(AscendColor.border, lineWidth: 2))
            }.buttonStyle(.plain)
        }
        .padding(.horizontal, 20).padding(.top, 18).padding(.bottom, 12)
    }

    // MARK: alias gate (first open)

    private var aliasForm: some View {
        VStack(spacing: 18) {
            Spacer()
            Text("ELIGE TU ALIAS").font(.system(size: 16, weight: .bold, design: .monospaced))
                .tracking(3).foregroundStyle(AscendColor.textHi)
            Text("ASÍ TE VERÁN LOS DEMÁS SUPERVIVIENTES")
                .font(.system(size: 10, design: .monospaced)).tracking(1)
                .foregroundStyle(AscendColor.textLow)
                .multilineTextAlignment(.center)

            TextField("", text: $aliasDraft, prompt: Text("ALIAS").foregroundStyle(AscendColor.textFaint))
                .font(.system(size: 22, weight: .bold, design: .monospaced))
                .foregroundStyle(AscendColor.green)
                .multilineTextAlignment(.center)
                .textInputAutocapitalization(.characters)
                .autocorrectionDisabled()
                .onChange(of: aliasDraft) { _, new in
                    aliasDraft = String(new.uppercased().prefix(12))
                }
                .padding(.vertical, 14)
                .background(RoundedRectangle(cornerRadius: 10).fill(AscendColor.panelDeep))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(AscendColor.green, lineWidth: 2))
                .padding(.horizontal, 40)

            ArcadePrimaryButton(title: "GUARDAR ►") {
                game.setHordaAlias(aliasDraft)
            }
            .padding(.horizontal, 40)
            .opacity(aliasDraft.trimmingCharacters(in: .whitespaces).isEmpty ? 0.4 : 1)
            .disabled(aliasDraft.trimmingCharacters(in: .whitespaces).isEmpty)
            Spacer()
            Spacer()
        }
    }

    // MARK: tabs

    private var tabs: some View {
        HStack(spacing: 10) {
            tabButton("HOY", 0)
            tabButton("SIEMPRE", 1)
        }
        .padding(.horizontal, 20).padding(.bottom, 12)
    }

    private func tabButton(_ label: LocalizedStringKey, _ index: Int) -> some View {
        Button { tab = index } label: {
            Text(label).font(.system(size: 12, weight: .bold, design: .monospaced)).tracking(3)
                .foregroundStyle(tab == index ? AscendColor.ink : AscendColor.textMid)
                .frame(maxWidth: .infinity).padding(.vertical, 11)
                .background(RoundedRectangle(cornerRadius: 8)
                    .fill(tab == index ? AscendColor.cyan : AscendColor.panel))
                .overlay(RoundedRectangle(cornerRadius: 8)
                    .stroke(tab == index ? AscendColor.cyan : AscendColor.border, lineWidth: 2))
        }.buttonStyle(.plain)
    }

    // MARK: board

    private var boardList: some View {
        Group {
            switch tab == 0 ? board.daily : board.allTime {
            case .idle, .loading:
                VStack { Spacer(); ProgressView().tint(AscendColor.green); Spacer() }
            case .error(let msg):
                message(msg, retry: true)
            case .entries(let entries) where entries.isEmpty:
                message(tab == 0 ? String(localized: "NADIE HA LUCHADO HOY · SÉ EL PRIMERO")
                                 : String(localized: "AÚN NO HAY SUPERVIVIENTES EN LA TABLA"))
            case .entries(let entries):
                ScrollView {
                    VStack(spacing: 8) {
                        ForEach(Array(entries.enumerated()), id: \.element.id) { rank, entry in
                            row(rank: rank + 1, entry: entry)
                        }
                    }
                    .padding(.horizontal, 20).padding(.bottom, 24)
                }
            }
        }
    }

    private func row(rank: Int, entry: HordaBoard.Entry) -> some View {
        HStack(spacing: 12) {
            Text(String(format: "%02d", rank))
                .font(.system(size: 13, weight: .bold, design: .monospaced))
                .foregroundStyle(rank <= 3 ? AscendColor.amber : AscendColor.textLow)
            Text(entry.alias)
                .font(.system(size: 13, weight: .bold, design: .monospaced)).tracking(1)
                .foregroundStyle(entry.isMe ? AscendColor.green : AscendColor.textHi)
                .lineLimit(1)
            if entry.isMe {
                Text("TÚ").font(.system(size: 8, weight: .bold, design: .monospaced))
                    .foregroundStyle(AscendColor.ink)
                    .padding(.horizontal, 5).padding(.vertical, 2)
                    .background(RoundedRectangle(cornerRadius: 4).fill(AscendColor.green))
            }
            Spacer()
            Text(String(format: "%03d", entry.score))
                .font(.system(size: 15, weight: .black, design: .monospaced))
                .foregroundStyle(rank <= 3 ? AscendColor.amber : AscendColor.textHi)
        }
        .padding(.horizontal, 14).padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 8).fill(AscendColor.panel))
        .overlay(RoundedRectangle(cornerRadius: 8)
            .stroke(entry.isMe ? AscendColor.green : AscendColor.border, lineWidth: 2))
    }

    private func message(_ text: String, retry: Bool = false) -> some View {
        VStack(spacing: 16) {
            Spacer()
            Text(text).font(.system(size: 11, weight: .bold, design: .monospaced)).tracking(2)
                .foregroundStyle(AscendColor.textMid)
                .multilineTextAlignment(.center).padding(.horizontal, 40)
            if retry {
                Button { board.load(day: GameState.dayString()) } label: {
                    Text("REINTENTAR").font(.system(size: 12, weight: .bold, design: .monospaced))
                        .tracking(3).foregroundStyle(AscendColor.cyan)
                        .padding(.horizontal, 22).padding(.vertical, 11)
                        .background(RoundedRectangle(cornerRadius: 8).fill(AscendColor.panel))
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(AscendColor.cyan, lineWidth: 2))
                }.buttonStyle(.plain)
            }
            Spacer()
        }
    }
}

#Preview { HordaBoardView(game: GameState()).preferredColorScheme(.dark) }
