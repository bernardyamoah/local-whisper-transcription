import SwiftUI

struct WorkspaceBackground: View {
    var body: some View {
        StudioStyle.paper
        .ignoresSafeArea().allowsHitTesting(false).accessibilityHidden(true)
    }
}
