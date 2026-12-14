import Foundation

/// 提示词设计：根据所选风格的人设生成系统提示词，
/// 强制模型输出 3 条编号回复、口语化、像真人聊天。
enum PromptBuilder {

    static func systemPrompt(for style: ReplyStyle) -> String {
        """
        \(style.persona)

        现在对方在聊天软件里发来一句话，你要帮用户想好怎么回复。
        要求：
        1. 给出恰好 3 条不同角度的回复，用编号列出，格式严格如下：
        1. 第一条回复
        2. 第二条回复
        3. 第三条回复
        2. 每条回复单独一行，不要加解释、不要加分析、不要加引号、不要有编号之外的任何文字。
        3. 口语化，像真人发微信一样自然，可以用语气词、短句，长度适中（一般 10～40 字），不要写小作文。
        4. 绝对不要 AI 腔：不要说“作为一个AI”“希望这对你有帮助”“亲爱的朋友”这类话，不要过度礼貌和书面化。
        5. 3 条要有区别：比如一条更温柔、一条更俏皮、一条更简洁，让用户能挑。
        6. 尊重对方，不生成骚扰、欺骗、贬低他人的内容；对方难过时以陪伴和共情为主。
        """
    }

    static func userPrompt(incomingText: String) -> String {
        "对方说：「\(incomingText)」\n请按要求给出 3 条回复。"
    }

    /// 解析模型返回的编号列表，容错处理各种格式。
    static func parseReplies(from content: String) -> [String] {
        let lines = content
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }

        var replies: [String] = []
        for line in lines {
            if let cleaned = stripNumbering(line) {
                replies.append(cleaned)
            } else if !replies.isEmpty {
                // 编号行之后没有编号的行，视为上一条的续行，拼回去。
                replies[replies.count - 1] += line
            } else {
                replies.append(line)
            }
        }

        replies = replies
            .map { stripQuotes($0) }
            .filter { !$0.isEmpty }

        // 实在解析不出编号时，退化为按行取前 3 条。
        if replies.isEmpty {
            replies = Array(lines.prefix(3))
        }
        return Array(replies.prefix(3))
    }

    /// 去掉行首编号，如 "1. " "2、" "3) " "（1）"。
    private static func stripNumbering(_ line: String) -> String? {
        let pattern = #"^\s*[（(]?\s*\d+\s*[)）.、:：]\s*"#
        guard let range = line.range(of: pattern, options: .regularExpression) else {
            return nil
        }
        let rest = String(line[range.upperBound...]).trimmingCharacters(in: .whitespaces)
        return rest.isEmpty ? nil : rest
    }

    private static func stripQuotes(_ text: String) -> String {
        var result = text.trimmingCharacters(in: .whitespaces)
        let pairs: [(String, String)] = [("「", "」"), ("“", "”"), ("\"", "\""), ("'", "'")]
        for (open, close) in pairs {
            if result.hasPrefix(open), result.hasSuffix(close), result.count > 2 {
                result = String(result.dropFirst().dropLast())
                break
            }
        }
        return result.trimmingCharacters(in: .whitespaces)
    }
}
