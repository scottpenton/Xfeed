import Cocoa
import WebKit

class AppDelegate: NSObject, NSApplicationDelegate, WKNavigationDelegate, WKUIDelegate {
    var window: NSWindow!
    var webView: WKWebView!
    var alwaysOnTopMenuItem: NSMenuItem!

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Configure window style and creation
        let styleMask: NSWindow.StyleMask = [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView]
        window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 1100, height: 800),
            styleMask: styleMask,
            backing: .buffered,
            defer: false
        )
        window.minSize = NSSize(width: 480, height: 600)
        window.center()
        window.title = "XFeed"
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        
        // Persist window position automatically
        window.setFrameAutosaveName("XFeedMainWindow")

        // WKWebView Configuration
        let webConfiguration = WKWebViewConfiguration()
        webConfiguration.websiteDataStore = WKWebsiteDataStore.default()
        
        // Setup user content controller for injecting custom styling
        let userContentController = WKUserContentController()
        
        // Custom CSS injection to make scrollbars blend in nicely with macOS
        let css = """
        ::-webkit-scrollbar {
            width: 8px;
            height: 8px;
        }
        ::-webkit-scrollbar-track {
            background: transparent;
        }
        ::-webkit-scrollbar-thumb {
            background: rgba(128, 128, 128, 0.25);
            border-radius: 4px;
        }
        ::-webkit-scrollbar-thumb:hover {
            background: rgba(128, 128, 128, 0.45);
        }
        """
        let userScript = WKUserScript(
            source: "var style = document.createElement('style'); style.innerHTML = `\(css)`; document.head.appendChild(style);",
            injectionTime: .atDocumentEnd,
            forMainFrameOnly: true
        )
        userContentController.addUserScript(userScript)
        webConfiguration.userContentController = userContentController

        webView = WKWebView(frame: .zero, configuration: webConfiguration)
        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.allowsBackForwardNavigationGestures = true
        
        // Safari macOS User Agent to ensure full features of X are loaded
        webView.customUserAgent = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.4 Safari/605.1.15"
        
        window.contentView = webView
        window.makeKeyAndOrderFront(nil)
        
        setupMenu()
        loadHome()
    }
    
    func loadHome() {
        if let url = URL(string: "https://x.com") {
            let request = URLRequest(url: url)
            webView.load(request)
        }
    }
    
    // WKNavigationDelegate: Intercept external navigation and route to default browser
    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        if let url = navigationAction.request.url {
            let host = url.host ?? ""
            // Allow native navigation within X and associated auth systems
            if host.contains("x.com") || host.contains("twitter.com") || host.contains("api.twitter.com") || host.contains("t.co") || url.absoluteString.contains("appleid.apple.com") || url.absoluteString.contains("accounts.google.com") {
                decisionHandler(.allow)
            } else {
                // Open external links in default web browser
                NSWorkspace.shared.open(url)
                decisionHandler(.cancel)
            }
        } else {
            decisionHandler(.allow)
        }
    }
    
    // WKUIDelegate: Handle target="_blank" window creation (external links)
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        if let url = navigationAction.request.url {
            NSWorkspace.shared.open(url)
        }
        return nil
    }

    // Setup macOS menu bar programmatically
    func setupMenu() {
        let mainMenu = NSMenu()
        
        // App Menu
        let appMenuItem = NSMenuItem()
        mainMenu.addItem(appMenuItem)
        let appSubMenu = NSMenu()
        appMenuItem.submenu = appSubMenu
        appSubMenu.addItem(withTitle: "About XFeed", action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: "")
        appSubMenu.addItem(NSMenuItem.separator())
        appSubMenu.addItem(withTitle: "Hide XFeed", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        appSubMenu.addItem(withTitle: "Hide Others", action: #selector(NSApplication.hideOtherApplications(_:)), keyEquivalent: "h").keyEquivalentModifierMask = [.command, .option]
        appSubMenu.addItem(withTitle: "Show All", action: #selector(NSApplication.unhideAllApplications(_:)), keyEquivalent: "")
        appSubMenu.addItem(NSMenuItem.separator())
        appSubMenu.addItem(withTitle: "Quit XFeed", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        
        // Edit Menu (Crucial for text fields copy/paste within the WKWebView)
        let editMenuItem = NSMenuItem()
        mainMenu.addItem(editMenuItem)
        let editSubMenu = NSMenu(title: "Edit")
        editMenuItem.submenu = editSubMenu
        editSubMenu.addItem(withTitle: "Undo", action: #selector(EditActions.undo(_:)), keyEquivalent: "z")
        editSubMenu.addItem(withTitle: "Redo", action: #selector(EditActions.redo(_:)), keyEquivalent: "Z")
        editSubMenu.addItem(NSMenuItem.separator())
        editSubMenu.addItem(withTitle: "Cut", action: #selector(EditActions.cut(_:)), keyEquivalent: "x")
        editSubMenu.addItem(withTitle: "Copy", action: #selector(EditActions.copy(_:)), keyEquivalent: "c")
        editSubMenu.addItem(withTitle: "Paste", action: #selector(EditActions.paste(_:)), keyEquivalent: "v")
        editSubMenu.addItem(withTitle: "Select All", action: #selector(EditActions.selectAll(_:)), keyEquivalent: "a")
        
        // Navigation Menu
        let navMenuItem = NSMenuItem()
        mainMenu.addItem(navMenuItem)
        let navSubMenu = NSMenu(title: "Navigation")
        navMenuItem.submenu = navSubMenu
        navSubMenu.addItem(withTitle: "Back", action: #selector(goBack), keyEquivalent: "[")
        navSubMenu.addItem(withTitle: "Forward", action: #selector(goForward), keyEquivalent: "]")
        navSubMenu.addItem(withTitle: "Reload", action: #selector(reloadPage), keyEquivalent: "r")
        navSubMenu.addItem(withTitle: "Home", action: #selector(goHome), keyEquivalent: "H").keyEquivalentModifierMask = [.command, .shift]
        navSubMenu.addItem(NSMenuItem.separator())
        navSubMenu.addItem(withTitle: "Clear Cookies & Cache", action: #selector(clearCache), keyEquivalent: "")
        
        // View Menu
        let viewMenuItem = NSMenuItem()
        mainMenu.addItem(viewMenuItem)
        let viewSubMenu = NSMenu(title: "View")
        viewMenuItem.submenu = viewSubMenu
        alwaysOnTopMenuItem = NSMenuItem(title: "Always on Top", action: #selector(toggleAlwaysOnTop), keyEquivalent: "T")
        alwaysOnTopMenuItem.keyEquivalentModifierMask = [.command, .shift]
        viewSubMenu.addItem(alwaysOnTopMenuItem)
        
        NSApp.mainMenu = mainMenu
    }
    
    @objc func goBack() {
        if webView.canGoBack {
            webView.goBack()
        }
    }
    
    @objc func goForward() {
        if webView.canGoForward {
            webView.goForward()
        }
    }
    
    @objc func reloadPage() {
        webView.reload()
    }
    
    @objc func goHome() {
        loadHome()
    }
    
    @objc func toggleAlwaysOnTop() {
        if window.level == .floating {
            window.level = .normal
            alwaysOnTopMenuItem.state = .off
        } else {
            window.level = .floating
            alwaysOnTopMenuItem.state = .on
        }
    }
    
    @objc func clearCache() {
        let websiteDataTypes = NSSet(array: [WKWebsiteDataTypeDiskCache, WKWebsiteDataTypeMemoryCache, WKWebsiteDataTypeCookies])
        let dateFrom = Date(timeIntervalSince1970: 0)
        WKWebsiteDataStore.default().removeData(ofTypes: websiteDataTypes as! Set<String>, modifiedSince: dateFrom) {
            self.loadHome()
        }
    }
}

// Instantiate custom app delegate and run main event loop
let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.run()

// Custom protocol to expose standard AppKit selector signatures to Swift compiler without warnings
@objc protocol EditActions {
    func undo(_ sender: Any?)
    func redo(_ sender: Any?)
    func cut(_ sender: Any?)
    func copy(_ sender: Any?)
    func paste(_ sender: Any?)
    func selectAll(_ sender: Any?)
}
