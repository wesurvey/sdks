import UIKit
import WebKit

final class WeSurveyPanelController: UIViewController, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler {
    private let surveyURL: URL
    private let allowlist: WeSurveyAllowlist
    private let configuration: WeSurveyConfiguration
    weak var session: WeSurveySession?

    private var webView: WKWebView!
    private let dimmingView = UIView()
    private let sheetView = UIView()
    private var sheetHeight: NSLayoutConstraint?
    private var sheetWidth: NSLayoutConstraint?
    private var sheetTrailing: NSLayoutConstraint?
    private var sheetLeading: NSLayoutConstraint?
    private var sheetBottom: NSLayoutConstraint?
    private var sheetTop: NSLayoutConstraint?

    init(surveyURL: URL, allowlist: WeSurveyAllowlist, configuration: WeSurveyConfiguration) {
        self.surveyURL = surveyURL
        self.allowlist = allowlist
        self.configuration = configuration
        super.init(nibName: nil, bundle: nil)
        modalPresentationStyle = configuration.presentationMode == .fullScreen ? .fullScreen : .overFullScreen
        modalTransitionStyle = .crossDissolve
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear
        setupWebView()
        if configuration.presentationMode == .fullScreen {
            view.addSubview(webView)
            webView.translatesAutoresizingMaskIntoConstraints = false
            NSLayoutConstraint.activate([
                webView.topAnchor.constraint(equalTo: view.topAnchor),
                webView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
                webView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
                webView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            ])
            addCloseButton(to: view)
        } else {
            setupHalfSheet()
        }
        webView.load(URLRequest(url: surveyURL))
    }

    override func viewWillTransition(to size: CGSize, with coordinator: UIViewControllerTransitionCoordinator) {
        super.viewWillTransition(to: size, with: coordinator)
        coordinator.animate(alongsideTransition: { _ in
            self.updateSheetConstraints(size: size)
        })
    }

    private func setupWebView() {
        let userContent = WKUserContentController()
        // 使用弱引用代理打破 userContentController -> self 的强引用环，避免关闭后泄漏 WKWebView。
        userContent.add(WeakScriptMessageHandler(self), name: "WeSurvey")
        let config = WKWebViewConfiguration()
        config.userContentController = userContent
        config.websiteDataStore = .nonPersistent()
        config.applicationNameForUserAgent = WeSurveyURL.userAgentProduct
        webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.scrollView.keyboardDismissMode = .interactive
    }

    private func setupHalfSheet() {
        dimmingView.backgroundColor = UIColor.black.withAlphaComponent(0.4)
        dimmingView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(dimmingView)
        NSLayoutConstraint.activate([
            dimmingView.topAnchor.constraint(equalTo: view.topAnchor),
            dimmingView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            dimmingView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            dimmingView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
        ])
        if configuration.dismissOnBackdrop {
            dimmingView.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(onBackdrop)))
        }

        sheetView.backgroundColor = .systemBackground
        sheetView.layer.cornerRadius = 12
        sheetView.clipsToBounds = true
        sheetView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(sheetView)

        webView.translatesAutoresizingMaskIntoConstraints = false
        sheetView.addSubview(webView)
        NSLayoutConstraint.activate([
            webView.topAnchor.constraint(equalTo: sheetView.topAnchor),
            webView.bottomAnchor.constraint(equalTo: sheetView.bottomAnchor),
            webView.leadingAnchor.constraint(equalTo: sheetView.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: sheetView.trailingAnchor),
        ])
        addCloseButton(to: sheetView)
        installSheetConstraints()
        updateSheetConstraints(size: view.bounds.size)
    }

    private func installSheetConstraints() {
        sheetHeight = sheetView.heightAnchor.constraint(equalTo: view.heightAnchor, multiplier: configuration.clampedPortraitFraction)
        sheetWidth = sheetView.widthAnchor.constraint(equalTo: view.widthAnchor, multiplier: configuration.clampedLandscapeFraction)
        sheetBottom = sheetView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        sheetTop = sheetView.topAnchor.constraint(equalTo: view.topAnchor)
        sheetLeading = sheetView.leadingAnchor.constraint(equalTo: view.leadingAnchor)
        sheetTrailing = sheetView.trailingAnchor.constraint(equalTo: view.trailingAnchor)
    }

    private func updateSheetConstraints(size: CGSize) {
        guard configuration.presentationMode == .halfSheet else { return }
        let portrait = size.height >= size.width
        sheetHeight?.isActive = portrait
        sheetWidth?.isActive = !portrait
        sheetBottom?.isActive = true
        sheetLeading?.isActive = portrait
        sheetTrailing?.isActive = true
        sheetTop?.isActive = !portrait
    }

    private func addCloseButton(to container: UIView) {
        let button = UIButton(type: .system)
        button.setTitle("×", for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 24, weight: .regular)
        button.setTitleColor(.label, for: .normal)
        button.backgroundColor = UIColor.systemBackground.withAlphaComponent(0.85)
        button.layer.cornerRadius = 18
        button.accessibilityLabel = "Close"
        button.translatesAutoresizingMaskIntoConstraints = false
        button.addTarget(self, action: #selector(onClose), for: .touchUpInside)
        container.addSubview(button)
        NSLayoutConstraint.activate([
            button.topAnchor.constraint(equalTo: container.safeAreaLayoutGuide.topAnchor, constant: 8),
            button.trailingAnchor.constraint(equalTo: container.safeAreaLayoutGuide.trailingAnchor, constant: -12),
            button.widthAnchor.constraint(greaterThanOrEqualToConstant: 44),
            button.heightAnchor.constraint(greaterThanOrEqualToConstant: 44),
        ])
    }

    @objc private func onClose() {
        session?.dismiss(reason: "user")
    }

    @objc private func onBackdrop() {
        session?.dismiss(reason: "user")
    }

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard message.name == "WeSurvey", let event = WeSurveyEvent.parse(message.body) else {
            return
        }
        session?.handleBridgeEvent(event)
    }

    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let url = navigationAction.request.url else {
            decisionHandler(.cancel)
            return
        }
        if let error = allowlist.errorIfBlocked(url) {
            if navigationAction.targetFrame?.isMainFrame == true {
                session?.emit(WeSurveyEvent(type: "failed", payload: [
                    "code": error.code,
                    "message": error.errorDescription ?? error.code,
                ]))
            }
            decisionHandler(.cancel)
            return
        }
        decisionHandler(.allow)
    }

    func webView(_ webView: WKWebView, decidePolicyFor navigationResponse: WKNavigationResponse, decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void) {
        if navigationResponse.isForMainFrame,
           let http = navigationResponse.response as? HTTPURLResponse,
           http.statusCode >= 400 {
            session?.emit(WeSurveyEvent(type: "failed", payload: [
                "code": WeSurveyError.loadFailed.code,
                "message": "http_\(http.statusCode)",
            ]))
        }
        decisionHandler(.allow)
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        session?.emit(WeSurveyEvent(type: "failed", payload: [
            "code": WeSurveyError.loadFailed.code,
            "message": error.localizedDescription,
        ]))
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        session?.emit(WeSurveyEvent(type: "failed", payload: [
            "code": WeSurveyError.loadFailed.code,
            "message": error.localizedDescription,
        ]))
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        session?.emit(WeSurveyEvent(type: "failed", payload: [
            "code": WeSurveyError.loadFailed.code,
            "message": "render_process_terminated",
        ]))
        session?.dismiss(reason: "error")
    }

    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        if navigationAction.targetFrame == nil, let url = navigationAction.request.url {
            if let error = allowlist.errorIfBlocked(url) {
                session?.emit(WeSurveyEvent(type: "failed", payload: [
                    "code": error.code,
                    "message": error.errorDescription ?? error.code,
                ]))
            } else {
                webView.load(navigationAction.request)
            }
        }
        return nil
    }

    func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping () -> Void) {
        let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler() })
        present(alert, animated: true)
    }

    func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (Bool) -> Void) {
        let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel) { _ in completionHandler(false) })
        alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler(true) })
        present(alert, animated: true)
    }

    func webView(_ webView: WKWebView, runJavaScriptTextInputPanelWithPrompt prompt: String, defaultText: String?, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (String?) -> Void) {
        let alert = UIAlertController(title: nil, message: prompt, preferredStyle: .alert)
        alert.addTextField { $0.text = defaultText }
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel) { _ in completionHandler(nil) })
        alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in
            completionHandler(alert.textFields?.first?.text)
        })
        present(alert, animated: true)
    }

    @available(iOS 15.0, *)
    func webView(
        _ webView: WKWebView,
        requestMediaCapturePermissionFor origin: WKSecurityOrigin,
        initiatedByFrame frame: WKFrameInfo,
        type: WKMediaCaptureType,
        decisionHandler: @escaping (WKPermissionDecision) -> Void
    ) {
        guard origin.protocol.lowercased() == "https",
              allowlist.hosts.contains(origin.host.lowercased()) else {
            decisionHandler(.deny)
            return
        }
        decisionHandler(.prompt)
    }

    deinit {
        webView?.configuration.userContentController.removeScriptMessageHandler(forName: "WeSurvey")
    }
}

private final class WeakScriptMessageHandler: NSObject, WKScriptMessageHandler {
    private weak var target: WKScriptMessageHandler?

    init(_ target: WKScriptMessageHandler) {
        self.target = target
    }

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        target?.userContentController(userContentController, didReceive: message)
    }
}
