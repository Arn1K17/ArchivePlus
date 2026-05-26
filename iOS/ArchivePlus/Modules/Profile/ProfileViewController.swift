import UIKit

final class ProfileViewController: UIViewController, UITableViewDataSource, UITableViewDelegate {
    private let tableView = UITableView(frame: .zero, style: .insetGrouped)

    private var sections: [(String, [(String, String, String)])] {[
        (L.s("profile.account"), [
            ("person.circle",   L.s("profile.personal"), "personal"),
            ("bell",            L.s("profile.notify"),   ""),
            ("globe",           L.s("profile.lang"),     "lang")
        ]),
        (L.s("profile.archive"), [
            ("calendar.badge.clock",   L.s("profile.bookings"), "bookings"),
            ("clock.arrow.circlepath", L.s("profile.history"),  "history")
        ]),
        (L.s("profile.other"), [
            ("questionmark.circle",                  L.s("profile.help"),   ""),
            ("rectangle.portrait.and.arrow.right",  L.s("profile.logout"), "logout")
        ])
    ]}

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        title = L.s("profile.title")
        tableView.reloadData()
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = L.s("profile.title")
        view.backgroundColor = .systemGroupedBackground
        tableView.translatesAutoresizingMaskIntoConstraints = false
        tableView.dataSource = self; tableView.delegate = self
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "c")
        view.addSubview(tableView); tableView.pinToEdges(of: view)
        let header = ProfileHeaderView()
        header.frame = CGRect(x: 0, y: 0, width: 0, height: 120)
        if let u = APIClient.shared.currentUser { header.configure(name: u.fullName, email: u.email) }
        tableView.tableHeaderView = header
    }

    func numberOfSections(in tv: UITableView) -> Int { sections.count }
    func tableView(_ tv: UITableView, numberOfRowsInSection s: Int) -> Int { sections[s].1.count }
    func tableView(_ tv: UITableView, titleForHeaderInSection s: Int) -> String? { sections[s].0 }

    func tableView(_ tv: UITableView, cellForRowAt ip: IndexPath) -> UITableViewCell {
        let c = tv.dequeueReusableCell(withIdentifier: "c", for: ip)
        let row = sections[ip.section].1[ip.row]
        var cfg = c.defaultContentConfiguration()
        cfg.image = UIImage(systemName: row.0)
        cfg.imageProperties.tintColor = .archiveBlue
        cfg.text = row.1
        if row.2 == "logout" { cfg.textProperties.color = .systemRed }
        c.contentConfiguration = cfg; c.accessoryType = .disclosureIndicator
        return c
    }

    func tableView(_ tv: UITableView, didSelectRowAt ip: IndexPath) {
        tv.deselectRow(at: ip, animated: true)
        switch sections[ip.section].1[ip.row].2 {
        case "bookings":
            let vc = BookingsViewController()
            vc.mode = .active
            navigationController?.pushViewController(vc, animated: true)
        case "history":
            let vc = BookingsViewController()
            vc.mode = .history
            navigationController?.pushViewController(vc, animated: true)
        case "personal":
            navigationController?.pushViewController(PersonalDataViewController(), animated: true)
        case "lang":
            let alert = UIAlertController(title: L.s("profile.lang.title"), message: nil, preferredStyle: .actionSheet)
            for (name, code) in [("Русский","ru"),("Қазақша","kk"),("English","en")] {
                let current = L.shared.currentLang == code ? "✓ " : ""
                alert.addAction(UIAlertAction(title: "\(current)\(name)", style: .default) { [weak self] _ in
                    L.shared.currentLang = code
                    self?.tableView.reloadData()
                    self?.title = L.s("profile.title")
                    if let tabs = self?.tabBarController as? MainTabBarController { tabs.updateTitles() }
                })
            }
            alert.addAction(UIAlertAction(title: L.s("btn.cancel"), style: .cancel))
            if let pop = alert.popoverPresentationController { pop.sourceView = tv.cellForRow(at: ip) }
            present(alert, animated: true)
        case "logout":
            let a = UIAlertController(title: L.s("profile.logout.title"), message: nil, preferredStyle: .alert)
            a.addAction(UIAlertAction(title: L.s("btn.cancel"), style: .cancel))
            a.addAction(UIAlertAction(title: L.s("btn.logout"), style: .destructive) { _ in
                APIClient.shared.logout()
                UIApplication.shared.windows.first?.rootViewController = UINavigationController(rootViewController: LoginViewController())
            })
            present(a, animated: true)
        default: break
        }
    }
}

// MARK: - PersonalDataViewController

final class PersonalDataViewController: UIViewController {
    private let scroll  = UIScrollView()
    private let content = UIView()
    private var lastNameField  = APTextField(label: "Фамилия", placeholder: "")
    private var firstNameField = APTextField(label: "Имя", placeholder: "")
    private var middleNameField = APTextField(label: "Отчество", placeholder: "")
    private var phoneField     = APTextField(label: "Телефон", placeholder: "+7", keyboard: .phonePad)
    private var iinField       = APTextField(label: "ИИН", placeholder: "", keyboard: .numberPad)
    private let emailLabel     = UILabel()
    private let saveBtn        = APButton(title: "Сохранить")
    private let errorLabel: UILabel = {
        let l = UILabel(); l.font = .systemFont(ofSize: 13); l.textColor = .systemRed
        l.numberOfLines = 0; l.isHidden = true; return l
    }()

    override func viewDidLoad() {
        super.viewDidLoad()
        title = L.s("profile.personal")
        view.backgroundColor = .systemBackground
        setupUI()
        prefill()
        saveBtn.addTarget(self, action: #selector(saveTapped), for: .touchUpInside)
        let tap = UITapGestureRecognizer(target: view, action: #selector(UIView.endEditing))
        view.addGestureRecognizer(tap)
    }

    private func prefill() {
        guard let u = APIClient.shared.currentUser else { return }
        let parts = u.fullName.split(separator: " ")
        lastNameField.textField.text   = parts.count > 0 ? String(parts[0]) : ""
        firstNameField.textField.text  = parts.count > 1 ? String(parts[1]) : ""
        middleNameField.textField.text = parts.count > 2 ? String(parts[2]) : ""
        phoneField.textField.text = u.phone ?? ""
        iinField.textField.text   = u.iin ?? ""
        emailLabel.text = "Email: \(u.email)"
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
        emailLabel.font = .systemFont(ofSize: 14); emailLabel.textColor = .secondaryLabel

        let stack = UIStackView(arrangedSubviews: [
            emailLabel, lastNameField, firstNameField, middleNameField,
            phoneField, iinField, errorLabel, saveBtn
        ])
        stack.axis = .vertical; stack.spacing = 14
        stack.translatesAutoresizingMaskIntoConstraints = false
        content.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: content.topAnchor, constant: 20),
            stack.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 24),
            stack.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -24),
            stack.bottomAnchor.constraint(equalTo: content.bottomAnchor, constant: -30)
        ])
    }

    @objc private func saveTapped() {
        view.endEditing(true)
        let last   = lastNameField.text?.trimmingCharacters(in: .whitespaces) ?? ""
        let first  = firstNameField.text?.trimmingCharacters(in: .whitespaces) ?? ""
        let middle = middleNameField.text?.trimmingCharacters(in: .whitespaces) ?? ""
        guard !last.isEmpty, !first.isEmpty else {
            errorLabel.text = "Фамилия и имя обязательны"
            errorLabel.isHidden = false; return
        }
        let fullName = middle.isEmpty ? "\(last) \(first)" : "\(last) \(first) \(middle)"
        saveBtn.setLoading(true); errorLabel.isHidden = true
        // Обновляем локально
        if var u = APIClient.shared.currentUser {
            // Сохраняем в UserDefaults через APIClient
            APIClient.shared.updateProfile(fullName: fullName,
                phone: phoneField.text, iin: iinField.text) { [weak self] result in
                self?.saveBtn.setLoading(false)
                switch result {
                case .success:
                    self?.showAlert(title: "Сохранено!", message: "Данные обновлены") {
                        self?.navigationController?.popViewController(animated: true)
                    }
                case .failure(let err):
                    self?.errorLabel.text = err.localizedDescription
                    self?.errorLabel.isHidden = false
                }
            }
        }
    }
}

// MARK: - ProfileHeaderView

final class ProfileHeaderView: UIView {
    private let avatar     = UIView()
    private let initials   = UILabel()
    private let nameLabel  = UILabel()
    private let emailLabel = UILabel()

    override init(frame: CGRect) {
        super.init(frame: frame)
        avatar.backgroundColor = .archiveLightBlue; avatar.layer.cornerRadius = 32
        avatar.translatesAutoresizingMaskIntoConstraints = false
        initials.font = .systemFont(ofSize: 22, weight: .medium)
        initials.textColor = .archiveBlue; initials.textAlignment = .center
        initials.translatesAutoresizingMaskIntoConstraints = false
        nameLabel.font = .systemFont(ofSize: 17, weight: .medium); nameLabel.textAlignment = .center
        emailLabel.font = .systemFont(ofSize: 14); emailLabel.textColor = .secondaryLabel; emailLabel.textAlignment = .center
        avatar.addSubview(initials)
        let stack = UIStackView(arrangedSubviews: [avatar, nameLabel, emailLabel])
        stack.axis = .vertical; stack.alignment = .center; stack.spacing = 6
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        NSLayoutConstraint.activate([
            initials.centerXAnchor.constraint(equalTo: avatar.centerXAnchor),
            initials.centerYAnchor.constraint(equalTo: avatar.centerYAnchor),
            avatar.widthAnchor.constraint(equalToConstant: 64),
            avatar.heightAnchor.constraint(equalToConstant: 64),
            stack.centerXAnchor.constraint(equalTo: centerXAnchor),
            stack.topAnchor.constraint(equalTo: topAnchor, constant: 16),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -12)
        ])
    }
    required init?(coder: NSCoder) { fatalError() }

    func configure(name: String, email: String) {
        nameLabel.text = name; emailLabel.text = email
        let p = name.split(separator: " ")
        initials.text = "\(p.first?.prefix(1) ?? "")\(p.dropFirst().first?.prefix(1) ?? "")"
    }
}
