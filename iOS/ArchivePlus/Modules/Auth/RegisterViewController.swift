import UIKit

final class RegisterViewController: UIViewController {
    private let scroll  = UIScrollView()
    private let content = UIView()

    private lazy var lastNameField  = APTextField(label: "Фамилия *", placeholder: L.s("placeholder.lastname"))
    private lazy var firstNameField = APTextField(label: "Имя *", placeholder: L.s("placeholder.firstname"))
    private lazy var middleNameField = APTextField(label: "Отчество (необязательно)", placeholder: L.s("placeholder.middlename"))
    private let emailField     = APTextField(label: "Email", placeholder: "example@mail.kz", keyboard: .emailAddress)
    private let phoneField     = APTextField(label: "Телефон (необязательно)", placeholder: "+7 (___) ___-__-__", keyboard: .phonePad)
    private let iinField       = APTextField(label: "ИИН (необязательно)", placeholder: "12 цифр", keyboard: .numberPad)
    private let passField      = APTextField(label: "Пароль", placeholder: "Минимум 8 символов", isSecure: true)
    private let confirmField   = APTextField(label: "Подтвердите пароль", isSecure: true)

    private let errorLabel: UILabel = {
        let l = UILabel(); l.font = .systemFont(ofSize: 13); l.textColor = .systemRed
        l.numberOfLines = 0; l.isHidden = true; return l
    }()
    private let createBtn = APButton(title: L.s("auth.create"))

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        lastNameField.updatePlaceholder(L.s("placeholder.lastname"))
        firstNameField.updatePlaceholder(L.s("placeholder.firstname"))
        middleNameField.updatePlaceholder(L.s("placeholder.middlename"))
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = L.s("auth.register")
        view.backgroundColor = .systemBackground
        navigationController?.setNavigationBarHidden(false, animated: true)
        setupUI(); setupKeyboard()
        createBtn.addTarget(self, action: #selector(createTapped), for: .touchUpInside)
        let tap = UITapGestureRecognizer(target: view, action: #selector(UIView.endEditing))
        view.addGestureRecognizer(tap)

        // Запрет цифр в текстовых полях имени
        [lastNameField, firstNameField, middleNameField].forEach {
            $0.textField.addTarget(self, action: #selector(nameFieldChanged(_:)), for: .editingChanged)
        }
    }

    // Фильтруем цифры и спецсимволы — только буквы, дефис и пробел
    @objc private func nameFieldChanged(_ sender: UITextField) {
        guard let text = sender.text else { return }
        let filtered = text.filter { $0.isLetter || $0 == "-" || $0 == " " }
        if filtered != text { sender.text = filtered }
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
        let stack = UIStackView(arrangedSubviews: [
            sectionLabel("Личные данные"),
            lastNameField, firstNameField, middleNameField,
            emailField, phoneField, iinField,
            sectionLabel("Безопасность"),
            passField, confirmField,
            errorLabel, createBtn
        ])
        stack.axis = .vertical; stack.spacing = 12
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.setCustomSpacing(20, after: iinField)
        stack.setCustomSpacing(20, after: confirmField)
        content.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: content.topAnchor, constant: 20),
            stack.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 24),
            stack.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -24),
            stack.bottomAnchor.constraint(equalTo: content.bottomAnchor, constant: -40)
        ])
    }

    private func sectionLabel(_ t: String) -> UILabel {
        let l = UILabel(); l.text = t
        l.font = .systemFont(ofSize: 11, weight: .medium); l.textColor = .tertiaryLabel; return l
    }

    @objc private func createTapped() {
        view.endEditing(true)
        let lastName   = lastNameField.text?.trimmingCharacters(in: .whitespaces) ?? ""
        let firstName  = firstNameField.text?.trimmingCharacters(in: .whitespaces) ?? ""
        let middleName = middleNameField.text?.trimmingCharacters(in: .whitespaces) ?? ""
        let email      = emailField.text ?? ""
        let pass       = passField.text ?? ""
        let conf       = confirmField.text ?? ""

        // Валидация
        guard !lastName.isEmpty else { showError("Введите фамилию"); lastNameField.shake(); return }
        guard !firstName.isEmpty else { showError("Введите имя"); firstNameField.shake(); return }

        // Проверка только буквы
        let nameRegex = "^[\\p{L}\\-\\s]+$"
        let pred = NSPredicate(format: "SELF MATCHES %@", nameRegex)
        guard pred.evaluate(with: lastName) else { showError("Фамилия должна содержать только буквы"); lastNameField.shake(); return }
        guard pred.evaluate(with: firstName) else { showError("Имя должно содержать только буквы"); firstNameField.shake(); return }
        if !middleName.isEmpty {
            guard pred.evaluate(with: middleName) else { showError("Отчество должно содержать только буквы"); middleNameField.shake(); return }
        }

        guard email.contains("@") else { showError("Введите корректный email"); emailField.shake(); return }
        guard pass.count >= 8 else { showError(L.s("auth.min8")); passField.shake(); return }
        guard pass == conf else { showError("Пароли не совпадают"); confirmField.shake(); return }

        // Собираем ФИО
        let fullName = middleName.isEmpty ? "\(lastName) \(firstName)" : "\(lastName) \(firstName) \(middleName)"

        errorLabel.isHidden = true; createBtn.setLoading(true)
        APIClient.shared.register(fullName: fullName, email: email, password: pass,
                                   iin: iinField.text?.isEmpty == false ? iinField.text : nil,
                                   phone: phoneField.text?.isEmpty == false ? phoneField.text : nil) { [weak self] result in
            self?.createBtn.setLoading(false)
            switch result {
            case .success(let resp):
                APIClient.shared.saveAuth(resp)
                let vc = MainTabBarController()
                self?.navigationController?.setViewControllers([vc], animated: true)
            case .failure(let err):
                self?.showError(err.localizedDescription)
            }
        }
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
