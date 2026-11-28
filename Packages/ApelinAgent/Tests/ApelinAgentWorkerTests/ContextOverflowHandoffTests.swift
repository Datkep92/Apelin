@testable import ApelinAgentWorker
import ApelinAgent
import ApelinProtocol
import Foundation
import Testing

@Suite("A conversation that fills its context hands off to a new one")
struct ContextOverflowHandoffTests {
    private let overflow = "context is too large and compaction failed: compaction left 82311 tokens, above the recovery target of 68812"

    @Test("the three real overflow messages are recognised")
    func recognisesRealFailures() {
        for tokens in ["115177", "78804", "82311"] {
            let message = "context is too large and compaction failed: compaction left \(tokens) tokens, above the recovery target of 68812"
            #expect(ContextOverflowHandoff.isContextOverflow(message))
            #expect(ContextOverflowHandoff.message(in: .error(message: message)) == message)
        }
    }

    @Test("other failures are left alone")
    func refusesOtherFailures() {
        let messages = [
            "Anthropic compaction returned no summary",
            "compaction left 82311 tokens, above the recovery target of 68812 but returned no summary",
            "context is too large and compaction failed: transport error",
            "context is too large and compaction failed: HTTP 429",
            "context is too large and compaction failed: the user cancelled it",
            "context is too large and compaction failed: quota exceeded",
            "context is too large and compaction failed: rate limit",
            "compaction left 82311 tokens, above the recovery target",
            "compaction failed",
        ]
        for message in messages {
            #expect(!ContextOverflowHandoff.isContextOverflow(message), Comment(stringLiteral: message))
            #expect(ContextOverflowHandoff.message(in: .error(message: message)) == nil, Comment(stringLiteral: message))
        }
    }

    @Test("only a failed compaction with an overflow message starts a handoff")
    func checksTheCompactionEvent() {
        let failed = AgentCompactionResult(outcome: .failed, message: overflow)
        #expect(ContextOverflowHandoff.message(in: .compactionFinished(failed)) == overflow)
        #expect(ContextOverflowHandoff.message(in: .compactionFinished(.init(outcome: .compacted))) == nil)
        #expect(ContextOverflowHandoff.message(in: .compactionFinished(.init(outcome: .cancelled))) == nil)
        #expect(ContextOverflowHandoff.message(in: .compactionFinished(.init(outcome: .tooShort))) == nil)
        #expect(ContextOverflowHandoff.message(in: .compactionFinished(.init(outcome: .failed, message: "no summary"))) == nil)
        #expect(ContextOverflowHandoff.message(in: .finished(reason: .failed)) == nil)
    }

    @Test("the prompt carries the plan and unfinished request without the old transcript")
    func promptCarriesSurvivingState() {
        let plan = AgentPlan(steps: [
            .init(id: "a", title: "Read the crash report", status: .done, evidence: "symbolicated"),
            .init(id: "b", title: "Fix the hook", status: .running),
        ])
        let text = ContextOverflowHandoff.prompt(
            failure: overflow,
            plan: plan,
            lastRequest: "Fix the hook and check it on the device",
        )
        #expect(text.contains(overflow))
        #expect(text.contains("[done] Read the crash report — symbolicated"))
        #expect(text.contains("[running] Fix the hook"))
        #expect(text.contains("Fix the hook and check it on the device"))
        #expect(text.contains("do not reread the old transcript"))
        #expect(text.contains("Keep the done steps done"))
    }

    @Test("a long failure, request or plan cannot overflow the new chat")
    func promptIsBounded() {
        let long = String(repeating: "x", count: 20_000)
        let text = ContextOverflowHandoff.prompt(
            failure: long,
            plan: AgentPlan(steps: [.init(id: "a", title: long, status: .pending)]),
            lastRequest: long,
        )
        #expect(text.count < 10_000)
        #expect(text.contains("\n… (truncated)"))
        #expect(!text.contains("x\(String(repeating: "x", count: 4001))"))
    }

    @Test("the open keeps the project and model, and starts no old session")
    func requestOpensAFreshConversation() {
        let choice = SessionModelChoice.Choice(
            provider: .githubCopilot,
            model: "claude-sonnet-5.5",
            reasoningEffort: .high,
            serviceTier: .priority,
            profileID: "work",
        )
        let request = ContextOverflowHandoff.request(
            projectID: "6f1c5b0e-0000-4000-8000-000000000001",
            projectName: "Hello",
            choice: choice,
            approvalMode: .relaxed,
            asksBeforeScreen: true,
            failure: overflow,
            plan: nil,
            lastRequest: "Continue the work",
        )
        #expect(AgentOpenRequest.operation == .agentOpen)
        #expect(request.projectID == "6f1c5b0e-0000-4000-8000-000000000001")
        #expect(request.projectName == "Hello")
        #expect(request.provider == .githubCopilot)
        #expect(request.model == "claude-sonnet-5.5")
        #expect(request.profileID == "work")
        #expect(request.reasoningEffort == .high)
        #expect(request.serviceTier == .priority)
        #expect(request.approvalMode == .relaxed)
        #expect(request.asksBeforeScreen == true)
        #expect(request.sessionID == nil)
        #expect(request.closeWhenFinished == nil)
        #expect(request.title == ContextOverflowHandoff.title)
        #expect(request.title?.count ?? 0 <= 80)
        #expect(request.prompt?.contains("Continue the work") == true)
    }
}
