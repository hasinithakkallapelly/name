import SwiftUI

struct AddReelSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var urlText = ""
    @State private var isSubmitting = false

    let onAdd: (String) async -> Void

    var body: some View {
        NavigationStack {
            Form {
                Section("Reel URL") {
                    TextField("https://www.instagram.com/reel/…", text: $urlText)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .keyboardType(.URL)

                    Button {
                        if let clipboardText = UIPasteboard.general.string {
                            urlText = clipboardText
                        }
                    } label: {
                        Label("Paste from Clipboard", systemImage: "doc.on.clipboard")
                    }
                }
            }
            .navigationTitle("Add Reel")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        Task {
                            isSubmitting = true
                            await onAdd(urlText)
                            isSubmitting = false
                            dismiss()
                        }
                    }
                    .disabled(urlText.trimmingCharacters(in: .whitespaces).isEmpty || isSubmitting)
                }
            }
        }
    }
}
