import SwiftUI

/// 01 · Crea tu superviviente — pick 1 of 4 classes.
struct CharacterCreatorView: View {
    @Binding var klass: AscendClass
    var onStart: () -> Void = {}

    var body: some View {
        ArcadeScreen(background: AscendColor.screen) {
            VStack(spacing: 0) {
                FakeStatusBar()

                VStack(alignment: .leading, spacing: 2) {
                    Text("EL REBROTE · AÑO 15")
                        .font(.system(size: 10, weight: .regular, design: .monospaced))
                        .tracking(3).foregroundStyle(AscendColor.green)
                    Text("CREA TU SUPERVIVIENTE")
                        .font(.system(size: 22, weight: .bold, design: .monospaced))
                        .tracking(2).foregroundStyle(AscendColor.textHi)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 20).padding(.top, 8)

                avatarPreview
                    .padding(.top, 18).padding(.bottom, 6)

                LazyVGrid(columns: [GridItem(.flexible(), spacing: 14),
                                    GridItem(.flexible(), spacing: 14)], spacing: 14) {
                    ForEach(AscendClass.allCases) { c in
                        classCard(c)
                    }
                }
                .padding(.horizontal, 20).padding(.top, 10)

                Spacer(minLength: 12)

                VStack(spacing: 12) {
                    ArcadePrimaryButton(title: "EMPEZAR ►", action: onStart)
                    Text("podrás cambiar de clase cada sector")
                        .font(.system(size: 11, design: .monospaced))
                        .tracking(2).foregroundStyle(AscendColor.textLow)
                }
                .padding(.horizontal, 20).padding(.bottom, 26)
            }
        }
    }

    // MARK: Avatar

    private var avatarPreview: some View {
        VStack(spacing: 8) {
            ClassAvatar(klass: klass, size: 116, glow: true)
                .animation(.easeInOut(duration: 0.2), value: klass)

            HStack(spacing: 8) {
                ClassEmblem(klass: klass, size: 18)
                Text(klass.name)
                    .font(.system(size: 15, weight: .bold, design: .monospaced))
                    .tracking(3).foregroundStyle(klass.accent)
                    .shadow(color: klass.accent.opacity(0.7), radius: 12)
            }
        }
    }

    // MARK: Class card

    private func classCard(_ c: AscendClass) -> some View {
        let sel = c == klass
        return Button {
            klass = c
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                ClassEmblem(klass: c, size: 26, glow: sel)
                Text(c.name).font(.system(size: 14, weight: .bold, design: .monospaced))
                    .tracking(2).foregroundStyle(sel ? c.accent : AscendColor.textHi)
                Text(c.role).font(.system(size: 9, design: .monospaced))
                    .tracking(2).foregroundStyle(AscendColor.textLow)
                Text(c.phrase).font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(AscendColor.textMid).lineSpacing(3)
                Spacer(minLength: 4)
                Text("PERK: \(c.perk)")
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                    .tracking(2).foregroundStyle(AscendColor.amber)
                    .padding(.horizontal, 7).padding(.vertical, 3)
                    .overlay(RoundedRectangle(cornerRadius: 6)
                        .stroke(Color(red: 0.227, green: 0.200, blue: 0.125), lineWidth: 2))
            }
            .frame(maxWidth: .infinity, minHeight: 150, alignment: .topLeading)
            .padding(.horizontal, 12).padding(.vertical, 14)
            .background(RoundedRectangle(cornerRadius: 10).fill(sel ? AscendColor.cardSelBg : AscendColor.panel))
            .overlay(RoundedRectangle(cornerRadius: 10)
                .stroke(sel ? c.accent : AscendColor.border, lineWidth: 2))
            .compositingGroup()
            .shadow(color: sel ? c.accent.opacity(0.3) : .black, radius: sel ? 26 : 0,
                    x: sel ? 0 : 4, y: sel ? 0 : 4)
            .offset(x: sel ? 4 : 0, y: sel ? 4 : 0)
        }
        .buttonStyle(.plain)
        .animation(.spring(response: 0.22, dampingFraction: 0.7), value: sel)
    }
}

// MARK: - Screen chrome (rounded ink frame + scanlines), reusable by all screens

struct ArcadeScreen<Content: View>: View {
    var background: Color = AscendColor.ink
    @ViewBuilder var content: Content
    var scanlines: Bool = true

    var body: some View {
        ZStack {
            background.ignoresSafeArea()
            content
            if scanlines { Scanlines() }
        }
    }
}

#Preview {
    StatefulPreview()
}

private struct StatefulPreview: View {
    @State var k: AscendClass = .bastion
    var body: some View { CharacterCreatorView(klass: $k).preferredColorScheme(.dark) }
}
