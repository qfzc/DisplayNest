import SwiftUI

struct Monitor: Identifiable, Equatable {
    let id: UInt32
    let name: String
    let key: String
    let detail: String
    let active: Bool
    let builtin: Bool
    let canChange: Bool
}

struct SettingsPanel: View {
    @ObservedObject var app: Controller

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 12) {
                Image(systemName: "display.2").font(.system(size: 26)).foregroundStyle(.blue)
                VStack(alignment: .leading, spacing: 3) {
                    Text("显示器").font(.title2.bold())
                    Text(app.status).foregroundStyle(.secondary)
                }
                Spacer()
                Button("全部开启") { app.restore() }
            }
            VStack(spacing: 0) {
                ForEach(app.monitors) { screen in
                    if screen.id != app.monitors.first?.id { Divider().padding(.leading, 60) }
                    HStack(spacing: 12) {
                        Image(systemName: screen.builtin ? "laptopcomputer" : "display")
                            .font(.system(size: 23)).frame(width: 34)
                            .foregroundColor(screen.active ? .accentColor : .secondary)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(screen.name).font(.headline).lineLimit(1)
                            Text(screen.detail).font(.callout).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Toggle(screen.name, isOn: Binding(get: { screen.active }, set: {
                            app.switchScreen(screen, on: $0)
                        })).labelsHidden().toggleStyle(.switch).disabled(!screen.canChange)
                    }.padding(.horizontal, 15).frame(height: 64)
                }
            }.card()
            VStack(alignment: .leading, spacing: 12) {
                Toggle("自动关闭 MacBook 内屏", isOn: Binding(get: { app.automatic },
                    set: { app.mode($0) })).font(.headline).toggleStyle(.switch)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Divider()
                Text("任一勾选的外接屏正在扩展桌面时关闭内屏，全部断开后恢复。")
                    .foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                ForEach(app.monitors.filter { !$0.builtin }) { screen in
                    Toggle(screen.name, isOn: Binding(get: { app.selected.contains(screen.key) },
                        set: { app.select(screen.key, $0) })).toggleStyle(.checkbox)
                }
                if app.monitors.allSatisfy({ $0.builtin }) { Text("请连接外接显示器").foregroundStyle(.secondary) }
            }.padding(16).card()
            Text("手动切换内屏会暂停自动模式。最后一块可用屏幕不能关闭。")
                .font(.callout).foregroundStyle(.secondary)
        }.padding(24).frame(width: 500).background(Color(nsColor: .windowBackgroundColor))
    }
}

private extension View {
    func card() -> some View {
        background(RoundedRectangle(cornerRadius: 12).fill(Color(nsColor: .controlBackgroundColor)))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.secondary.opacity(0.18)))
    }
}
