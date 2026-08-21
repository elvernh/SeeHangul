//
//  DesignSwitch.swift
//  SeeHangul
//
//  52×30 capsule track with a 24pt `bg` knob — the designed switch, since
//  `Toggle` cannot carry these two colours.
//

import SwiftUI

struct DesignSwitch: View {
    @Binding var isOn: Bool
    var label: String

    var body: some View {
        Button {
            isOn.toggle()
        } label: {
            Capsule()
                .fill(isOn ? Color.sage : Color.ink.opacity(0.14))
                .frame(width: 52, height: 30)
                .overlay(alignment: isOn ? .trailing : .leading) {
                    Circle()
                        .fill(Color.bg)
                        .frame(width: 24, height: 24)
                        .padding(3)
                }
        }
        .buttonStyle(.plain)
        .animation(.easeOut(duration: 0.2), value: isOn)
        .accessibilityLabel(label)
        .accessibilityValue(isOn ? "On" : "Off")
        .accessibilityAddTraits(.isToggle)
    }
}

#Preview {
    @Previewable @State var on = true
    return DesignSwitch(isOn: $on, label: "Evening nudge")
        .padding()
        .background(Color.bg)
}
