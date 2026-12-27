import UIKit
import WebKit

/// Oynatıcıyı (siteden) tam ekran açan ana ekran. Sunucu adresi kullanıcıya gösterilmez.
final class PlayerViewController: UIViewController, WKNavigationDelegate, WKUIDelegate {

    private var webView: WKWebView!
    private let errorView = UIView()
    private let errorLabel = UILabel()
    private let spinner = UIActivityIndicatorView(style: .large)
    private var retryTimer: Timer?
    private var retryCount = 0

    private let bg = UIColor(red: 0.039, green: 0.063, blue: 0.188, alpha: 1)
    private let accent = UIColor(red: 1.0, green: 0.42, blue: 0.17, alpha: 1)

    private var startURL: URL {
        let s = (Bundle.main.object(forInfoDictionaryKey: "CPServerURL") as? String) ?? ""
        return URL(string: s) ?? URL(string: "http://citypanel.giize.com:3058/player")!
    }

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }
    override var prefersHomeIndicatorAutoHidden: Bool { true }
    override var prefersStatusBarHidden: Bool { view.bounds.width > view.bounds.height }   // yatayda tam ekran
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask {
        UIDevice.current.userInterfaceIdiom == .pad ? .all : .allButUpsideDown
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = bg

        let cfg = WKWebViewConfiguration()
        cfg.allowsInlineMediaPlayback = true
        cfg.mediaTypesRequiringUserActionForPlayback = []
        cfg.allowsAirPlayForMediaPlayback = true
        cfg.allowsPictureInPictureMediaPlayback = true
        cfg.websiteDataStore = .default()   // çerezler, favoriler ve listeler kalıcı
        cfg.applicationNameForUserAgent = "Version/17.0 Mobile/15E148 Safari/604.1 CityPlusIOS/1.0"
        if #available(iOS 15.4, *) { cfg.preferences.isElementFullscreenEnabled = true }
        cfg.preferences.javaScriptCanOpenWindowsAutomatically = true

        // sayfa uygulamanın içinde açıldığını bilsin (ana ekrana ekle / indir önerileri gizlenir)
        let js = "window.cpIOSApp=true;document.documentElement&&document.documentElement.classList.add('ios-app');"
        cfg.userContentController.addUserScript(WKUserScript(source: js, injectionTime: .atDocumentStart, forMainFrameOnly: false))

        webView = WKWebView(frame: view.bounds, configuration: cfg)
        webView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.isOpaque = false
        webView.backgroundColor = bg
        webView.scrollView.backgroundColor = bg
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.scrollView.bounces = false
        webView.allowsBackForwardNavigationGestures = true
        if #available(iOS 16.4, *) { webView.isInspectable = false }
        view.addSubview(webView)

        buildErrorView()
        spinner.color = accent
        spinner.translatesAutoresizingMaskIntoConstraints = false
        spinner.hidesWhenStopped = true
        view.addSubview(spinner)
        NSLayoutConstraint.activate([
            spinner.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            spinner.centerYAnchor.constraint(equalTo: view.centerYAnchor)
        ])

        NotificationCenter.default.addObserver(self, selector: #selector(appActive),
                                               name: UIApplication.didBecomeActiveNotification, object: nil)
        load()
    }

    override func viewWillTransition(to size: CGSize, with coordinator: UIViewControllerTransitionCoordinator) {
        super.viewWillTransition(to: size, with: coordinator)
        coordinator.animate(alongsideTransition: { _ in self.setNeedsStatusBarAppearanceUpdate() })
    }

    private func load() {
        errorView.isHidden = true
        spinner.startAnimating()
        var req = URLRequest(url: startURL)
        req.cachePolicy = .useProtocolCachePolicy
        req.timeoutInterval = 30
        webView.load(req)
    }

    @objc private func appActive() {
        // bağlantı hatası ekranındaysa uygulamaya dönünce yeniden dene
        if !errorView.isHidden { load() }
    }

    // MARK: Bağlantı hatası ekranı (adres gösterilmez)
    private func buildErrorView() {
        errorView.translatesAutoresizingMaskIntoConstraints = false
        errorView.backgroundColor = bg
        errorView.isHidden = true
        view.addSubview(errorView)
        NSLayoutConstraint.activate([
            errorView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            errorView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            errorView.topAnchor.constraint(equalTo: view.topAnchor),
            errorView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        let title = UILabel()
        title.text = "Sunucuya bağlanılamadı"
        title.font = .boldSystemFont(ofSize: 22)
        title.textColor = .white
        title.textAlignment = .center

        errorLabel.text = "İnternet bağlantını kontrol et. Birkaç saniye içinde yeniden denenecek."
        errorLabel.font = .systemFont(ofSize: 15)
        errorLabel.textColor = UIColor(white: 1, alpha: 0.7)
        errorLabel.numberOfLines = 0
        errorLabel.textAlignment = .center

        let btn = UIButton(type: .system)
        btn.setTitle("Tekrar dene", for: .normal)
        btn.titleLabel?.font = .boldSystemFont(ofSize: 17)
        btn.setTitleColor(UIColor(red: 0.08, green: 0.09, blue: 0.11, alpha: 1), for: .normal)
        btn.backgroundColor = accent
        btn.layer.cornerRadius = 14
        btn.contentEdgeInsets = UIEdgeInsets(top: 14, left: 32, bottom: 14, right: 32)
        btn.addTarget(self, action: #selector(retryTap), for: .touchUpInside)

        let stack = UIStackView(arrangedSubviews: [title, errorLabel, btn])
        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = 16
        stack.translatesAutoresizingMaskIntoConstraints = false
        errorView.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.centerXAnchor.constraint(equalTo: errorView.centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: errorView.centerYAnchor),
            stack.leadingAnchor.constraint(greaterThanOrEqualTo: errorView.leadingAnchor, constant: 28),
            stack.trailingAnchor.constraint(lessThanOrEqualTo: errorView.trailingAnchor, constant: -28)
        ])
    }

    @objc private func retryTap() {
        retryCount = 0
        load()
    }

    private func showError() {
        spinner.stopAnimating()
        errorView.isHidden = false
        view.bringSubviewToFront(errorView)
        retryTimer?.invalidate()
        retryCount += 1
        let delay = min(30.0, 3.0 * Double(retryCount))   // 3, 6, 9 … sn sonra kendiliğinden yeniden dener
        retryTimer = Timer.scheduledTimer(withTimeInterval: delay, repeats: false) { [weak self] _ in
            guard let self = self, !self.errorView.isHidden else { return }
            self.load()
        }
    }

    // MARK: WKNavigationDelegate
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        spinner.stopAnimating()
        errorView.isHidden = true
        retryCount = 0
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        let e = error as NSError
        if e.code == NSURLErrorCancelled { return }
        if e.domain == "WebKitErrorDomain" && e.code == 102 { return }   // indirme / çerçeve değişimi
        showError()
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        let e = error as NSError
        if e.code == NSURLErrorCancelled { return }
        spinner.stopAnimating()
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        // bellek yetmediğinde iOS sayfayı kapatabilir: kendiliğinden yeniden aç
        webView.reload()
    }

    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let url = navigationAction.request.url else { return decisionHandler(.allow) }
        let scheme = (url.scheme ?? "").lowercased()
        if scheme == "http" || scheme == "https" || scheme == "about" || scheme == "blob" || scheme == "data" {
            // sunucudaki sayfalar uygulamada; başka sitelere giden bağlantılar (WhatsApp vb.) Safari'de açılır
            if navigationAction.navigationType == .linkActivated, let host = url.host,
               host != startURL.host, scheme.hasPrefix("http") {
                UIApplication.shared.open(url)
                return decisionHandler(.cancel)
            }
            return decisionHandler(.allow)
        }
        // whatsapp:, tel:, mailto: … sistem uygulamasında açılır
        UIApplication.shared.open(url)
        decisionHandler(.cancel)
    }

    // MARK: WKUIDelegate
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                 for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        if let url = navigationAction.request.url {
            if url.host == startURL.host { webView.load(navigationAction.request) } else { UIApplication.shared.open(url) }
        }
        return nil
    }

    func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String,
                 initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping () -> Void) {
        let a = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        a.addAction(UIAlertAction(title: "Tamam", style: .default) { _ in completionHandler() })
        present(a, animated: true)
    }

    func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String,
                 initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (Bool) -> Void) {
        let a = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        a.addAction(UIAlertAction(title: "Vazgeç", style: .cancel) { _ in completionHandler(false) })
        a.addAction(UIAlertAction(title: "Tamam", style: .default) { _ in completionHandler(true) })
        present(a, animated: true)
    }

    func webView(_ webView: WKWebView, runJavaScriptTextInputPanelWithPrompt prompt: String, defaultText: String?,
                 initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (String?) -> Void) {
        let a = UIAlertController(title: nil, message: prompt, preferredStyle: .alert)
        a.addTextField { $0.text = defaultText }
        a.addAction(UIAlertAction(title: "Vazgeç", style: .cancel) { _ in completionHandler(nil) })
        a.addAction(UIAlertAction(title: "Tamam", style: .default) { _ in completionHandler(a.textFields?.first?.text) })
        present(a, animated: true)
    }
}
