// Modified by SkyPhone CN contributors.
import SwiftUI

/// The compact image already contains the full tile silhouette.
struct SkydiveEmblem: View {
    let size: CGFloat
    var compact = false

    var body: some View {
        Image(compact ? "SkydiveIcon" : "SkydiveHero")
            .resizable()
            .frame(width:size,height:size)
            .scaleEffect(compact ? 1.185 : 1.235)
            .mask { Image("SkydiveIcon").resizable().scaleEffect(1.22) }
            .accessibilityLabel("SkyPhone")
    }
}
