import ApelinAgent
import ApelinProtocol
import Foundation
import KWWKAI

/// A candidate key stays in memory until its configured model answers.
/// This runs in the account worker, never in the app or a user conversation.
public enum ProviderKeyVerification {
    public static func verify(
        _ provider: AgentProvider,
        _ credentials: OAuthCredentials,
        modelOverride: String? = nil,
    ) async throws {
        let source = DeliveredCredentialSource([provider.storeID: credentials])
        let cancellation = CancellationHandle()
        do {
            try await AccountDesk.withDeadline(45) {
                try await withTaskCancellationHandler {
                    let manager = OAuthManager(source: source)
                    let model = modelOverride
                        ?? (ProviderModels.isDeepSeek(credentials)
                            ? ProviderModels.list(provider, credentials: credentials).first
                            : nil)
                    guard let resolved = try await ProviderRegistration.resolve(storeID: provider.storeID, manager: manager, modelOverride: model) else {
                        throw ApelinError(.badRequest, "The provider could not be configured.")
                    }
                    let auth = try await resolved.authResolver?(resolved.model, nil)
                    var requestModel = resolved.model
                    if let baseURL = auth?.baseURL, !baseURL.isEmpty {
                        requestModel.baseURL = baseURL
                    }
                    // A single 429 or dropped connection must not mark a model
                    // that chat can use as broken. Bound the wait so the test
                    // button stays a short check, unlike a conversation.
                    let retry = ProviderRetryPolicy(maxAttempts: 3, baseDelayMs: 500, maxRetryDelayMs: 2_000)
                    func ask(maxTokens: Int) async throws -> AssistantMessage {
                        // The convenience `complete` throws before a retry policy
                        // can classify the failure. Drain the stream here so the
                        // policy sees the provider failure and can try again.
                        let stream = try await KWWKAI.stream(
                            model: requestModel,
                            context: Context(messages: [.user(UserMessage(text: "Reply with OK."))]),
                            options: StreamOptions(
                                maxTokens: maxTokens,
                                maxRetryDelayMs: 2_000,
                                resolvedAuth: auth,
                                cancellation: cancellation,
                                verbose: false,
                            ),
                        )
                        for await _ in stream {}
                        return await stream.result()
                    }
                    var response = try await retry.complete(cancellation: cancellation) { try await ask(maxTokens: 128) }
                    try Task.checkCancellation()
                    // Extended thinking can consume a small budget before any
                    // text appears. Give one larger answer before calling the
                    // model broken; an endpoint that really returns nothing
                    // still fails both attempts.
                    if !answered(response) {
                        response = try await retry.complete(cancellation: cancellation) { try await ask(maxTokens: 1024) }
                        try Task.checkCancellation()
                    }
                    guard answered(response) else {
                        throw ApelinError(.unavailable, "The provider returned no response.")
                    }
                } onCancel: {
                    cancellation.cancel()
                }
            }
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            // Provider error bodies may echo submitted values. No response
            // body, key, or request header crosses back to the app.
            throw ApelinError(
                .unavailable,
                "Unable to verify this provider. Check the API key, endpoint and model, then try again.",
            )
        }
    }

    private static func answered(_ response: AssistantMessage) -> Bool {
        guard response.stopReason == .stop || response.stopReason == .length else { return false }
        return response.content.contains { block in
            switch block {
            case let .text(text): !text.text.isEmpty
            case let .thinking(thinking): !thinking.thinking.isEmpty
            default: false
            }
        }
    }
}
