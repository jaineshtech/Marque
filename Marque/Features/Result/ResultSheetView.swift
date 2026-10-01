import SwiftUI
import UIKit

struct ResultSheetView: View {
    let result: IdentificationResult
    var thumbnail: UIImage?
    var onSelectAlternate: (AlternateCandidate) -> Void
    var onSave: () -> Void
    var onInfo: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            SheetDragHandle()

            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    verdictMark
                        .padding(.top, 8)

                    Text(result.displayName)
                        .font(MarqueFont.title)
                        .tracking(-0.6)
                        .foregroundStyle(MarqueColor.text)
                        .padding(.top, 14)

                    if !result.subtitleLine.isEmpty {
                        Text(result.subtitleLine)
                            .font(MarqueFont.body(15))
                            .foregroundStyle(MarqueColor.textMuted)
                            .padding(.top, 6)
                    }

                    thumbnailBlock
                        .padding(.top, 20)

                    if !result.facts.isEmpty {
                        sectionLabel("Key facts")
                            .padding(.top, 28)

                        LazyVGrid(
                            columns: [GridItem(.flexible(), spacing: 16), GridItem(.flexible(), spacing: 16)],
                            spacing: 0
                        ) {
                            ForEach(result.facts, id: \.label) { fact in
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(fact.label)
                                        .font(MarqueFont.label(10))
                                        .tracking(1.2)
                                        .textCase(.uppercase)
                                        .foregroundStyle(MarqueColor.textMuted)
                                    Text(fact.value)
                                        .font(MarqueFont.body(16, weight: .medium))
                                        .foregroundStyle(MarqueColor.text)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.vertical, 14)
                                .overlay(alignment: .bottom) {
                                    Rectangle()
                                        .fill(MarqueColor.hairline)
                                        .frame(height: 1)
                                }
                            }
                        }
                    }

                    if !result.runnersUp.isEmpty {
                        sectionLabel(result.confidence == .unknown ? "Closest in catalogue" : "Not this one?")
                            .padding(.top, 28)

                        VStack(spacing: 0) {
                            ForEach(result.runnersUp) { alternate in
                                Button {
                                    onSelectAlternate(alternate)
                                } label: {
                                    HStack(alignment: .center, spacing: 12) {
                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(alternate.name)
                                                .font(MarqueFont.body(16, weight: .medium))
                                                .foregroundStyle(MarqueColor.text)
                                            if let hint = alternate.hint {
                                                Text(hint)
                                                    .font(MarqueFont.body(13))
                                                    .foregroundStyle(MarqueColor.textMuted)
                                            }
                                        }
                                        Spacer(minLength: 0)
                                        Text("Select")
                                            .font(MarqueFont.label(11))
                                            .tracking(1.2)
                                            .textCase(.uppercase)
                                            .foregroundStyle(MarqueColor.brass)
                                    }
                                    .padding(.vertical, 14)
                                    .overlay(alignment: .bottom) {
                                        Rectangle()
                                            .fill(MarqueColor.hairline)
                                            .frame(height: 1)
                                    }
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    Spacer(minLength: 24)
                }
                .padding(.horizontal, 24)
            }

            stickyActions
        }
        .background(MarqueColor.background)
    }

    private func sectionLabel(_ title: String) -> some View {
        Text(title)
            .font(MarqueFont.label(11))
            .tracking(1.6)
            .textCase(.uppercase)
            .foregroundStyle(MarqueColor.text)
            .padding(.bottom, 4)
            .frame(maxWidth: .infinity, alignment: .leading)
            .overlay(alignment: .bottom) {
                Rectangle()
                    .fill(MarqueColor.text)
                    .frame(height: 1)
            }
    }

    private var verdictMark: some View {
        HStack(spacing: 8) {
            Rectangle()
                .fill(result.confidence.isStrong ? MarqueColor.text : MarqueColor.brass)
                .frame(width: 7, height: 7)
            Text(result.verdict)
                .font(MarqueFont.label(11))
                .tracking(1.6)
                .textCase(.uppercase)
                .foregroundStyle(MarqueColor.text)
        }
    }

    private var thumbnailBlock: some View {
        Group {
            if let thumbnail {
                Image(uiImage: thumbnail)
                    .resizable()
                    .scaledToFill()
            } else {
                ZStack {
                    MarqueColor.surface
                    Image(systemName: "car.side")
                        .font(.system(size: 22, weight: .light))
                        .foregroundStyle(MarqueColor.textMuted)
                }
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 112)
        .clipShape(RoundedRectangle(cornerRadius: MarqueRadius.sm, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: MarqueRadius.sm, style: .continuous)
                .stroke(MarqueColor.hairline, lineWidth: 1)
        }
    }

    private var stickyActions: some View {
        HStack(spacing: 10) {
            Button(action: onSave) {
                Text("Save to garage")
                    .font(MarqueFont.body(14, weight: .medium))
                    .tracking(1.4)
                    .textCase(.uppercase)
                    .foregroundStyle(MarqueColor.cardLight)
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .background(MarqueColor.accent)
                    .clipShape(RoundedRectangle(cornerRadius: MarqueRadius.sm, style: .continuous))
            }
            .buttonStyle(.plain)

            Button(action: onInfo) {
                Image(systemName: "info")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(MarqueColor.text)
                    .frame(width: 52, height: 52)
                    .overlay {
                        RoundedRectangle(cornerRadius: MarqueRadius.sm, style: .continuous)
                            .stroke(MarqueColor.text, lineWidth: 1)
                    }
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 24)
        .padding(.top, 16)
        .padding(.bottom, 28)
        .background(MarqueColor.background)
        .overlay(alignment: .top) {
            Rectangle()
                .fill(MarqueColor.hairline)
                .frame(height: 1)
        }
    }
}

#Preview {
    ResultSheetView(
        result: MockCarIdentifier.samples[0],
        thumbnail: nil,
        onSelectAlternate: { _ in },
        onSave: {},
        onInfo: {}
    )
}
