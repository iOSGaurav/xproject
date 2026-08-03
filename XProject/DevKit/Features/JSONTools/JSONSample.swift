import Foundation

/// Seed documents so every JSON tool opens with something meaningful on screen.
enum JSONSample {
    static let person = """
    {
      "name": "Ada Lovelace",
      "age": 36,
      "active": true,
      "roles": ["engineer", "mathematician"],
      "address": {
        "city": "London",
        "postcode": "W1"
      }
    }
    """

    static let store = """
    {
      "store": {
        "books": [
          { "title": "SICP", "price": 42.5 },
          { "title": "TAPL", "price": 61.0 }
        ],
        "owner": { "name": "Grace" }
      }
    }
    """

    static let personSchema = """
    {
      "type": "object",
      "required": ["name", "age"],
      "properties": {
        "name": { "type": "string", "minLength": 1 },
        "age": { "type": "integer", "minimum": 0 },
        "active": { "type": "boolean" }
      }
    }
    """

    static let diffLeft = """
    {
      "name": "Ada",
      "age": 36,
      "roles": ["engineer"]
    }
    """

    static let diffRight = """
    {
      "name": "Ada",
      "age": 37,
      "roles": ["engineer", "author"],
      "active": true
    }
    """
}
