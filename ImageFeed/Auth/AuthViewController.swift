//
//  AuthViewController.swift
//  ImageFeed
//
//  Created by Yury Semenyushkin on 27.10.25.

import UIKit

protocol AuthViewControllerDelegate: AnyObject {
    func didAuthenticate(_ vc: AuthViewController) async
}

final class AuthViewController: UIViewController {
    @IBOutlet private weak var loginButton: UIButton!
    weak var delegate: AuthViewControllerDelegate?
    private let showWebViewSegueIdentifier = "ShowWebView"
    private let oauthService = OAuth2Service.shared
    
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        configureBackButton()
        if Constants.accessKey.isEmpty || Constants.secretKey.isEmpty {
            loginButton.isEnabled = false
            loginButton.configuration?.title = "Вход в Unsplash не настроен"
        }
    }
    
    @IBAction private func showPreview(_ sender: UIButton) {
        let preview = TabBarController(isPreview: true)
        preview.overrideUserInterfaceStyle = .dark
        present(preview, animated: true)
    }

    private func configureBackButton() {
        navigationController?.navigationBar.backIndicatorImage = UIImage(resource: .navBackButton)
        navigationController?.navigationBar.backIndicatorTransitionMaskImage = UIImage(resource: .navBackButton)
        navigationItem.backBarButtonItem = UIBarButtonItem(title: "", style: .plain, target: nil, action: nil)
        navigationItem.backBarButtonItem?.tintColor = UIColor(resource: .ypBlack)
    }
    
    private func showAuthErrorAlert() {
        let alert = UIAlertController(
            title: "Ошибка входа",
            message: "Не удалось войти в систему",
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "Ок", style: .default))
        present(alert, animated: true)
    }
    
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if segue.identifier == showWebViewSegueIdentifier {
            guard let webViewViewController = segue.destination as? WebViewViewController
            else {
                assertionFailure("Failed to prepare for \(showWebViewSegueIdentifier)")
                return
            }
            let authHelper = AuthHelper()
            let webViewPresenter = WebViewPresenter(authHelper: authHelper)
            webViewViewController.presenter = webViewPresenter
            webViewPresenter.view = webViewViewController
            webViewViewController.delegate = self
        } else {
            super.prepare(for: segue, sender: sender)
        }
    }
}

extension AuthViewController: WebViewViewControllerDelegate {
    func webViewViewController(_ vc: WebViewViewController, didAuthenticateWithCode code: String) {
        Task { [weak self, weak vc] in
            guard let self = self, let vc = vc else { return }
            do {
                UIBlockingProgressHUD.show()
                _ = try await self.oauthService.fetchOAuthToken(code: code)
                await MainActor.run { vc.dismiss(animated: true) }
                await self.delegate?.didAuthenticate(self)
            } catch {
                await MainActor.run { [weak self] in
                    self?.showAuthErrorAlert()
                }
            }
            UIBlockingProgressHUD.dismiss()
        }
    }
    
    func webViewViewControllerDidCancel(_ vc: WebViewViewController) {
        vc.dismiss(animated: true)
    }
}

