import SwiftUI

struct LegalLinks: View {
    var body: some View {
        page("プライバシーポリシー", file: "privacy")
        page("利用規約", file: "terms")
    }

    private func page(_ title: String, file: String) -> some View {
        NavigationLink(title) {
            LegalDocument(title: title, file: file)
        }
    }
}

private struct LegalDocument: View {
    let title: String
    let file: String

    private var hostedURL: URL? {
        guard let value = Bundle.main.object(forInfoDictionaryKey: "LegalPagesBaseURL") as? String,
              let baseURL = URL(string: value), baseURL.scheme == "https",
              baseURL.host?.isEmpty == false else { return nil }
        return baseURL.appendingPathComponent(file).appendingPathExtension("html")
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if let hostedURL {
                    Link("公開ページを開く", destination: hostedURL)
                        .frame(minHeight: 44)
                }
                if let url = Bundle.main.url(forResource: file, withExtension: "md"),
                   let markdown = try? String(contentsOf: url, encoding: .utf8) {
                    let blocks = markdown.replacingOccurrences(of: "\r\n", with: "\n")
                        .components(separatedBy: "\n\n")
                    ForEach(blocks.indices, id: \.self) { index in
                        let block = blocks[index].trimmingCharacters(in: .whitespacesAndNewlines)
                        if block.hasPrefix("## ") {
                            Text(String(block.dropFirst(3))).font(.headline)
                        } else if !block.isEmpty && !block.hasPrefix("# ") && block != "---\n---" {
                            if let text = try? AttributedString(markdown: block, options: .init(
                                interpretedSyntax: .inlineOnlyPreservingWhitespace
                            )) {
                                Text(text)
                            } else {
                                Text(block)
                            }
                        }
                    }
                } else {
                    Text("文書を読み込めませんでした。")
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }
}
