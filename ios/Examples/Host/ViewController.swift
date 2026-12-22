import UIKit
import WeSurvey

/// 单屏 Example：URL、Present、事件日志、Dismiss。
final class ViewController: UIViewController {
    private let urlField = UITextField()
    private let logView = UITextView()
    private var session: WeSurveySession?
    private let fullScreenSwitch = UISwitch()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        title = "WeSurvey Example"

        urlField.borderStyle = .roundedRect
        urlField.placeholder = "https://…/s2/{sid}/{hash}/"
        urlField.autocapitalizationType = .none
        urlField.keyboardType = .URL
        urlField.translatesAutoresizingMaskIntoConstraints = false

        logView.isEditable = false
        logView.font = .monospacedSystemFont(ofSize: 12, weight: .regular)
        logView.translatesAutoresizingMaskIntoConstraints = false

        let presentButton = UIButton(type: .system)
        presentButton.setTitle("Present", for: .normal)
        presentButton.addTarget(self, action: #selector(onPresent), for: .touchUpInside)
        let dismissButton = UIButton(type: .system)
        dismissButton.setTitle("Dismiss", for: .normal)
        dismissButton.addTarget(self, action: #selector(onDismiss), for: .touchUpInside)

        let controls = UIStackView(arrangedSubviews: [
            labeledSwitch(),
            presentButton,
            dismissButton,
        ])
        controls.axis = .horizontal
        controls.spacing = 12
        controls.translatesAutoresizingMaskIntoConstraints = false

        view.addSubview(urlField)
        view.addSubview(controls)
        view.addSubview(logView)
        NSLayoutConstraint.activate([
            urlField.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 16),
            urlField.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            urlField.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            controls.topAnchor.constraint(equalTo: urlField.bottomAnchor, constant: 12),
            controls.leadingAnchor.constraint(equalTo: urlField.leadingAnchor),
            logView.topAnchor.constraint(equalTo: controls.bottomAnchor, constant: 12),
            logView.leadingAnchor.constraint(equalTo: urlField.leadingAnchor),
            logView.trailingAnchor.constraint(equalTo: urlField.trailingAnchor),
            logView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -16),
        ])
    }

    private func labeledSwitch() -> UIView {
        let label = UILabel()
        label.text = "fullScreen"
        fullScreenSwitch.translatesAutoresizingMaskIntoConstraints = false
        let stack = UIStackView(arrangedSubviews: [label, fullScreenSwitch])
        stack.axis = .horizontal
        stack.spacing = 8
        return stack
    }

    @objc private func onPresent() {
        guard let text = urlField.text, let url = URL(string: text) else {
            appendLog("invalid_url")
            return
        }
        let configuration = WeSurveyConfiguration()
        configuration.presentationMode = fullScreenSwitch.isOn ? .fullScreen : .halfSheet
        do {
            session = try WeSurvey.present(from: self, url: url, configuration: configuration) { [weak self] event in
                self?.appendLog("\(event.type) \(event.payload)")
            }
        } catch let error as WeSurveyError {
            appendLog(error.code)
        } catch {
            appendLog(error.localizedDescription)
        }
    }

    @objc private func onDismiss() {
        session?.dismiss()
    }

    private func appendLog(_ line: String) {
        logView.text += line + "\n"
    }
}
