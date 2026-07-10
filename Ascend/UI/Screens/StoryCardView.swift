import SwiftUI

/// 02/03 · Carta de historia — CRT textbox over a ruined-city scene.
/// `.intro` = green mission card; `.incursion` = red boss card + alert banner.
struct StoryCardView: View {
    enum Variant { case intro, incursion }

    let variant: Variant
    let sectorLabel: String        // "SECTOR 1 · EL MURO" or "▓ INCURSIÓN ▓ · SAQUEADORES DEL YERMO"
    let body_: String
    var bossMeta: String? = nil    // "JEFE · NIVEL 08"
    var artName: String? = nil     // .intro → full-bleed scene · .incursion → framed boss portrait
    var onContinue: () -> Void = {}

    @State private var cursorOn = true

    private var accent: Color { variant == .intro ? AscendColor.green : AscendColor.red }

    var body: some View {
        ZStack {
            if variant == .intro, let artName {
                Color.clear
                    .overlay(Image(artName).resizable().scaledToFill())
                    .clipped()
                    .overlay(AscendColor.ink.opacity(0.5))
                    .ignoresSafeArea()
            } else {
                RuinedCityBackdrop(
                    tint: variant == .intro ? Color(red: 0.055, green: 0.055, blue: 0.075)
                                            : Color(red: 0.071, green: 0.051, blue: 0.055),
                    caption: "")
            }

            VStack(spacing: 0) {
                FakeStatusBar()

                if variant == .incursion {
                    Text("▓▓ ALERTA DE INCURSIÓN ▓▓")
                        .font(.system(size: 14, weight: .bold, design: .monospaced))
                        .tracking(4).foregroundStyle(AscendColor.ink)
                        .frame(maxWidth: .infinity).padding(10)
                        .background(RoundedRectangle(cornerRadius: 10).fill(AscendColor.red))
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(AscendColor.ink, lineWidth: 3))
                        .compositingGroup().ascendHardShadow(offset: 5)
                        .padding(.horizontal, 16).padding(.top, 16)
                        .opacity(cursorOn ? 1 : 0.5)
                }

                Spacer()
                if variant == .incursion, let artName {
                    bossPortrait(artName)
                    Spacer()
                }
                textbox
                    .padding(.horizontal, 16).padding(.bottom, 28)
            }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 0.5).repeatForever()) { cursorOn.toggle() }
        }
        .overlay(alignment: .center) { Scanlines() }
        .contentShape(Rectangle())
        .onTapGesture(perform: onContinue)
    }

    /// The boss reveal — framed portrait between the alert banner and the textbox.
    private func bossPortrait(_ name: String) -> some View {
        Image(name)
            .resizable().scaledToFit()
            .frame(maxWidth: 290)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(AscendColor.red, lineWidth: 3))
            .compositingGroup().ascendHardShadow(offset: 6)
            .padding(.top, 14)
    }

    private var textbox: some View {
        VStack(alignment: .leading, spacing: 14) {
            (Text(body_)
                + Text("▌").foregroundColor(accent))
                .font(.system(size: 13, design: .monospaced))
                .foregroundStyle(AscendColor.textHi.opacity(0.85))
                .lineSpacing(9)

            HStack {
                if let bossMeta {
                    Text(bossMeta)
                        .font(.system(size: 10, weight: .regular, design: .monospaced))
                        .tracking(2).foregroundStyle(AscendColor.textLow)
                }
                Spacer()
                Text(variant == .intro ? "[ A ] CONTINUAR ▸" : "[ A ] PELEAR ▸")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .tracking(2).foregroundStyle(variant == .intro ? AscendColor.amber : AscendColor.red)
            }
        }
        .padding(.horizontal, 18).padding(.top, 24).padding(.bottom, 16)
        .background(RoundedRectangle(cornerRadius: 10).fill(AscendColor.panelDeep))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(accent, lineWidth: 3))
        .overlay(alignment: .topLeading) {
            Text(sectorLabel)
                .font(.system(size: variant == .intro ? 10 : 9, weight: .bold, design: .monospaced))
                .tracking(2).foregroundStyle(AscendColor.ink)
                .padding(.horizontal, 10).padding(.vertical, 4)
                .background(RoundedRectangle(cornerRadius: 6).fill(accent))
                .overlay(RoundedRectangle(cornerRadius: 6).stroke(AscendColor.ink, lineWidth: 2))
                .offset(x: 14, y: -14)
        }
        .compositingGroup().ascendHardShadow(offset: 6)
    }
}

#Preview {
    StoryCardView(variant: .intro,
                  sectorLabel: "SECTOR 1 · EL MURO",
                  body_: "el muro sur volvió a agrietarse anoche. cada sentadilla afianza una piedra. los supervivientes cuentan contigo.")
        .preferredColorScheme(.dark)
}
