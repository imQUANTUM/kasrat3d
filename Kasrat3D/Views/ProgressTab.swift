import SwiftUI

struct ProgressTab: View {
  @Environment(AppModel.self) private var app
  @Environment(Store.self) private var store

  var body: some View {
    let logs = store.data.logs
    let report = ProgressReport(logs, index: app.index, now: .now, calendar: .current)
    NavigationStack {
      List {
        if !logs.isEmpty {
          Section {
            HStack(spacing: 12) {
              Tile(value: "\(report.workoutsThisWeek)", label: "workouts this week")
              Tile(value: "\(report.minutesThisWeek)", label: "minutes this week")
              Tile(value: "\(report.weekStreak)", label: "weeks in a row")
            }
            .fixedSize(horizontal: false, vertical: true)
            .listRowInsets(EdgeInsets())
            .listRowBackground(Color.clear)
          }
          if !report.areas.isEmpty {
            Section("Sets in the last 7 days") {
              ForEach(report.areas) { item in
                HStack(spacing: 12) {
                  Text(item.area.rawValue).frame(width: 88, alignment: .leading)
                  ProgressView(value: Double(item.sets), total: Double(report.areas[0].sets))
                  Text("\(item.sets)").monospacedDigit().foregroundStyle(.secondary).frame(minWidth: 28, alignment: .trailing)
                }
                .accessibilityElement(children: .combine)
              }
            }
          }
          Section("History") {
            ForEach(logs) { log in
              NavigationLink(value: log) {
                VStack(alignment: .leading, spacing: 2) {
                  Text(log.name).font(.body.weight(.medium))
                  Text("\(log.start.formatted(date: .abbreviated, time: .shortened)) · \(log.minutes) min · \(count(log.sets.count, "set"))")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                }
              }
            }
            .onDelete { places in
              for id in places.map({ logs[$0].id }) { store.deleteLog(id) }
            }
          }
        }
      }
      .overlay {
        if logs.isEmpty {
          ContentUnavailableView("No workouts done yet", systemImage: "chart.bar",
                                 description: Text("Finish a workout to see your weeks, your muscles and your history here."))
        }
      }
      .navigationTitle("Progress")
      .navigationDestination(for: WorkoutLog.self) { LogView(log: $0) }
    }
  }
}

private struct LogView: View {
  let log: WorkoutLog
  @Environment(AppModel.self) private var app

  var body: some View {
    List {
      Section {
        LabeledContent("Date", value: log.start.formatted(date: .long, time: .shortened))
        LabeledContent("Time", value: "\(log.minutes) min")
        if log.volume > 0 { LabeledContent("Lifted", value: kilograms(log.volume)) }
      }
      ForEach(log.exerciseIDs, id: \.self) { id in
        Section(app.index.byID[id]?.name ?? id) {
          ForEach(Array(log.sets.filter { $0.exerciseID == id }.enumerated()), id: \.offset) { i, set in
            LabeledContent("Set \(i + 1)", value: text(set))
          }
        }
      }
    }
    .navigationTitle(log.name)
    .navigationBarTitleDisplayMode(.inline)
  }

  private func text(_ set: LoggedSet) -> String {
    if set.timed { return RoutineItem.clock(set.value) }
    let reps = count(set.value, "rep")
    return set.weight.map { "\(reps) · \(kilograms($0))" } ?? reps
  }
}
