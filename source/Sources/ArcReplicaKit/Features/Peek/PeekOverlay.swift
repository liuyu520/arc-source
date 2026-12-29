import ArcReplicaCore
import ArcReplicaDesign
import SwiftUI
import WebKit

struct PeekOverlay: View {
    @ObservedObject var store: BrowserStore
    let request: PeekRequest
    @StateObject private var controller: BrowserSession
    init(store: BrowserStore, request: PeekRequest) {
        self.store = store
        self.request = request
        _controller = StateObject(
            wrappedValue: store.makeTransientController(
                id: request.id, profileID: request.profileID, websiteSpace: request.websiteSpace))
    }
    var body: some View {
        ZStack {
            Fill.scrimDeep.onTapGesture { store.peek = nil }
            VStack(spacing: 0) {
                HStack {
                    Image(symbol: .peek)
                    Text((controller.url ?? request.navigation.url)?.displayHost ?? "Peek")
                        .font(.system(size: 12, weight: .medium)).lineLimit(1).truncationMode(.middle)
                    Spacer()
                    Button("打开为标签页 ↗") { store.promotePeek(url: controller.url) }
                    Button {
                        store.peek = nil
                    } label: {
                        Image(symbol: .dismissOverlay)
                    }.buttonStyle(.plain)
                }.padding(14).background(.regularMaterial)
                BrowserPane(controller: controller)
            }.clipShape(RoundedRectangle(cornerRadius: Radius.xl)).padding(.horizontal, 80).padding(
                .vertical, 60
            )
            .shadow(radius: 35)
        }.onAppear { controller.load(request.navigation) }.onDisappear { controller.dispose() }
            .onExitCommand { store.peek = nil }
    }
}
