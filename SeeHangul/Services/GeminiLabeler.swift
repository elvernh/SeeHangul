//
//  GeminiLabeler.swift
//  SeeHangul
//
//  Gemini names the objects Vision cannot. One capture, one call, one word —
//  or nothing, which is a perfectly good answer.
//
//  Only reached on a catalog miss, so a scan of a cup never leaves the phone.
//  Without a `GeminiAPIKey` this type is never constructed and the app stays
//  exactly as offline as it was.
//

import Foundation

struct GeminiLabeler: ObjectLabeling {
    var apiKey: String
    var model: String = LabelingConfig.geminiModel
    var session: URLSession = .shared

    /// Nil unless a key is configured — the caller uses that to decide whether
    /// there is a fallback at all.
    init?(apiKey: String? = LabelingConfig.geminiAPIKey) {
        guard let apiKey else { return nil }
        self.apiKey = apiKey
    }

    func label(imageData: Data, hints: [String]) async -> Word? {
        guard let request = makeRequest(imageData: imageData, hints: hints) else { return nil }

        do {
            let (data, response) = try await session.data(for: request)
            guard let http = response as? HTTPURLResponse, (200 ..< 300).contains(http.statusCode) else {
                return nil
            }
            return Self.word(fromResponse: data)
        } catch {
            // Offline, timed out, cancelled — all of them read as a miss.
            return nil
        }
    }

    // MARK: - Request

    private func makeRequest(imageData: Data, hints: [String]) -> URLRequest? {
        guard !imageData.isEmpty,
              let url = URL(string: "https://generativelanguage.googleapis.com/v1beta/models/\(model):generateContent"),
              let body = try? JSONSerialization.data(withJSONObject: Self.body(imageData: imageData, hints: hints))
        else { return nil }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = LabelingConfig.timeout
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        // Header rather than a query item: a key in a URL ends up in logs.
        request.setValue(apiKey, forHTTPHeaderField: "x-goog-api-key")
        request.httpBody = body
        return request
    }

    private static func body(imageData: Data, hints: [String]) -> [String: Any] {
        [
            "contents": [[
                "parts": [
                    ["inline_data": ["mime_type": "image/jpeg",
                                     "data": imageData.base64EncodedString()]],
                    ["text": prompt(hints: hints)],
                ],
            ]],
            "systemInstruction": ["parts": [["text": systemInstruction]]],
            "generationConfig": [
                "temperature": 0.2,
                "responseMimeType": "application/json",
                "responseSchema": responseSchema,
                // The answer is a lookup, not a puzzle; thinking only adds latency.
                "thinkingConfig": ["thinkingBudget": 0],
            ],
        ]
    }

    private static let systemInstruction = """
    You name everyday objects in Korean for a beginner vocabulary app.

    Rules:
    - Name the single most prominent physical object in the photo.
    - Answer with the plain dictionary noun a Korean speaker would actually \
    use — no particles, no counters, no adjectives, no sentence.
    - hangul must be Hangul only. romanization uses Revised Romanization.
    - gloss is the English noun, one or two words.
    - room is the place a learner meets this object.
    - topikLevel is 1 or 2 for household basics, up to 6 for rare words.
    - sentenceKorean is one short beginner sentence using the word, in polite \
    -요 form. sentenceEnglish translates it.
    - Set recognised to false, and leave every other field empty, when the \
    photo has no clear object, shows a person, shows text or a screen, or the \
    object has no everyday Korean noun. Guessing is worse than declining.
    """

    private static func prompt(hints: [String]) -> String {
        let cleaned = hints
            .map { $0.replacingOccurrences(of: "_", with: " ") }
            .filter { !$0.isEmpty }
            .prefix(5)

        guard !cleaned.isEmpty else { return "Name the object in this photo." }
        return """
        Name the object in this photo.
        An on-device classifier guessed: \(cleaned.joined(separator: ", ")). \
        Those guesses are often wrong — trust the photo.
        """
    }

    private static let responseSchema: [String: Any] = [
        "type": "OBJECT",
        "properties": [
            "recognised": ["type": "BOOLEAN"],
            "hangul": ["type": "STRING"],
            "romanization": ["type": "STRING"],
            "gloss": ["type": "STRING"],
            "room": ["type": "STRING", "enum": Word.Room.allCases.map(\.rawValue)],
            "topikLevel": ["type": "INTEGER"],
            "sentenceKorean": ["type": "STRING"],
            "sentenceEnglish": ["type": "STRING"],
        ],
        "required": ["recognised", "hangul", "romanization", "gloss",
                     "room", "topikLevel", "sentenceKorean", "sentenceEnglish"],
    ]

    // MARK: - Response

    /// Pulls the model's JSON out of the `generateContent` envelope and vets it.
    /// Internal so the parsing can be tested without a network round trip.
    static func word(fromResponse data: Data) -> Word? {
        guard let envelope = try? JSONDecoder().decode(Envelope.self, from: data),
              let text = envelope.candidates?.first?.content?.parts?
                  .compactMap(\.text).joined(),
              !text.isEmpty,
              let draft = try? JSONDecoder().decode(LabelDraft.self, from: Data(text.utf8))
        else { return nil }

        return draft.word
    }

    private struct Envelope: Decodable {
        var candidates: [Candidate]?

        struct Candidate: Decodable {
            var content: Content?
        }

        struct Content: Decodable {
            var parts: [Part]?
        }

        struct Part: Decodable {
            var text: String?
        }
    }
}
