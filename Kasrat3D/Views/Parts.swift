import SwiftUI

extension Color {
  static let page = Color(uiColor: .systemGroupedBackground)
  static let card = Color(uiColor: .secondarySystemGroupedBackground)
  static let fill = Color(uiColor: .tertiarySystemFill)
  /// Black in the light look, white in the dark one. Unlike `primary` it stays solid on a blurred bar.
  static let ink = Color(uiColor: .label)
  /// The colour of text on a button that is filled with `ink`.
  static let onInk = Color(uiColor: .systemBackground)
}

/// The big button of a screen.
struct MainButton: ButtonStyle {
  @Environment(\.isEnabled) private var isEnabled

  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .font(.headline)
      .foregroundStyle(Color.onInk)
      .frame(maxWidth: .infinity, minHeight: 52)
      .background(Color.ink, in: .rect(cornerRadius: 14))
      .opacity(isEnabled ? (configuration.isPressed ? 0.75 : 1) : 0.35)
  }
}

struct QuietButton: ButtonStyle {
  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .font(.subheadline.weight(.semibold))
      .foregroundStyle(Color.primary)
      .padding(.horizontal, 14)
      .frame(minHeight: 44)
      .background(Color.fill, in: .rect(cornerRadius: 12))
      .opacity(configuration.isPressed ? 0.6 : 1)
  }
}

struct Chip: View {
  let title: String
  var isOn = false
  var color = Color.ink
  let action: () -> Void

  var body: some View {
    Button(action: action) {
      Text(title)
        .font(.subheadline.weight(.medium))
        .lineLimit(1)
        .foregroundStyle(isOn ? (color == .ink ? Color.onInk : Color.white) : Color.primary)
        .padding(.horizontal, 14)
        .frame(minHeight: 36)
        .background(isOn ? color : Color.fill, in: .capsule)
        // A finger needs 44 points.
        .padding(.vertical, 4)
        .contentShape(.rect)
    }
    .buttonStyle(.plain)
    .accessibilityAddTraits(isOn ? [.isSelected] : [])
  }
}

/// A row of chips that scrolls sideways.
struct ChipRow<Content: View>: View {
  @ViewBuilder var content: Content

  var body: some View {
    ScrollView(.horizontal) {
      HStack(spacing: 8) { content }
        .padding(.horizontal, 16)
    }
    .scrollIndicators(.hidden)
  }
}

struct AreaChips: View {
  @Binding var area: BodyArea?

  var body: some View {
    ChipRow {
      Chip(title: "All", isOn: area == nil) { area = nil }
      ForEach(BodyArea.allCases) { item in
        Chip(title: item.rawValue, isOn: area == item) { area = area == item ? nil : item }
      }
    }
  }
}

/// The small picture of an exercise, on the body chosen in the settings.
struct Thumb: View {
  let id: String
  @Environment(AppModel.self) private var app
  @Environment(Store.self) private var store

  var body: some View {
    Group {
      if let image = app.thumbs.image(id, female: store.data.isFemale, in: app.index) {
        Image(uiImage: image).resizable().scaledToFit()
      } else {
        Image(systemName: "figure.strengthtraining.traditional").foregroundStyle(.secondary)
      }
    }
    .accessibilityHidden(true)
  }
}

struct ExerciseRow: View {
  let info: ExerciseInfo
  var detail: String?

  var body: some View {
    HStack(spacing: 12) {
      Thumb(id: info.id).frame(width: 56, height: 56)
      VStack(alignment: .leading, spacing: 2) {
        Text(info.name).font(.body.weight(.medium)).lineLimit(2)
        Text(detail ?? "\(info.mainMuscle) · \(info.equipment.rawValue)").font(.subheadline).foregroundStyle(.secondary)
      }
      Spacer(minLength: 0)
    }
  }
}

/// "1 exercise", "2 exercises"
func count(_ number: Int, _ noun: String) -> String { "\(number) \(noun)\(number == 1 ? "" : "s")" }

func kilograms(_ value: Double) -> String { "\(value.formatted(.number.precision(.fractionLength(0...2)))) kg" }
