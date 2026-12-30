import SwiftUI

/// Puce de filtre (`Widget.Material3.Chip.Filter`) : coche et fond doux quand elle est active.
struct PuceFiltre: View {
    let titre: String
    let active: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                if active { Image(systemName: "checkmark").font(.system(size: 12, weight: .semibold)) }
                Text(titre).font(Police.texte(14))
            }
            .foregroundStyle(Color.primary)
            .padding(.horizontal, 12).frame(minHeight: 32)
            .background(Capsule().fill(active ? Color.jauneDoux : .clear))
            .overlay(Capsule().stroke(active ? Color.jauneApp : Color.gray.opacity(0.5), lineWidth: 1))
            .padding(.vertical, 8) // zone tactile de 48 pt
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(active ? .isSelected : [])
    }
}
