import UIKit

final class LoginViewController: UIViewController {
    private let scroll  = UIScrollView()
    private let content = UIView()

    private let langControl: UISegmentedControl = {
        let sc = UISegmentedControl(items: ["ҚАЗ", "РУС", "ENG"])
        sc.selectedSegmentIndex = 1
        sc.selectedSegmentTintColor = .archiveBlue
        sc.setTitleTextAttributes([.foregroundColor: UIColor.white], for: .selected)
        sc.setTitleTextAttributes([.foregroundColor: UIColor.archiveBlue], for: .normal)
        return sc
    }()

    private let logoView: UIView = {
        let v = UIView()
        v.backgroundColor = .clear
        v.layer.cornerRadius = 20
        
        v.translatesAutoresizingMaskIntoConstraints = false
        return v
    }()
    private let logoIcon: UIImageView = {
        let iv = UIImageView(image: UIImage.archiveLogo)
        iv.contentMode = .scaleAspectFit
        iv.translatesAutoresizingMaskIntoConstraints = false; return iv
    }()
    private let titleLabel: UILabel = {
        let l = UILabel(); l.font = .systemFont(ofSize: 24, weight: .medium); l.textAlignment = .center; return l
    }()
    private let subtitleLabel: UILabel = {
        let l = UILabel(); l.font = .systemFont(ofSize: 14); l.textColor = .secondaryLabel; l.textAlignment = .center; return l
    }()
    private lazy var emailField    = APTextField(label: L.s("auth.email"), placeholder: "example@mail.kz", keyboard: .emailAddress)
    private lazy var passwordField = APTextField(label: L.s("auth.password"), placeholder: L.s("auth.min8"), isSecure: true)
    private let errorLabel: UILabel = {
        let l = UILabel(); l.font = .systemFont(ofSize: 13); l.textColor = .systemRed
        l.numberOfLines = 0; l.textAlignment = .center; l.isHidden = true; return l
    }()
    private lazy var loginBtn    = APButton(title: L.s("auth.login"))
    private lazy var registerBtn = APButton(title: L.s("auth.register"), style: .outline)

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        navigationController?.setNavigationBarHidden(true, animated: false)
        // Выбираем текущий язык
        let langMap = ["kk": 0, "ru": 1, "en": 2]
        langControl.selectedSegmentIndex = langMap[L.shared.currentLang] ?? 1
        setupUI(); setupKeyboard()
        loginBtn.addTarget(self, action: #selector(loginTapped), for: .touchUpInside)
        registerBtn.addTarget(self, action: #selector(registerTapped), for: .touchUpInside)
        langControl.addTarget(self, action: #selector(langChanged), for: .valueChanged)
        let tap = UITapGestureRecognizer(target: view, action: #selector(UIView.endEditing))
        view.addGestureRecognizer(tap)
        updateTexts()
    }

    private func updateTexts() {
        titleLabel.text    = L.s("auth.welcome")
        subtitleLabel.text = L.s("auth.subtitle")
        loginBtn.setTitle(L.s("auth.login"), for: .normal)
        registerBtn.setTitle(L.s("auth.register"), for: .normal)
    }

    private func setupUI() {
        scroll.translatesAutoresizingMaskIntoConstraints = false
        content.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scroll); scroll.addSubview(content)
        scroll.pinToEdges(of: view)
        NSLayoutConstraint.activate([
            content.topAnchor.constraint(equalTo: scroll.topAnchor),
            content.leadingAnchor.constraint(equalTo: scroll.leadingAnchor),
            content.trailingAnchor.constraint(equalTo: scroll.trailingAnchor),
            content.bottomAnchor.constraint(equalTo: scroll.bottomAnchor),
            content.widthAnchor.constraint(equalTo: scroll.widthAnchor)
        ])
        logoView.addSubview(logoIcon)
        NSLayoutConstraint.activate([
            logoIcon.centerXAnchor.constraint(equalTo: logoView.centerXAnchor),
            logoIcon.centerYAnchor.constraint(equalTo: logoView.centerYAnchor),
            logoIcon.widthAnchor.constraint(equalTo: logoView.widthAnchor),
            logoIcon.heightAnchor.constraint(equalTo: logoView.heightAnchor)
        ])
        let stack = UIStackView(arrangedSubviews: [
            langControl, logoView, titleLabel, subtitleLabel,
            emailField, passwordField, errorLabel, loginBtn, registerBtn
        ])
        stack.axis = .vertical; stack.spacing = 12; stack.alignment = .center
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.setCustomSpacing(24, after: langControl)
        stack.setCustomSpacing(16, after: logoView)
        stack.setCustomSpacing(4, after: titleLabel)
        stack.setCustomSpacing(28, after: subtitleLabel)
        stack.setCustomSpacing(20, after: passwordField)
        content.addSubview(stack)
        NSLayoutConstraint.activate([
            langControl.widthAnchor.constraint(equalTo: stack.widthAnchor),
            logoView.widthAnchor.constraint(equalToConstant: 200),
            logoView.heightAnchor.constraint(equalToConstant: 200),
            stack.topAnchor.constraint(equalTo: content.topAnchor, constant: 60),
            stack.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 28),
            stack.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -28),
            stack.bottomAnchor.constraint(equalTo: content.bottomAnchor, constant: -40)
        ])
        for v in [emailField, passwordField, loginBtn, registerBtn, errorLabel] {
            v.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true
        }
    }

    @objc private func langChanged() {
        let langs = ["kk", "ru", "en"]
        L.shared.currentLang = langs[langControl.selectedSegmentIndex]
        updateTexts()
        emailField.updateLabel(L.s("auth.email"))
        emailField.updatePlaceholder("example@mail.kz")
        passwordField.updateLabel(L.s("auth.password"))
        passwordField.updatePlaceholder(L.s("auth.min8"))
    }

    @objc private func loginTapped() {
        view.endEditing(true)
        let email = emailField.text ?? ""; let pass = passwordField.text ?? ""
        guard !email.isEmpty else { showError("Заполните email"); return }
        guard pass.count >= 8 else { showError(L.s("auth.min8")); passwordField.shake(); return }
        loginBtn.setLoading(true); errorLabel.isHidden = true
        APIClient.shared.login(email: email, password: pass) { [weak self] result in
            self?.loginBtn.setLoading(false)
            switch result {
            case .success(let resp):
                APIClient.shared.saveAuth(resp)
                let vc: UIViewController
                if resp.user.role == "ADMIN" {
                    vc = UINavigationController(rootViewController: AdminDashboardViewController())
                } else {
                    vc = MainTabBarController()
                }
                UIApplication.shared.windows.first?.rootViewController = vc
            case .failure(let err):
                self?.showError(err.localizedDescription)
                self?.emailField.shake(); self?.passwordField.shake()
            }
        }
    }

    @objc private func registerTapped() {
        navigationController?.pushViewController(RegisterViewController(), animated: true)
    }

    private func showError(_ msg: String) { errorLabel.text = msg; errorLabel.isHidden = false }

    private func setupKeyboard() {
        NotificationCenter.default.addObserver(self, selector: #selector(kbShow), name: UIResponder.keyboardWillShowNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(kbHide), name: UIResponder.keyboardWillHideNotification, object: nil)
    }
    @objc private func kbShow(_ n: Notification) {
        if let f = n.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect { scroll.contentInset.bottom = f.height + 20 }
    }
    @objc private func kbHide(_ n: Notification) { scroll.contentInset.bottom = 0 }
}
