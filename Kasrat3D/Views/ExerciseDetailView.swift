import ExercisePlayer
import SwiftUI

struct ExerciseDetailView: View {
  let info: ExerciseInfo
  @Environment(AppModel.self) private var app
  @Environment(Store.self) private var store
  @Environment(\.verticalSizeClass) private var height
  @State private var stage = StageModel()
  @State private var newRoutine: Routine?
  @State private var added: String?

  var body: some View {
    // Side by side on a phone that is held sideways. `AnyLayout` keeps the player alive when it turns.
    let layout = height == .compact ? AnyLayout(HStackLayout(spacing: 0)) : AnyLayout(VStackLayout(spacing: 0))
    layout {
      if let exercise = app.models[info.id] {
        PlayerStage(exercise: exercise, model: stage)
          .overlay(alignment: .bottom) { note }
        ScrollView { StageControls(exercise: exercise, stage: stage).padding(.vertical, 12) }
          .scrollBounceBehavior(.basedOnSize)
          .frame(maxWidth: height == .compact ? 360 : .infinity, maxHeight: height == .compact ? .infinity : 280)
      } else {
        ContentUnavailableView("This exercise is missing", systemImage: "cube.transparent")
      }
    }
    .background(Color.page)
    .navigationTitle(info.name)
    .navigationBarTitleDisplayMode(.inline)
    .toolbar(.hidden, for: .tabBar)
    .toolbar {
      ToolbarItemGroup(placement: .topBarTrailing) {
        Button {
          store.toggleFavourite(info.id)
        } label: {
          Label(store.isFavourite(info.id) ? "Remove from favourites" : "Add to favourites",
                systemImage: store.isFavourite(info.id) ? "heart.fill" : "heart")
        }
        addMenu
      }
    }
    .sheet(item: $newRoutine) { RoutineEditor(routine: $0) }
    .sensoryFeedback(.success, trigger: added) { _, new in new != nil }
    .task(id: added) {
      guard added != nil else { return }
      try? await Task.sleep(for: .seconds(2))
      if !Task.isCancelled { withAnimation { added = nil } }
    }
  }

  private var addMenu: some View {
    Menu {
      Section("Add to workout") {
        ForEach(store.data.routines) { routine in
          Button(routine.name) {
            store.add(info, to: routine.id)
            withAnimation { added = "Added to \(routine.name)" }
          }
        }
      }
      Button("New workout…", systemImage: "plus") { newRoutine = Routine(name: "", items: [RoutineItem(info)]) }
    } label: {
      Label("Add to workout", systemImage: "plus")
    }
  }

  @ViewBuilder private var note: some View {
    if let added {
      Label(added, systemImage: "checkmark")
        .font(.subheadline.weight(.semibold))
        .foregroundStyle(Color.onPrimary)
        .padding(.horizontal, 16)
        .frame(minHeight: 40)
        .background(Color.primary, in: .capsule)
        .padding(.bottom, 12)
        .transition(.opacity)
    }
  }
}

/// Muscles, common mistakes and playback, below the 3D model.
struct StageControls: View {
  let exercise: Exercise
  @Bindable var stage: StageModel
  @State private var frame = 0.0

  var body: some View {
    VStack(alignment: .leading, spacing: 14) {
      group("Muscles") {
        // By place, because a few exercises name a muscle twice.
        ForEach(Array(exercise.muscles.enumerated()), id: \.offset) { i, muscle in
          Chip(title: muscle.name, isOn: stage.muscle == i + 1, color: .red) { stage.isolate(i + 1) }
        }
      }
      if !exercise.mistakes.isEmpty {
        group("Common mistakes") {
          ForEach(exercise.mistakes) { mistake in
            let isOn = stage.mistake == mistake
            Chip(title: mistake.label, isOn: isOn, color: stage.wrong ? .red : .green) { stage.show(isOn ? nil : mistake) }
          }
        }
        if stage.mistake != nil {
          Picker("Form", selection: $stage.wrong) {
            Text("Mistake").tag(true)
            Text("Correct form").tag(false)
          }
          .pickerStyle(.segmented)
          .padding(.horizontal, 16)
        }
      }
      playback.padding(.horizontal, 16)
    }
    .animation(.default, value: stage.mistake)
  }

  private func group(_ title: String, @ViewBuilder chips: () -> some View) -> some View {
    VStack(alignment: .leading, spacing: 2) {
      Text(title).font(.footnote.weight(.semibold)).foregroundStyle(.secondary).padding(.horizontal, 16)
      ChipRow(content: chips)
    }
  }

  private var playback: some View {
    HStack(spacing: 12) {
      Button {
        stage.playing.toggle()
        frame = Double(stage.frame)
      } label: {
        Image(systemName: stage.playing ? "pause.fill" : "play.fill").frame(width: 24)
      }
      .buttonStyle(QuietButton())
      .accessibilityLabel(stage.playing ? "Pause" : "Play")

      if stage.playing {
        Picker("Speed", selection: $stage.speed) {
          Text("¼×").tag(0.25)
          Text("½×").tag(0.5)
          Text("1×").tag(1.0)
        }
        .pickerStyle(.segmented)
      } else {
        // The clips have at least two frames.
        Slider(value: $frame, in: 0...Double(max(1, exercise.frames - 1)), step: 1) { Text("Frame") }
          .onChange(of: frame) { _, new in stage.frame = Int(new) }
      }
    }
  }
}
