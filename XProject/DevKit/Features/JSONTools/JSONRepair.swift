import Foundation

/// Best-effort repair of common JSON mistakes into valid JSON.
///
/// A single scanning pass that tracks string state and fixes the errors people
/// hit most: single-quoted strings, `//` and `/* */` comments, trailing commas,
/// unquoted object keys, bareword string values, and Python-style literals
/// (`True`/`False`/`None`, `NaN`, `Infinity`). It cannot fix genuinely
/// ambiguous input, but it turns most "almost JSON" into parseable JSON.
enum JSONRepair {
    static func repair(_ input: String) -> String {
        let characters = Array(input)
        var output: [Character] = []
        var index = 0
        var inString = false
        var quote: Character = "\""

        while index < characters.count {
            let character = characters[index]

            if inString {
                if character == "\\" {
                    if index + 1 < characters.count {
                        let next = characters[index + 1]
                        if quote == "'", next == "'" {
                            output.append("'") // unescape single quote
                        } else {
                            output.append("\\")
                            output.append(next)
                        }
                        index += 2
                    } else {
                        output.append("\\")
                        index += 1
                    }
                    continue
                }
                if character == quote {
                    output.append("\"")
                    inString = false
                    index += 1
                    continue
                }
                if quote == "'", character == "\"" {
                    output.append("\\")
                    output.append("\"")
                    index += 1
                    continue
                }
                output.append(character)
                index += 1
                continue
            }

            // Line comment.
            if character == "/", index + 1 < characters.count, characters[index + 1] == "/" {
                index += 2
                while index < characters.count, characters[index] != "\n" { index += 1 }
                continue
            }
            // Block comment.
            if character == "/", index + 1 < characters.count, characters[index + 1] == "*" {
                index += 2
                while index + 1 < characters.count, !(characters[index] == "*" && characters[index + 1] == "/") { index += 1 }
                index += 2
                continue
            }
            // Start of string.
            if character == "\"" || character == "'" {
                inString = true
                quote = character
                output.append("\"")
                index += 1
                continue
            }
            // Trailing comma before a closing bracket.
            if character == "," {
                var lookahead = index + 1
                while lookahead < characters.count, characters[lookahead].isWhitespace {
                    lookahead += 1
                }
                if lookahead < characters.count, characters[lookahead] == "}" || characters[lookahead] == "]" {
                    index += 1
                    continue
                }
                output.append(character)
                index += 1
                continue
            }
            // Barewords: literals, unquoted keys, or unquoted string values.
            if character.isLetter || character == "_" {
                var word = ""
                var end = index
                while end < characters.count, characters[end].isLetter || characters[end].isNumber || characters[end] == "_" {
                    word.append(characters[end])
                    end += 1
                }
                var afterWhitespace = end
                while afterWhitespace < characters.count, characters[afterWhitespace].isWhitespace {
                    afterWhitespace += 1
                }
                let followedByColon = afterWhitespace < characters.count && characters[afterWhitespace] == ":"

                if let literal = literalReplacement(word), !followedByColon {
                    output.append(contentsOf: literal)
                } else {
                    output.append("\"")
                    output.append(contentsOf: word)
                    output.append("\"")
                }
                index = end
                continue
            }

            output.append(character)
            index += 1
        }

        return String(output)
    }

    private static func literalReplacement(_ word: String) -> String? {
        switch word {
        case "true", "false", "null": word
        case "True": "true"
        case "False": "false"
        case "None", "nil", "NaN", "Infinity": "null"
        default: nil
        }
    }
}
