//
//  GlassSegmented.swift
//  2takt-mische
//

import SwiftUI

struct Segment<Value: Hashable>: Identifiable {
    let value: Value
    let label: String

    var id: Value { value }
}

/// A small two-option switch in a glass capsule, with the selection sliding
/// between the options.
struct GlassSegmented<Value: Hashable>: View {
    let segments: [Segment<Value>]
    let selection: Value
    let action: (Value) -> Void

    @Namespace private var pill

    var body: some View {
        HStack(spacing: 0) {
            ForEach(segments) { segment in
                let isSelected = segment.value == selection
                Button {
                    action(segment.value)
                } label: {
                    Text(segment.label)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(isSelected ? Color.white : Color.primary.opacity(0.7))
                        .lineLimit(1)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .frame(maxWidth: .infinity)
                        .background {
                            if isSelected {
                                Capsule(style: .continuous)
                                    .fill(Theme.accentFill)
                                    .matchedGeometryEffect(id: "pill", in: pill)
                            }
                        }
                        .contentShape(.capsule)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .glassEffect(.regular, in: .capsule)
        .animation(.snappy(duration: 0.28), value: selection)
    }
}
