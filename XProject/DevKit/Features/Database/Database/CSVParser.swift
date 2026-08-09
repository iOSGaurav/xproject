import Foundation

/// A minimal, correct RFC 4180 CSV parser.
///
/// Handles quoted fields, escaped quotes (`""`), and embedded commas and
/// newlines — enough to faithfully parse the `-csv` output of the `sqlite3`
/// shell back into ordered columns and rows.
public enum CSVParser {
    /// Parses CSV text into records. Each record is an array of fields.
    public static func parse(_ text: String) -> [[String]] {
        var rows: [[String]] = []
        var record: [String] = []
        var field = ""
        var inQuotes = false
        let characters = Array(text)
        var index = 0

        while index < characters.count {
            let character = characters[index]

            if inQuotes {
                if character == "\"" {
                    if index + 1 < characters.count, characters[index + 1] == "\"" {
                        field.append("\"")
                        index += 2
                    } else {
                        inQuotes = false
                        index += 1
                    }
                } else {
                    field.append(character)
                    index += 1
                }
                continue
            }

            switch character {
            case "\"":
                inQuotes = true
                index += 1
            case ",":
                record.append(field)
                field = ""
                index += 1
            case "\n":
                record.append(field)
                rows.append(record)
                record = []
                field = ""
                index += 1
            case "\r":
                index += 1
            default:
                field.append(character)
                index += 1
            }
        }

        if !field.isEmpty || !record.isEmpty {
            record.append(field)
            rows.append(record)
        }
        return rows
    }
}
