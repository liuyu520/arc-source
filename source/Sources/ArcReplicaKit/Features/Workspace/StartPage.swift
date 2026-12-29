import ArcReplicaDesign
import SwiftUI

struct StartPage: View {
    @ObservedObject var store: BrowserStore
    var body: some View {
        VStack(spacing: 0) {
            Spacer()
            ZStack {
                Circle().fill(Color(hex: store.state.currentSpace.color).opacity(0.32)).frame(
                    width: 220, height: 220
                ).blur(radius: 8)
                RoundedRectangle(cornerRadius: Radius.hero).fill(Color(hex: store.state.currentSpace.color))
                    .frame(
                        width: 125, height: 145
                    ).rotationEffect(.degrees(-18)).offset(x: -30, y: 5)
                RoundedRectangle(cornerRadius: Radius.hero).fill(Color(hex: "EBD8B8")).frame(
                    width: 125, height: 145
                )
                .rotationEffect(.degrees(12)).offset(x: 30, y: -7)
                Image(symbol: .sparkle).font(.system(size: 64, weight: .ultraLight)).foregroundStyle(.white)
                    .offset(y: -5)
            }.frame(height: 220)
            Text("留一点空间，给好奇心。").font(.system(size: 29, weight: .medium, design: .rounded)).foregroundStyle(
                Color(hex: "35313E")
            ).padding(.top, 22)
            Text("\(store.state.currentSpace.title) · 从一个新想法开始").font(.system(size: 13)).foregroundStyle(
                .secondary
            ).padding(.top, 12)
            Button {
                store.palette = .newTab
            } label: {
                HStack {
                    Image(symbol: .add)
                    Text("打开新标签页")
                    Spacer()
                    Text("⌘ T").foregroundStyle(.secondary)
                }
                .font(.system(size: 13, weight: .medium)).padding(15).frame(width: 280)
                .background(.white, in: RoundedRectangle(cornerRadius: Radius.lg)).overlay(
                    RoundedRectangle(cornerRadius: Radius.lg).stroke(Line.hairline))
            }.buttonStyle(.plain).padding(.top, 32)
            HStack(spacing: 25) {
                Label("独立的 Spaces", systemImage: BrowserSymbol.spaces.rawValue)
                Label("专注的分屏", systemImage: BrowserSymbol.splitHorizontal.rawValue)
                Label("随时可找回", systemImage: BrowserSymbol.archive.rawValue)
            }.font(.system(size: 10)).foregroundStyle(.tertiary).padding(.top, 40)
            Spacer()
            Text("ARC REPLICA  /  LOCAL EDITION").font(.system(size: 9, weight: .medium)).tracking(2)
                .foregroundStyle(.tertiary).padding(.bottom, 28)
        }.frame(maxWidth: .infinity, maxHeight: .infinity).background(Color(hex: "F9F8F6"))
    }
}
