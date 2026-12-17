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

struct QuickPanel: View {
    @ObservedObject var app: Controller

    var body: some View {
        let s = app.strings
        VStack(spacing: 12) {
            DisplayHeader(app: app, title: "DisplayNest")
            DisplayList(app: app)
            AutomationControls(app: app).padding(12).card()
            Divider()
            HStack {
                Button { app.showSettings() } label: {
                    Label(s(.settings), systemImage: "gearshape")
                }.keyboardShortcut(",")
                Spacer()
                Button(s(.quitMenu)) { app.quit() }.disabled(app.busy).keyboardShortcut("q")
            }.buttonStyle(.borderless).font(.callout)
        }.padding(16).frame(width: 394)
    }
}

struct DisplayHeader: View {
    @ObservedObject var app: Controller
    let title: String

    var body: some View {
        let s = app.strings
        HStack(spacing: 12) {
            Text(title).font(.title3.bold()).fixedSize()
            Spacer(minLength: 0)
            Button { app.identify() } label: {
                Label(s(.identify), systemImage: "number.square")
            }.buttonStyle(.borderless)
            Button(s(.enableAll)) { app.restore() }
                .disabled(app.busy || !app.monitors.contains { !$0.active && $0.canChange })
                .help(s(.restoreMenu))
        }.controlSize(.small)
    }
}

struct DisplayList: View {
    @ObservedObject var app: Controller

    private var listHeight: CGFloat {
        let height = app.monitors.reduce(0) { $0 + (app.brightness[$1.id] == nil ? 62 : 92) }
        return CGFloat(max(0, min(310, height - 1)))
    }

    var body: some View {
        let s = app.strings
        VStack(spacing: 10) {
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(app.monitors) { row in
                        if row.id != app.monitors.first?.id { Divider().padding(.leading, 52) }
                        VStack(spacing: 0) {
                            HStack(spacing: 9) {
                                Image(systemName: row.builtin ? "laptopcomputer" : "display")
                                    .font(.system(size: 20)).frame(width: 30)
                                    .foregroundColor(row.active ? .accentColor : .secondary)
                                VStack(alignment: .leading, spacing: 3) {
                                    HStack(spacing: 5) {
                                        Text(row.name(in: s)).font(.headline).lineLimit(1)
                                            .help(row.name(in: s))
                                        if row.active {
                                            Text("#\(row.id)").font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                                        }
                                    }
                                    Text(s(row.detail) + row.resolution)
                                        .font(.caption).foregroundStyle(.secondary).lineLimit(2)
                                }.frame(maxWidth: .infinity, alignment: .leading)
                                if app.canSolo && row.active {
                                    Menu {
                                        Button(s(.solo)) { app.solo(row) }
                                    } label: {
                                        Image(systemName: "ellipsis.circle")
                                    }.menuStyle(.borderlessButton).menuIndicator(.hidden)
                                        .fixedSize().help(s(.solo)).accessibilityLabel(s(.solo))
                                }
                                Toggle(row.name(in: s), isOn: Binding(get: { row.active }, set: {
                                    app.switchScreen(row, on: $0)
                                })).labelsHidden().toggleStyle(.switch).controlSize(.small)
                                    .disabled(!row.canChange)
                                    .help(row.canChange ? row.name(in: s) : s(row.detail == .mirror ? .paused : row.active ? .last : .disconnected))
                            }.frame(height: 61)
                            if let level = app.brightness[row.id] {
                                let label = s(level.label)
                                HStack(spacing: 7) {
                                    Image(systemName: "sun.max").frame(width: 30)
                                    Text(label).lineLimit(1).minimumScaleFactor(0.8)
                                    Slider(value: Binding(
                                        get: { Double(max(1, level.percent)) },
                                        set: { app.adjustBrightness(row, to: Int($0.rounded())) }
                                    ), in: 1...100)
                                    .accessibilityLabel(row.name(in: s) + " " + label)
                                    .accessibilityValue("\(level.percent)%")
                                    Text("\(level.percent)%").monospacedDigit().frame(width: 38, alignment: .trailing)
                                }.font(.caption).foregroundStyle(.secondary).controlSize(.small)
                                    .frame(height: 20).padding(.bottom, 10)
                            }
                        }.padding(.horizontal, 12)
                    }
                }
            }.frame(height: listHeight).card()
            if !app.previous.isEmpty {
                Button { app.undoSolo() } label: {
                    Label(s(.undo), systemImage: "arrow.uturn.backward")
                }.buttonStyle(.borderless)
            }
        }.disabled(app.busy)
    }
}

struct AutomationControls: View {
    @ObservedObject var app: Controller

    var body: some View {
        let s = app.strings
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(s(.autoMenu)).font(.headline).fixedSize(horizontal: false, vertical: true)
                Spacer()
                Toggle(s(.autoMenu), isOn: Binding(get: { app.automatic }, set: { app.mode($0) }))
                    .labelsHidden().toggleStyle(.switch).controlSize(.small)
            }
            HStack(alignment: .center, spacing: 6) {
                if app.busy { ProgressView().controlSize(.small) }
                else { Image(systemName: app.symbol) }
                Text(app.status).fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                if app.blocked || app.errorMessage != nil {
                    Button(s(.retry)) { app.resume() }
                } else if app.automatic && app.automation.pause == nil {
                    Button(s(.timed)) { app.pauseForHalfHour() }
                }
            }.font(.callout).foregroundStyle(app.errorMessage != nil || app.blocked ? Color.orange : Color.secondary)
            if let pause = app.automation.pause {
                HStack {
                    switch pause {
                    case .until(let date):
                        Text(s(.manual) + " · " + date.formatted(date: .omitted, time: .shortened))
                    case .untilChange: Text(s(.untilChange))
                    case .manual: Text(s(.manual))
                    }
                    Spacer()
                    Button(s(.resume)) { app.resume() }
                }.font(.callout)
            }
        }.controlSize(.small).disabled(app.busy)
    }
}

struct SettingsPanel: View {
    @ObservedObject var app: Controller

    var body: some View {
        let s = app.strings
        VStack(spacing: 14) {
            DisplayHeader(app: app, title: s(.displays))
            DisplayList(app: app)
            VStack(alignment: .leading, spacing: 10) {
                AutomationControls(app: app)
                Divider()
                Text(s(.explanation)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                let external = app.monitors.filter { !$0.builtin }
                if external.isEmpty { Text(s(.connect)).foregroundStyle(.secondary) }
                else {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 0) {
                            ForEach(external) { row in
                                Toggle(row.name(in: s) + "  #\(row.id)", isOn: Binding(
                                    get: { app.selected.contains(row.key) },
                                    set: { app.select(row.key, $0) }))
                                    .toggleStyle(.checkbox).lineLimit(1).frame(height: 25)
                            }
                        }.frame(maxWidth: .infinity, alignment: .leading)
                    }.frame(height: CGFloat(min(3, external.count) * 25)).disabled(app.busy)
                }
            }.padding(14).card()
            Text(s(.hint)).font(.callout).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true).frame(maxWidth: .infinity, alignment: .leading)
            HStack {
                Image(systemName: "globe").foregroundStyle(.secondary)
                Picker(s(.language), selection: $app.language) {
                    ForEach(Language.allCases, id: \.self) { language in
                        Text(language.name(in: s)).tag(language)
                    }
                }.fixedSize()
                Spacer()
            }
        }.padding(20).frame(width: 510).background(Color(nsColor: .windowBackgroundColor))
    }
}

private extension View {
    func card() -> some View {
        background(RoundedRectangle(cornerRadius: 12).fill(Color(nsColor: .controlBackgroundColor)))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.secondary.opacity(0.18)))
    }
}
