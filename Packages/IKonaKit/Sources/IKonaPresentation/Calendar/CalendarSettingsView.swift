import IKonaDomain
import SwiftUI

/// The Calendar pane of the Settings window.
public struct CalendarSettingsView: View {
    public static var title: String { String(localized: "Calendar", bundle: .module) }
    public static let icon = SettingsIcon.symbol("calendar")
    public static let tint = Color.red

    @State private var viewModel: CalendarSettingsViewModel

    public init(viewModel: CalendarSettingsViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    public var body: some View {
        let preferences = viewModel.preferences
        SettingsPage(
            title: Self.title, icon: Self.icon, tint: Self.tint,
            summary: Text("Your month and what comes next, on the island.", bundle: .module),
            isOn: binding(preferences.isEnabled, set: viewModel.setEnabled),
            switchLabel: Text("Show the calendar", bundle: .module)
        ) {
            CalendarSettingsIslandPreview(isActive: preferences.isEnabled)
        } content: {
            if viewModel.needsAccess { accessBanner }
            Section {
                SettingsRowLabel(
                    Text("Scroll over the open island to see your month", bundle: .module),
                    detail: Text("Use two fingers or the mouse wheel, or press the wheel. Do it again to go back.", bundle: .module)
                )
            }
            .disabled(!preferences.isEnabled)
            Section {
                Toggle(isOn: binding(preferences.showsUpcomingEvent, set: viewModel.setShowsUpcomingEvent)) {
                    SettingsRowLabel(
                        Text("Show the next event", bundle: .module),
                        detail: Text("From an hour before it starts, while nothing else is on the island.", bundle: .module)
                    )
                }
                Toggle(isOn: binding(preferences.alertsBeforeEvent, set: viewModel.setAlertsBeforeEvent)) {
                    SettingsRowLabel(
                        Text("Remind you before it starts", bundle: .module),
                        detail: Text("Not for all-day events.", bundle: .module)
                    )
                }
                Picker(selection: leadMinutes) {
                    ForEach(CalendarPreferences.leadMinuteChoices, id: \.self) { minutes in
                        Text("\(minutes) minutes before", bundle: .module).tag(minutes)
                    }
                } label: {
                    SettingsRowLabel(Text("Reminder time", bundle: .module))
                }
                .disabled(!preferences.alertsBeforeEvent)
            } footer: {
                Text("Nothing is saved or sent.", bundle: .module)
                    .foregroundStyle(.secondary)
            }
            .disabled(!preferences.isEnabled || viewModel.access != .granted)
            ForEach(viewModel.accounts, id: \.name) { account in
                Section {
                    ForEach(account.calendars) { calendar in
                        Toggle(isOn: isShown(calendar.id)) {
                            HStack(spacing: 8) {
                                Circle().fill(calendar.color.color).frame(width: 10, height: 10)
                                Text(verbatim: calendar.title)
                            }
                            .settingsDimsWhenDisabled()
                        }
                    }
                } header: {
                    Text(verbatim: account.name)
                }
            }
            .disabled(!preferences.isEnabled)
        }
        .disabled(!viewModel.isLoaded)
    }

    private var accessBanner: some View {
        let isDenied = viewModel.access == .denied
        return SettingsAccessBanner(
            title: Text("iKona needs access to your calendar", bundle: .module),
            reason: Text("Without it, the island cannot show your events.", bundle: .module),
            buttonTitle: isDenied ? Text("Open Settings", bundle: .module) : nil,
            action: isDenied ? viewModel.openPrivacySettings : viewModel.requestAccess
        )
    }

    private var leadMinutes: Binding<Int> {
        Binding(get: { viewModel.preferences.alertLeadMinutes },
                set: { value in Task { await viewModel.setAlertLeadMinutes(value) } })
    }

    private func isShown(_ id: EventCalendar.ID) -> Binding<Bool> {
        Binding(get: { !viewModel.preferences.hiddenCalendarIDs.contains(id) },
                set: { value in Task { await viewModel.setCalendar(id, isShown: value) } })
    }

    private func binding(_ value: Bool, set: @escaping (Bool) async -> Void) -> Binding<Bool> {
        Binding(get: { value }, set: { next in Task { await set(next) } })
    }
}

/// The Calendar pane's preview: the compact island before an event.
struct CalendarSettingsIslandPreview: View {
    let isActive: Bool

    var body: some View {
        SettingsPreviewStage(isActive: isActive) {
            SettingsCompactIsland {
                CalendarDateTile(day: Calendar.current.component(.day, from: .now))
            } trailing: {
                Text(verbatim: CalendarFormat.compactMinutes(12))
                    .font(.system(size: 11, weight: .semibold).monospacedDigit())
                    .foregroundStyle(.orange)
            } below: {
                Text("Event name", bundle: .module)
            }
        }
    }
}

#if DEBUG
#Preview {
    let viewModel = CalendarPreviewSupport.settingsViewModel()
    CalendarSettingsView(viewModel: viewModel)
        .frame(width: 560, height: 680)
        .task { await viewModel.observe() }
}
#endif
