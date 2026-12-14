import SwiftUI

struct Monitor: Identifiable, Equatable {
    let id: UInt32
    let deviceName: String?
    let key: String
    let detail: Strings.Key
    var resolution = ""
    let active: Bool
    let builtin: Bool
    let canChange: Bool

    func name(in strings: Strings) -> String {
        if builtin { return strings(.builtIn) }
        return deviceName ?? "\(strings(.display)) \(id)"
    }
}

struct SettingsPanel: View {
    @ObservedObject var app: Controller

    var body: some View {
        let strings = app.strings
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 12) {
                Image(systemName: "display.2").font(.system(size: 26)).foregroundStyle(.blue)
                VStack(alignment: .leading, spacing: 3) {
                    Text(strings(.displays)).font(.title2.bold())
                    Text(app.status).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                }
                Spacer()
                Button(strings(.enableAll)) { app.restore() }.fixedSize()
            }
            VStack(spacing: 0) {
                ForEach(app.monitors) { screen in
                    if screen.id != app.monitors.first?.id { Divider().padding(.leading, 60) }
                    HStack(spacing: 12) {
                        Image(systemName: screen.builtin ? "laptopcomputer" : "display")
                            .font(.system(size: 23)).frame(width: 34)
                            .foregroundColor(screen.active ? .accentColor : .secondary)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(screen.name(in: strings)).font(.headline).lineLimit(1)
                            Text(strings(screen.detail) + screen.resolution).font(.callout).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Toggle(screen.name(in: strings), isOn: Binding(get: { screen.active }, set: {
                            app.switchScreen(screen, on: $0)
                        })).labelsHidden().toggleStyle(.switch).disabled(!screen.canChange)
                    }.padding(.horizontal, 15).frame(height: 64)
                }
            }.card()
            VStack(alignment: .leading, spacing: 12) {
                Toggle(strings(.autoTitle), isOn: Binding(get: { app.automatic },
                    set: { app.mode($0) })).font(.headline).toggleStyle(.switch)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Divider()
                Text(strings(.explanation))
                    .foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                ForEach(app.monitors.filter { !$0.builtin }) { screen in
                    Toggle(screen.name(in: strings), isOn: Binding(get: { app.selected.contains(screen.key) },
                        set: { app.select(screen.key, $0) })).toggleStyle(.checkbox)
                }
                if app.monitors.allSatisfy({ $0.builtin }) { Text(strings(.connect)).foregroundStyle(.secondary) }
            }.padding(16).card()
            Text(strings(.hint))
                .font(.callout).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            HStack {
                Image(systemName: "globe").foregroundStyle(.secondary)
                Picker(strings(.language), selection: $app.language) {
                    ForEach(Language.allCases, id: \.self) { language in
                        Text(language.name(in: strings)).tag(language)
                    }
                }.fixedSize()
            }
        }.padding(24).frame(width: 500).background(Color(nsColor: .windowBackgroundColor))
    }
}

private extension View {
    func card() -> some View {
        background(RoundedRectangle(cornerRadius: 12).fill(Color(nsColor: .controlBackgroundColor)))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.secondary.opacity(0.18)))
    }
}
