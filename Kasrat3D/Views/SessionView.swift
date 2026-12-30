import AudioToolbox
import ExercisePlayer
import SwiftUI
import UIKit

/// The running workout: the 3D model, the set to do and the rest timer.
struct SessionView: View {
  @Environment(AppModel.self) private var app
  @Environment(Store.self) private var store
  @Environment(\.dismiss) private var dismiss
  @Environment(\.verticalSizeClass) private var height
  @State private var stage = StageModel()
  @State private var asksToEnd = false
  /// What was really done in this set, which may differ from the plan.
  @State private var value = 0
  @State private var weight = 0.0
  /// The running countdown of a timed set.
  @State private var countdown: ClosedRange<Date>?

  var body: some View {
    NavigationStack {
      Group {
        if let session = store.data.active {
          if session.phase == .finished { SessionSummary(session: session, onSave: save) } else { running(session) }
        } else {
          Color.page
        }
      }
      .background(Color.page)
      .toolbar {
        ToolbarItem(placement: .topBarLeading) {
          Button("Close", systemImage: "xmark") { asksToEnd = true }
        }
        ToolbarItem(placement: .principal) {
          if let session = store.data.active, session.phase != .finished {
            Text(session.start, style: .timer).font(.headline).monospacedDigit()
          }
        }
        ToolbarItem(placement: .topBarTrailing) {
          if let session = store.data.active, session.phase != .finished { sessionMenu(session) }
        }
      }
      .confirmationDialog("Stop this workout?", isPresented: $asksToEnd, titleVisibility: .visible) {
        if store.data.active?.sets.isEmpty == false { Button("Finish and save", action: save) }
        Button("Continue later") { dismiss() }
        Button("Delete this workout", role: .destructive) {
          store.discardSession()
          dismiss()
        }
      }
    }
    .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
    .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
  }

  private func save() {
    store.finishSession()
    dismiss()
  }

  @ViewBuilder
  private func running(_ session: WorkoutSession) -> some View {
    let layout = height == .compact ? AnyLayout(HStackLayout(spacing: 0)) : AnyLayout(VStackLayout(spacing: 0))
    VStack(spacing: 0) {
      ProgressView(value: session.progress).padding(.horizontal, 16).accessibilityLabel("Workout progress")
      layout {
        if let item = session.item, let info = app.index.byID[item.exerciseID], let exercise = app.models[item.exerciseID] {
          PlayerStage(exercise: exercise, model: stage)
          Group {
            if case .rest(let from, let until) = session.phase {
              RestPanel(from: from, until: until, next: info, item: item, setNumber: session.setNumber)
            } else {
              work(session, item, info)
            }
          }
          .padding(16)
          .frame(maxWidth: height == .compact ? 380 : .infinity)
        } else {
          ContentUnavailableView("This exercise is missing", systemImage: "cube.transparent",
                                 description: Text("Skip it to continue.")).frame(maxHeight: .infinity)
          Button("Skip exercise") { store.updateSession { $0.skipExercise() } }.buttonStyle(MainButton()).padding(16)
        }
      }
    }
    .onAppear { prepare(session) }
    .onChange(of: session.item?.id) {
      stage.reset()
      prepare(store.data.active)
    }
    .onChange(of: session.sets.count) { prepare(store.data.active) }
    .sensoryFeedback(.success, trigger: session.sets.count)
    .task(id: session.phase) { await waitForRest(session.phase) }
    .task(id: countdown) { await waitForCountdown() }
  }

  private func work(_ session: WorkoutSession, _ item: RoutineItem, _ info: ExerciseInfo) -> some View {
    VStack(spacing: 16) {
      VStack(spacing: 4) {
        Text(info.name).font(.title2.weight(.bold)).multilineTextAlignment(.center)
        Text("Set \(session.setNumber) of \(item.sets) · Exercise \(session.itemNumber) of \(session.routine.items.count)")
          .font(.subheadline)
          .foregroundStyle(.secondary)
      }
      if item.timed {
        timed(item)
      } else {
        HStack(spacing: 12) {
          Counter(title: "Reps", text: "\(value)", minus: { value = max(0, value - 1) }, plus: { value = min(200, value + 1) })
          if info.equipment.hasWeight {
            Counter(title: "Weight", text: kilograms(weight),
                    minus: { weight = max(0, weight - 2.5) }, plus: { weight = min(500, weight + 2.5) })
          }
        }
        Button("Set done") { complete(value, info) }.buttonStyle(MainButton()).disabled(value == 0)
      }
    }
  }

  @ViewBuilder
  private func timed(_ item: RoutineItem) -> some View {
    if let countdown {
      Text(timerInterval: countdown, countsDown: true)
        .font(.system(size: 64, weight: .bold, design: .rounded))
        .monospacedDigit()
      Button("Stop here") {
        let seconds = Int(Date.now.timeIntervalSince(countdown.lowerBound))
        self.countdown = nil
        if seconds > 0 { store.completeSet(value: seconds, weight: nil) }
      }
      .buttonStyle(MainButton())
    } else {
      Text(RoutineItem.clock(item.target))
        .font(.system(size: 64, weight: .bold, design: .rounded))
        .monospacedDigit()
      Button("Start timer") { countdown = Date.now...Date.now.addingTimeInterval(Double(item.target)) }.buttonStyle(MainButton())
    }
  }

  private func sessionMenu(_ session: WorkoutSession) -> some View {
    Menu {
      Button("Undo last set", systemImage: "arrow.uturn.backward") {
        countdown = nil
        store.updateSession { $0.undo() }
      }
      .disabled(!session.canUndo)
      Button("Skip exercise", systemImage: "forward.end") {
        countdown = nil
        store.updateSession { $0.skipExercise() }
      }
    } label: {
      Label("More", systemImage: "ellipsis.circle")
    }
  }

  private func complete(_ value: Int, _ info: ExerciseInfo) {
    store.completeSet(value: value, weight: info.equipment.hasWeight && weight > 0 ? weight : nil)
  }

  /// Fills in the plan for the next set, with the weight of the last time.
  private func prepare(_ session: WorkoutSession?) {
    guard let item = session?.item else { return }
    countdown = nil
    value = item.target
    weight = store.data.weights[item.exerciseID] ?? 0
  }

  private func waitForRest(_ phase: WorkoutSession.Phase) async {
    guard case .rest(_, let until) = phase else { return }
    try? await Task.sleep(for: .seconds(max(0, until.timeIntervalSinceNow)))
    guard !Task.isCancelled else { return }
    store.updateSession { $0.endRest() }
    AudioServicesPlaySystemSound(kSystemSoundID_Vibrate)
  }

  private func waitForCountdown() async {
    guard let running = countdown else { return }
    try? await Task.sleep(for: .seconds(max(0, running.upperBound.timeIntervalSinceNow)))
    guard !Task.isCancelled else { return }
    countdown = nil
    store.completeSet(value: Int(running.upperBound.timeIntervalSince(running.lowerBound).rounded()), weight: nil)
    AudioServicesPlaySystemSound(kSystemSoundID_Vibrate)
  }
}

private struct RestPanel: View {
  let from: Date
  let until: Date
  let next: ExerciseInfo
  let item: RoutineItem
  let setNumber: Int
  @Environment(Store.self) private var store

  var body: some View {
    VStack(spacing: 16) {
      Text("Rest").font(.headline).foregroundStyle(.secondary)
      Text(timerInterval: from...max(from, until), countsDown: true)
        .font(.system(size: 64, weight: .bold, design: .rounded))
        .monospacedDigit()
      Text("Next: \(next.name), set \(setNumber) of \(item.sets)")
        .font(.subheadline)
        .foregroundStyle(.secondary)
        .multilineTextAlignment(.center)
      HStack(spacing: 12) {
        Button("−15 s") { store.updateSession { $0.extendRest(by: -15) } }.buttonStyle(QuietButton())
        Button("+15 s") { store.updateSession { $0.extendRest(by: 15) } }.buttonStyle(QuietButton())
      }
      Button("Skip rest") { store.updateSession { $0.endRest() } }.buttonStyle(MainButton())
    }
  }
}

private struct Counter: View {
  let title: String
  let text: String
  let minus: () -> Void
  let plus: () -> Void

  var body: some View {
    VStack(spacing: 4) {
      Text(title).font(.footnote.weight(.semibold)).foregroundStyle(.secondary)
      HStack(spacing: 0) {
        button("minus", minus)
        Text(text).font(.title3.weight(.bold)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.6).frame(maxWidth: .infinity)
        button("plus", plus)
      }
    }
    .padding(.vertical, 8)
    .background(Color.card, in: .rect(cornerRadius: 14))
    .accessibilityElement()
    .accessibilityLabel(title)
    .accessibilityValue(text)
    .accessibilityAdjustableAction { direction in
      switch direction {
      case .increment: plus()
      case .decrement: minus()
      @unknown default: break
      }
    }
  }

  private func button(_ symbol: String, _ action: @escaping () -> Void) -> some View {
    Button(action: action) { Image(systemName: symbol).font(.body.weight(.bold)).frame(width: 44, height: 44).contentShape(.rect) }
      .buttonStyle(.plain)
      // Hold to go faster.
      .buttonRepeatBehavior(.enabled)
  }
}

private struct SessionSummary: View {
  let session: WorkoutSession
  let onSave: () -> Void

  var body: some View {
    let log = session.log
    VStack(spacing: 24) {
      Spacer()
      Image(systemName: "checkmark.circle.fill").font(.system(size: 72)).foregroundStyle(.green).accessibilityHidden(true)
      Text(log == nil ? "Nothing logged" : "Workout done").font(.largeTitle.weight(.bold))
      if let log {
        HStack(spacing: 12) {
          Tile(value: "\(log.minutes)", label: "minutes")
          Tile(value: "\(log.sets.count)", label: "sets")
          if log.volume > 0 { Tile(value: kilograms(log.volume), label: "lifted") }
        }
        .fixedSize(horizontal: false, vertical: true)
      }
      Spacer()
      Button(log == nil ? "Close" : "Save workout", action: onSave).buttonStyle(MainButton())
    }
    .padding(16)
    .frame(maxWidth: .infinity)
  }
}

/// One number with its name.
struct Tile: View {
  let value: String
  let label: String

  var body: some View {
    VStack(spacing: 2) {
      Text(value).font(.title2.weight(.bold)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.5)
      Text(label).font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
    }
    // Tiles next to each other are equally high, even if one name needs two lines.
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .padding(.vertical, 14)
    .padding(.horizontal, 6)
    .background(Color.card, in: .rect(cornerRadius: 14))
    .accessibilityElement(children: .combine)
  }
}
