//
//  ListFooter.swift
//  Hackers
//
//  Created by シンジャスティン on 2023/08/28.
//

import SwiftUI

struct ListFooter: View {

    var footerMode: FooterDisplayMode
    var footerText: String
    var footerCurrent: Int = 0
    var footerTotal: Int = 0
    var retryAction: (() -> Void)?

    var body: some View {
        VStack(alignment: .center, spacing: 8) {
            switch footerMode {
            case .progress:
                if footerTotal > 0 {
                    ProgressView(value: Double(min(footerCurrent, footerTotal)),
                                 total: Double(footerTotal))
                    .progressViewStyle(.linear)
                } else {
                    ProgressView()
                }
            case .error:
                Image(systemName: "exclamationmark.triangle.fill")
                    .symbolRenderingMode(.multicolor)
                    .font(.largeTitle)
            }
            Text(footerText)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            if footerMode == .progress && footerTotal > 0 {
                Text("Shared.Progress \(min(footerCurrent, footerTotal)) \(footerTotal)")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
                    .monospacedDigit()
            }
            if footerMode == .error, let retryAction {
                Button("Shared.Retry", systemImage: "arrow.clockwise", action: retryAction)
                    .buttonStyle(.bordered)
                    .buttonBorderShape(.capsule)
            }
        }
        .frame(maxWidth: .infinity)
        .padding()
    }
}
