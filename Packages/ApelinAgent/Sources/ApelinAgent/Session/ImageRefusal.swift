import Foundation

/// A provider that refused the request because the model it was asked with
/// reads text only, while the reader had an image on the message.
///
/// kwwk sends an attached image and lets the endpoint decide
/// (`ProviderRegistration`: an uncatalogued endpoint's model is the only thing
/// that can say whether it takes one), so the refusal arrives as the
/// provider's own words and the run ends on them: "This model supports text
/// input only, but image input was provided." Reciting that leaves the reader
/// with no idea what to do about it, and the image is the part that has to
/// change. The sentence below says so.
public enum ImageRefusal {
    /// The message's own words, for the reader.
    public static let message = "This model reads text only, so the image could not be sent. "
        + "Remove the image, or choose a model that can read images."

    /// Whether `message` is that refusal. Every wording points at the input a
    /// model takes or the image it will not, so the failures another key or
    /// another model answers — a spent allowance, a key refused, a context
    /// too long, a server that failed — never match.
    public static func matches(_ message: String) -> Bool {
        let text = message.lowercased()
        guard !text.isEmpty else { return false }
        // Worded as the text it does take.
        let textOnly = [
            "text input only", "only text input", "only supports text",
            "supports text only", "text-only model", "text only model",
            "model is text-only", "is a text model",
        ]
        if textOnly.contains(where: { text.contains($0) }) { return true }
        // Worded as the image it does not.
        let namesImage = text.contains("image")
            || text.contains("vision")
            || text.contains("multimodal")
            || text.contains("multi-modal")
        guard namesImage else { return false }
        let refuses = [
            "not supported", "unsupported", "does not support", "doesn't support",
            "not accepted", "does not accept", "doesn't accept",
            "cannot accept", "can not accept", "no support", "not available",
        ]
        return refuses.contains(where: { text.contains($0) })
    }
}