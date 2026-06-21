import SwiftUI

/// Feedback tab: a Title + Message form that hands off to WhatsApp via a `wa.me`
/// link (works whether or not WhatsApp is installed).
struct FeedbackView: View {
    private let whatsAppNumber = "6588666375"   // +65 8866 6375, no "+"/spaces

    @State private var title = ""
    @State private var message = ""
    @FocusState private var focused: Bool

    private var canSend: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || !message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text("We'd love your feedback")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    VStack(alignment: .leading, spacing: 16) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("TITLE").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                            TextField("e.g. Love the formation animation", text: $title)
                                .textFieldStyle(.plain)
                                .focused($focused)
                        }
                        Divider()
                        VStack(alignment: .leading, spacing: 6) {
                            Text("MESSAGE").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                            ZStack(alignment: .topLeading) {
                                if message.isEmpty {
                                    Text("Tell us what you think…")
                                        .foregroundStyle(.secondary)
                                        .padding(.top, 8).padding(.leading, 4)
                                }
                                TextEditor(text: $message)
                                    .scrollContentBackground(.hidden)
                                    .frame(minHeight: 160)
                                    .focused($focused)
                            }
                        }
                    }
                    .padding(16)
                    .background(Theme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))

                    Button(action: send) {
                        Label("Send via WhatsApp", systemImage: "paperplane.fill")
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                    }
                    .buttonStyle(.borderedProminent)
                    .buttonBorderShape(.roundedRectangle(radius: 16))
                    .tint(Theme.accent)
                    .disabled(!canSend)

                    Text("Opens WhatsApp to send your note to our team.")
                        .font(.caption).foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .center)
                }
                .padding(22)
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("Feedback")
            .toolbar {
                ToolbarItem(placement: .keyboard) {
                    HStack { Spacer(); Button("Done") { focused = false } }
                }
            }
        }
    }

    private func send() {
        var body = ""
        let t = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let m = message.trimmingCharacters(in: .whitespacesAndNewlines)
        if !t.isEmpty { body += "*\(t)*\n" }
        body += m

        var comps = URLComponents()
        comps.scheme = "https"
        comps.host = "wa.me"
        comps.path = "/\(whatsAppNumber)"
        comps.queryItems = [URLQueryItem(name: "text", value: body)]
        if let url = comps.url {
            UIApplication.shared.open(url)
            Haptics.tap()
        }
    }
}

#Preview {
    FeedbackView().preferredColorScheme(.dark)
}
