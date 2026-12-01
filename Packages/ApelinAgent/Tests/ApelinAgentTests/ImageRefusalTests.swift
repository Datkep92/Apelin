@testable import ApelinAgent
import Testing

@Suite("A model that reads text only")
struct ImageRefusalTests {
    @Test
    func `the provider's own refusal is named`() {
        let wordings = [
            // OpenAI's wording for a text-only model handed an image
            "This model supports text input only, but image input was provided.",
            "This model supports text input only.",
            "Unsupported image content type: image_url",
            "The model `relay-flash` does not support image input",
            "image input is not supported for this model",
            "This is a text-only model.",
            "vision is not available on this deployment",
        ]
        for wording in wordings {
            #expect(ImageRefusal.matches(wording), "\(wording)")
        }
    }

    @Test
    func `a failure of another kind is left alone`() {
        let wordings = [
            "",
            "Rate limit / quota reached for this model. Try again, or switch models.",
            "Request failed: 429 too many requests",
            "Incorrect API key provided",
            "Internal server error",
            "context length exceeded",
            "The model provider returned an error. Try again.",
            // names an image, but nothing is refused
            "Reading the image you attached",
        ]
        for wording in wordings {
            #expect(!ImageRefusal.matches(wording), "\(wording)")
        }
    }

    @Test
    func `the reader is told what to do, not what the provider said`() {
        #expect(ImageRefusal.message.contains("image"))
        // The app reads a failure's kind out of its wording, and a retry on
        // another candidate would send the same image again: this sentence
        // must not look like a spent allowance or a dropped connection.
        let lowered = ImageRefusal.message.lowercased()
        let retried = ["quota", "rate limit", "allowance", "429", "401", "timed out", "socket"]
        for word in retried {
            #expect(!lowered.contains(word), "\(word)")
        }
    }
}