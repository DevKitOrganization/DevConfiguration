//
//  ProviderBadge.swift
//  DevConfiguration
//
//  Created by Prachi Gauriar on 3/8/2026.
//

#if os(iOS)

import SwiftUI

/// A small colored badge that displays a configuration provider’s name.
///
/// `ProviderBadge` is used in the editor’s list and detail views to visually identify which provider owns a
/// configuration value. The badge colors are assigned deterministically based on the provider’s index in the reader’s
/// provider list.
///
/// A badge’s text color is fixed for its background color rather than adapting to the color scheme, so the badge
/// stays legible in both light and dark mode.
struct ProviderBadge: View {
    /// The name of the provider to display.
    let providerName: String

    /// The colors to use for the badge.
    let colors: ProviderBadgeColors

    /// Whether this badge represents the active provider.
    ///
    /// Inactive badges use a muted gray style.
    var isActive: Bool = true


    var body: some View {
        let colors = isActive ? colors : .inactive

        Text(providerName)
            .font(.caption2)
            .fontWeight(.medium)
            .padding(.horizontal, 8)
            .padding(.vertical, 2)
            .foregroundStyle(colors.foreground)
            .background(colors.background, in: .capsule)
    }
}


/// The background and text colors for a ``ProviderBadge``.
struct ProviderBadgeColors {
    /// The badge’s background color.
    let background: Color

    /// The badge’s text color.
    ///
    /// This color doesn’t change with the color scheme, so it always contrasts with the background.
    let foreground: Color


    /// The muted gray colors used for inactive badges.
    static let inactive = ProviderBadgeColors(background: Color(white: 0.9), foreground: Color(white: 0.35))
}


/// Returns the badge colors for the provider at the given index.
///
/// Colors are assigned from a fixed palette and wrap around if there are more providers than colors. When `index` is
/// `nil` (i.e., the working copy), the background is ``Color/blue``. Light backgrounds use black text and dark
/// backgrounds use white text.
///
/// - Parameter index: The provider’s index in the reader’s provider list, or `nil` for the working copy.
/// - Returns: The badge colors for the provider.
func providerColors(at index: Int?) -> ProviderBadgeColors {
    guard let index else {
        return ProviderBadgeColors(background: .blue, foreground: .white)
    }

    let palette: [ProviderBadgeColors] = [
        ProviderBadgeColors(background: .cyan, foreground: .black),
        ProviderBadgeColors(background: .green, foreground: .black),
        ProviderBadgeColors(background: .yellow, foreground: .black),
        ProviderBadgeColors(background: .orange, foreground: .black),
        ProviderBadgeColors(background: .pink, foreground: .black),
        ProviderBadgeColors(background: .indigo, foreground: .white),
        ProviderBadgeColors(background: .purple, foreground: .white),
    ]
    return palette[index % palette.count]
}


#Preview {
    VStack(spacing: 8) {
        ProviderBadge(providerName: "Working Copy", colors: providerColors(at: nil))

        ForEach(Array(0 ..< 7), id: \.self) { index in
            ProviderBadge(providerName: "Provider \(index)", colors: providerColors(at: index))
        }

        ProviderBadge(providerName: "Provider 9", colors: providerColors(at: 0), isActive: false)
    }
    .padding()
}

#endif
