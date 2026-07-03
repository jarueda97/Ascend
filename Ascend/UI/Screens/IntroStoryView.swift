import SwiftUI

/// The campaign intro cinematic — plays once, sets up "El Rebrote". A sequence of
/// CRT text beats over the ruined city; tap to advance, last beat enters the game.
struct IntroStoryView: View {
    var onDone: () -> Void

    @State private var beat = 0
    @State private var visible = false

    // Spanish source; localized via en.strings.
    private let beats: [String] = [
        "AÑO 15 DESPUÉS DEL COLAPSO.",
        "el mundo se apagó. las ciudades murieron. el óxido lo cubrió todo.",
        "quedan pocos que aún pueden hacer el trabajo de reconstruir. los llaman Ascendentes.",
        "Refugio, tu hogar, se está muriendo. muros rotos, sin luz, sin agua.",
        "reclama la ciudad, sector por sector. cada repetición levanta una piedra.",
        "la cámara es el árbitro. empieza a subir."
    ]

    private var isLast: Bool { beat >= beats.count - 1 }

    var body: some View {
        ZStack {
            RuinedCityBackdrop(caption: nil)
            Scanlines()

            VStack(spacing: 28) {
                Spacer()
                Text(LocalizedStringKey(beats[beat]))
                    .font(.system(size: beat == 0 ? 26 : 22, weight: .bold, design: .monospaced))
                    .tracking(beat == 0 ? 2 : 0.5)
                    .lineSpacing(10)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(beat == 0 ? AscendColor.green : AscendColor.textHi)
                    .shadow(color: beat == 0 ? AscendColor.green.opacity(0.7) : .clear, radius: 14)
                    .padding(.horizontal, 34)
                    .opacity(visible ? 1 : 0)
                    .animation(.easeIn(duration: 0.5), value: visible)
                Spacer()

                if isLast {
                    ArcadePrimaryButton(title: "ENTRAR AL REBROTE ►", action: onDone)
                        .padding(.horizontal, 30).padding(.bottom, 12)
                        .opacity(visible ? 1 : 0)
                } else {
                    Text("toca para continuar")
                        .font(.system(size: 11, design: .monospaced)).tracking(2)
                        .foregroundStyle(AscendColor.textLow)
                        .padding(.bottom, 30)
                        .opacity(visible ? 0.9 : 0)
                }
            }
        }
        .contentShape(Rectangle())
        .onTapGesture { if !isLast { advance() } }
        .onAppear { reveal() }
        .preferredColorScheme(.dark)
    }

    private func advance() {
        withAnimation(.easeOut(duration: 0.25)) { visible = false }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.28) {
            beat = min(beat + 1, beats.count - 1)
            reveal()
        }
    }

    private func reveal() {
        visible = false
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { visible = true }
    }
}

#Preview { IntroStoryView(onDone: {}).preferredColorScheme(.dark) }
