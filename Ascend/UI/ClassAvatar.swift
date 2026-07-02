import SwiftUI

/// Per-class pixel avatar (Unit 2: static `idle`). Shared palette with the class
/// accent injected for visor/prop; each class has a distinct silhouette + prop
/// (Bastión shield · Demoledor hammer · Mensajero strap+goggles · Ingeniero
/// wrench+belt). Poses (ready/descend/bottom/victory) arrive in Unit 3.
struct ClassAvatar: View {
    let klass: AscendClass
    var size: CGFloat = 110
    var glow: Bool = false

    private var palette: [Character: Color] {
        [
            "k": AscendColor.ink,
            "b": Color(red: 0.263, green: 0.263, blue: 0.306),  // suit
            "d": Color(red: 0.157, green: 0.157, blue: 0.196),  // dark / boots
            "s": Color(red: 0.902, green: 0.784, blue: 0.627),  // skin
            "a": klass.accent,                                  // accent (visor/prop)
            "h": Color(red: 0.914, green: 0.914, blue: 0.941),  // highlight
        ]
    }

    var body: some View {
        PixelSprite(rows: rows, palette: palette)
            .frame(width: size, height: size)
            .shadow(color: glow ? klass.accent.opacity(0.7) : .clear, radius: glow ? size * 0.22 : 0)
    }

    private var rows: [String] {
        switch klass {
        case .bastion:   return Self.bastion
        case .demoledor: return Self.demoledor
        case .mensajero: return Self.mensajero
        case .ingeniero: return Self.ingeniero
        }
    }

    // 12 cols. '.'=clear k=ink b=suit d=dark s=skin a=accent h=highlight

    static let bastion = [
        "....kkkk....",
        "...khhhhk...",
        "...ksssssk..",
        "...kaaaaak..",   // visor
        "...ksssssk..",
        "....kkkk....",
        "..kkbbbbkk..",
        ".akbbbbbbk..",   // shield (a) on left arm
        ".aakbbbbbsk.",   // skin hand right
        ".aakbbbbbbk.",
        ".akkbbbbbk..",
        "...kbbbbk...",
        "...kbb.bbk..",
        "...kdd.ddk..",
        "...kdd.ddk..",
        "..kddd.dddk.",
    ]

    static let demoledor = [
        ".......aaa..",   // hammer head
        ".......aaa..",
        "...kkkk.d...",   // head + handle
        "..ksssssd...",
        "..kaaaaad...",   // bandana
        "..ksssssk...",
        "...kkkk.....",
        "..kkbbbbkk..",
        ".skbbbbbbks.",   // arms (skin)
        ".skbbbbbbks.",
        "..kbbbbbbk..",
        "...kbbbbk...",
        "...kbb.bbk..",
        "...kdd.ddk..",
        "...kdd.ddk..",
        "..kddd.dddk.",
    ]

    static let mensajero = [
        "....kkk.....",
        "...ksssk....",
        "...kaaak....",   // goggles
        "...ksssk....",
        "....kkk.....",
        "...kbbbk....",
        "..kbbbbak...",   // satchel strap (a)
        "..skbbabks..",   // arms + strap
        "...kbbabk...",
        "...kbbbbk...",
        "...kb..bk...",
        "..kd...bk...",   // stride
        "..kd...dk...",
        ".kdd...ddk..",   // boots apart
        "kdd.....ddk.",
        "............",
    ]

    static let ingeniero = [
        "....kkkk....",
        "...kaaaak...",   // goggles on forehead
        "...ksssssk..",
        "...ksssssk..",
        "....kkkk....",
        "..kkbbbbkk..",
        ".skbbbbbbk..",   // arm skin left
        ".skbbbbbbkaa",   // wrench (a) right
        "..kbbbbbbka.",
        "..kaaaaaak..",   // toolbelt (a)
        "...kbbbbk...",
        "...kbb.bbk..",
        "...kdd.ddk..",
        "...kdd.ddk..",
        "..kddd.dddk.",
        "............",
    ]
}

#Preview {
    HStack(spacing: 8) {
        ForEach(AscendClass.allCases) { c in
            VStack { ClassAvatar(klass: c, size: 90, glow: true); Text(c.name).font(.caption2) }
        }
    }
    .padding(30).background(AscendColor.screen).preferredColorScheme(.dark)
}
