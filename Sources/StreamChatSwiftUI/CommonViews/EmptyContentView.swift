//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import SwiftUI

/// Default view displayed when there's no content for different types of data (channels, messages, media).
struct EmptyContentView: View {
    @Injected(\.fonts) private var fonts
    @Injected(\.colors) private var colors
    @Injected(\.tokens) private var tokens
    @ScaledMetric(relativeTo: .body) private var scaledDescriptionWidth: CGFloat = 200

    var image: UIImage
    var title: String?
    var description: String
    var shouldRotateImage: Bool = false
    var size: CGSize = CGSize(width: 32, height: 32)
    var action: EmptyContentAction?

    public var body: some View {
        VStack(spacing: 8) {
            Spacer()

            VStack(spacing: tokens.spacingSm) {
                Image(uiImage: image)
                    .resizable()
                    .renderingMode(.template)
                    .aspectRatio(contentMode: .fit)
                    .frame(width: size.width, height: size.height)
                    .rotation3DEffect(
                        shouldRotateImage ? .degrees(180) : .zero, axis: (x: 0, y: 1, z: 0)
                    )
                    .foregroundColor(Color(colors.textTertiary))
                VStack(spacing: tokens.spacingXs) {
                    title.map { Text($0) }
                        .font(fonts.headline)
                        .multilineTextAlignment(.center)
                        .foregroundColor(Color(colors.textPrimary))
                    Text(description)
                        .font(fonts.body)
                        .multilineTextAlignment(.center)
                        .foregroundColor(Color(colors.textSecondary))
                        .frame(maxWidth: scaledDescriptionWidth)
                    if let action {
                        StreamTextButton(role: .secondary, style: .outline, size: .medium) {
                            action.action()
                        } text: {
                            Text(action.title)
                                .font(fonts.bodyBold)
                        }
                        .padding(.top, tokens.spacingXs)
                    }
                }
            }
            .padding(.horizontal, tokens.spacingMd)

            Spacer()
        }
        .frame(maxWidth: .infinity)
        .background(Color(colors.backgroundCoreApp))
    }
}

struct EmptyContentAction {
    let title: String
    let action: @MainActor () -> Void
}
