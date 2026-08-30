import SwiftUI
import UIKit

struct AddReelSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var urlText = ""
    @State private var isSubmitting = false

    let onAdd: (String) async -> Void

    private var detectedSource: String? {
        let trimmed = urlText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        if trimmed.contains("instagram.com") { return "instagram" }
        if trimmed.contains("youtube.com") || trimmed.contains("youtu.be") { return "youtube" }
        return "other"
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                ZStack {
                    Circle()
                        .fill(Color.sunrise.opacity(0.15))
                        .frame(width: 72, height: 72)
                    Image(systemName: detectedSource.map { ReelSource.icon(for: $0) } ?? "link.badge.plus")
                        .font(.system(size: 28))
                        .foregroundStyle(detectedSource.map { ReelSource.color(for: $0) } ?? .sunrise)
                }
                .padding(.top, 8)
                .animation(.snappy, value: detectedSource)

                VStack(alignment: .leading, spacing: 8) {
                    TextField("Paste an Instagram or YouTube link", text: $urlText, axis: .vertical)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .keyboardType(.URL)
                        .padding(12)
                        .background(.thickMaterial, in: RoundedRectangle(cornerRadius: 12))

                    if let detectedSource {
                        Label("Detected: \(ReelSource.label(for: detectedSource))", systemImage: "checkmark.circle.fill")
                            .font(.caption)
                            .foregroundStyle(ReelSource.color(for: detectedSource))
                    }
                }

                Button {
                    if let clipboardText = UIPasteboard.general.string {
                        urlText = clipboardText
                        Haptic.light()
                    }
                } label: {
                    Label("Paste from Clipboard", systemImage: "doc.on.clipboard")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)

                Spacer()

                Button {
                    Task {
                        isSubmitting = true
                        await onAdd(urlText.trimmingCharacters(in: .whitespacesAndNewlines))
                        isSubmitting = false
                        dismiss()
                    }
                } label: {
                    if isSubmitting {
                        ProgressView().tint(.white).frame(maxWidth: .infinity)
                    } else {
                        Text("Add Reel").bold().frame(maxWidth: .infinity)
                    }
                }
                .buttonStyle(.borderedProminent)
                .tint(.sunrise)
                .controlSize(.large)
                .disabled(urlText.trimmingCharacters(in: .whitespaces).isEmpty || isSubmitting)
            }
            .padding()
            .navigationTitle("Add Reel")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .onAppear {
                // Nice-to-have: if you just copied a link before opening the
                // app, it's already sitting there waiting for you.
                if urlText.isEmpty, let clipboardText = UIPasteboard.general.string,
                   clipboardText.hasPrefix("http") {
                    urlText = clipboardText
                }
            }
        }
    }
}
