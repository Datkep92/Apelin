@testable import ApelinAgent
import ApelinCore
import Foundation
import Network
import Testing

@Suite(.timeLimit(.minutes(1)))
struct ImageGenerationTests {
    /// The saved image model is used when the model leaves `model` out, so a
    /// chat model from the same provider is never sent to the Images API.
    @Test
    func `an omitted model uses the model saved with the provider`() async throws {
        let parameters = NWParameters.tcp
        parameters.requiredLocalEndpoint = .hostPort(host: "127.0.0.1", port: .any)
        let server = try NWListener(using: parameters)
        defer { server.cancel() }
        let (ports, ready) = AsyncStream<UInt16>.makeStream()
        let seen = SeenBody()
        server.stateUpdateHandler = { state in
            switch state {
            case .ready:
                if let port = server.port { ready.yield(port.rawValue) }
                ready.finish()
            case .waiting, .failed, .cancelled:
                ready.finish()
            default:
                break
            }
        }
        server.newConnectionHandler = { connection in
            connection.start(queue: DispatchQueue(label: "image-generation-connection"))
            Self.respond(connection, seen: seen)
        }
        server.start(queue: DispatchQueue(label: "image-generation-listener"))
        var iterator = ports.makeAsyncIterator()
        let port = try #require(await iterator.next())
        let credential = ImageGeneration.Credential(
            endpoint: try #require(ImageGeneration.Credential.endpoint(baseURL: "http://127.0.0.1:\(port)/v1")),
            headerName: "Authorization",
            headerValue: "Bearer key",
            defaultModel: "saved-image-model",
        )
        let tool = ImageGeneration(credential: credential)
        let result = try await tool.generate(.object(["prompt": .string("a cat")]))
        #expect(result.images.count == 1)
        #expect(result.images[0].data == Data("hello".utf8))
        #expect(seen.value?["model"] as? String == "saved-image-model")
        #expect(seen.value?["prompt"] as? String == "a cat")
    }

    private final class SeenBody: @unchecked Sendable {
        private let lock = NSLock()
        private(set) var value: [String: Any]?

        func store(_ body: Data) {
            lock.lock()
            defer { lock.unlock() }
            value = (try? JSONSerialization.jsonObject(with: body) as? [String: Any])
        }
    }

    private static func respond(_ connection: NWConnection, seen: SeenBody, received: Data = Data()) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 65536) { data, _, ended, error in
            let request = received + (data ?? Data())
            guard let separator = request.range(of: Data("\r\n\r\n".utf8)) else {
                if ended || error != nil {
                    connection.cancel()
                    return
                }
                respond(connection, seen: seen, received: request)
                return
            }
            let header = String(decoding: request[..<separator.lowerBound], as: UTF8.self)
            let length = header.components(separatedBy: "\r\n")
                .first { $0.lowercased().hasPrefix("content-length:") }
                .flatMap { Int($0.dropFirst("content-length:".count).trimmingCharacters(in: .whitespaces)) } ?? 0
            guard request.count - separator.upperBound >= length else {
                if ended || error != nil {
                    connection.cancel()
                    return
                }
                respond(connection, seen: seen, received: request)
                return
            }
            #expect(header.hasPrefix("POST /v1/images/generations HTTP/1.1"))
            #expect(header.lowercased().contains("authorization: bearer key"))
            seen.store(Data(request[separator.upperBound...]))
            let body = "{\"data\":[{\"b64_json\":\"aGVsbG8=\"}]}"
            let response = "HTTP/1.1 200 Test\r\nContent-Type: application/json\r\nContent-Length: \(body.utf8.count)\r\nConnection: close\r\n\r\n\(body)"
            connection.send(content: Data(response.utf8), completion: .contentProcessed { _ in connection.cancel() })
        }
    }
}
