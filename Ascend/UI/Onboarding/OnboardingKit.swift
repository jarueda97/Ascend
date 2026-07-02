import SwiftUI

// Reusable building blocks for the onboarding funnel, in the arcade-brutalist style.

struct OBProgressBar: View {
    let value: Double   // 0...1
    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(AscendColor.panel)
                Capsule().fill(AscendColor.green)
                    .frame(width: max(6, geo.size.width * max(0, min(1, value))))
                    .shadow(color: AscendColor.green.opacity(0.6), radius: 6)
            }
        }
        .frame(height: 8)
        .overlay(Capsule().stroke(AscendColor.border, lineWidth: 2))
        .animation(.easeInOut(duration: 0.3), value: value)
    }
}

/// Screen scaffold: progress bar + optional back, scrollable content, optional CTA.
struct OBScaffold<Content: View>: View {
    let progress: Double
    var onBack: (() -> Void)? = nil
    var ctaTitle: LocalizedStringKey? = nil
    var ctaEnabled: Bool = true
    var onCTA: (() -> Void)? = nil
    var secondary: (title: LocalizedStringKey, action: () -> Void)? = nil
    @ViewBuilder var content: Content

    var body: some View {
        ArcadeScreen(background: AscendColor.screen) {
            VStack(spacing: 0) {
                HStack(spacing: 12) {
                    if let onBack {
                        Button(action: onBack) {
                            Text("◄").font(.system(size: 16, weight: .bold, design: .monospaced))
                                .foregroundStyle(AscendColor.textLow)
                        }.buttonStyle(.plain)
                    }
                    OBProgressBar(value: progress)
                }
                .padding(.horizontal, 20).padding(.top, 14)

                ScrollView { content.padding(.horizontal, 22).padding(.top, 22) }

                if let ctaTitle {
                    VStack(spacing: 10) {
                        ArcadePrimaryButton(title: ctaTitle) { if ctaEnabled { onCTA?() } }
                            .opacity(ctaEnabled ? 1 : 0.4)
                            .allowsHitTesting(ctaEnabled)
                        if let secondary {
                            Button(action: secondary.action) {
                                Text(secondary.title).font(.system(size: 11, design: .monospaced))
                                    .tracking(2).foregroundStyle(AscendColor.textLow)
                            }.buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 22).padding(.top, 8).padding(.bottom, 22)
                }
            }
        }
    }
}

struct OBHeadline: View {
    var eyebrow: LocalizedStringKey? = nil
    let title: LocalizedStringKey
    var subtitle: LocalizedStringKey? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let eyebrow {
                Text(eyebrow).font(.system(size: 10, weight: .bold, design: .monospaced))
                    .tracking(3).foregroundStyle(AscendColor.green)
            }
            Text(title).font(.system(size: 26, weight: .bold, design: .monospaced))
                .tracking(1).foregroundStyle(AscendColor.textHi).fixedSize(horizontal: false, vertical: true)
            if let subtitle {
                Text(subtitle).font(.system(size: 13, design: .monospaced)).lineSpacing(5)
                    .foregroundStyle(AscendColor.textMid).fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct OBOption: Identifiable, Equatable {
    let id: String
    let emoji: String
    let label: String
}

/// Selectable row (single- or multi-select handled by the caller).
struct OBOptionRow: View {
    let option: OBOption
    let selected: Bool
    var multi: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Text(option.emoji).font(.system(size: 22))
                Text(option.label).font(.system(size: 15, weight: .bold, design: .monospaced))
                    .foregroundStyle(selected ? AscendColor.green : AscendColor.textHi)
                    .multilineTextAlignment(.leading)
                Spacer()
                ZStack {
                    RoundedRectangle(cornerRadius: multi ? 4 : 20)
                        .stroke(selected ? AscendColor.green : AscendColor.border, lineWidth: 2)
                        .frame(width: 22, height: 22)
                    if selected {
                        (multi ? AnyView(Text("✓").font(.system(size: 13, weight: .bold)).foregroundStyle(AscendColor.green))
                               : AnyView(Circle().fill(AscendColor.green).frame(width: 12, height: 12)))
                    }
                }
            }
            .padding(.horizontal, 16).padding(.vertical, 15)
            .background(RoundedRectangle(cornerRadius: 10).fill(selected ? AscendColor.cardSelBg : AscendColor.panel))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(selected ? AscendColor.green : AscendColor.border, lineWidth: selected ? 3 : 2))
        }
        .buttonStyle(.plain)
    }
}
