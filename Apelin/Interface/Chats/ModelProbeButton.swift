import ApelinProtocol
import UIKit

/// One model checked with the key saved in the account worker. Only the
/// yes/no answer comes back into the app; no key or response body crosses
/// the wire. The mark is shared with the sidebar's health list.
@MainActor
enum ModelProbe {
    static func retryKey(account: AgentAccount, model: String) -> String {
        ModelHealth.makeRetryKey(provider: account.provider, profileID: account.profileID, model: model)
    }

    @discardableResult
    static func run(account: AgentAccount, model: String, from controller: UIViewController) async -> Bool {
        let key = retryKey(account: account, model: model)
        guard ModelHealth.shared.state(for: key) != .probing else { return false }
        ModelHealth.shared.markProbing(key)
        NotificationCenter.default.post(name: .modelHealthDidUpdate, object: nil, userInfo: ["retryKey": key])
        let healthy: Bool
        do {
            healthy = try await ApelinService.app.agentModelProbe(
                provider: account.provider,
                model: model,
                profileID: account.profileID,
            ).healthy
        } catch {
            healthy = false
        }
        if healthy {
            ModelHealth.shared.markHealthy(key)
        } else {
            ModelHealth.shared.markUnhealthy(key, error: nil)
        }
        NotificationCenter.default.post(name: .modelHealthDidUpdate, object: nil, userInfo: ["retryKey": key])
        let title: String.LocalizationValue = healthy ? "Model Works" : "Model Not Working"
        let message = healthy
            ? String(localized: "\(model) answered with the saved key.")
            : String(localized: "\(model) did not answer. Check the key, endpoint and model ID, then try again.")
        controller.presentNotice(title: title, message: message)
        return healthy
    }
}

/// Paints one test button from the last result. Idle and pending are not a
/// verdict; only a successful request with the saved key turns green.
@MainActor
func applyModelProbeState(to button: UIButton, model: String) {
    let state = ModelHealth.shared.state(for: button.accessibilityIdentifier ?? "")
    let symbol: String
    let tint: UIColor
    let label: String.LocalizationValue
    switch state {
    case .idle:
        symbol = "circle.dashed"
        tint = .tertiaryLabel
        label = "Test \(model)"
    case .probing:
        symbol = "clock"
        tint = .secondaryLabel
        label = "Testing \(model)"
    case .healthy:
        symbol = "checkmark.circle.fill"
        tint = .systemGreen
        label = "\(model) works. Test again"
    case .unhealthy:
        symbol = "xmark.circle.fill"
        tint = .systemRed
        label = "\(model) failed. Test again"
    }
    button.setImage(UIImage(systemName: symbol), for: .normal)
    button.tintColor = tint
    button.accessibilityLabel = String(localized: label)
}

/// The small test button at the end of a model row. A selected row keeps its
/// checkmark in front of it. Tapping this button never picks a model.
@MainActor
func configureModelProbeButton(
    in cell: UITableViewCell,
    retryKey: String,
    model: String,
    selected: Bool,
    tag: Int,
    target: Any?,
    action: Selector,
) {
    let button = UIButton(type: .custom)
    button.tag = tag
    button.frame = CGRect(x: 0, y: 0, width: 28, height: 28)
    button.addTarget(target, action: action, for: .touchUpInside)
    button.accessibilityIdentifier = retryKey
    applyModelProbeState(to: button, model: model)
    var views: [UIView] = []
    let mark = selected ? UIImage(systemName: "checkmark") : nil
    if let mark {
        let check = UIImageView(image: mark)
        check.tintColor = .label
        views.append(check)
    }
    views.append(button)
    let stack = UIStackView(arrangedSubviews: views)
    stack.axis = .horizontal
    stack.spacing = 8
    // A cell's accessory view is laid out with its own frame; a stack with no
    // frame has zero width, so neither the test button nor the mark is drawn.
    let width = 28 + (mark?.size.width ?? 0) + (mark == nil ? 0 : 8)
    stack.frame = CGRect(x: 0, y: 0, width: width, height: 28)
    cell.accessoryView = stack
    cell.accessoryType = .none
}
