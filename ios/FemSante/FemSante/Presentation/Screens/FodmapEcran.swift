import SwiftUI

/// Guide FODMAP branche sur les vraies donnees.
struct FodmapEcran: View {
    @State private var viewModel = FodmapViewModel(source: FodmapRepository.partage)

    var body: some View {
        FodmapView(viewModel: viewModel)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(.hidden, for: .tabBar)
    }
}
