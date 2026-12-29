import SwiftUI

struct Toast: View {
    @EnvironmentObject var store: Store

    var body: some View {
        if let notice = store.notice {
            Text(notice)
                .font(.callout)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(.regularMaterial, in: Capsule())
                .overlay(Capsule().strokeBorder(.primary.opacity(0.1)))
                .shadow(color: .black.opacity(0.15), radius: 8, y: 2)
                .padding(.bottom, 16)
                .transition(.opacity)
        }
    }
}
