import SwiftUI

struct SheetHost: View {
    @EnvironmentObject var store: Store

    private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: Layout.sheetRadius) }

    var body: some View {
        if let sheet = store.sheet {
            ZStack {
                Color.black.opacity(0.28)
                    .contentShape(Rectangle())
                    .onTapGesture { store.sheet = nil }
                SheetContent(sheet: sheet)
                    .padding(20)
                    .frame(width: sheet.width)
                    .background(Color(nsColor: .windowBackgroundColor), in: shape)
                    .overlay(shape.strokeBorder(.primary.opacity(0.12)))
                    .shadow(color: .black.opacity(0.3), radius: 24, y: 8)
            }
        }
    }
}
