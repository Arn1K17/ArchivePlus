import UIKit

final class AdminDashboardViewController: UIViewController, UITableViewDataSource, UITableViewDelegate {
    private let tableView = UITableView(frame: .zero, style: .plain)
    private var bookings: [BookingModel] = []
    private var filtered: [BookingModel] = []
    private let refresh = UIRefreshControl()

    private let totalCard     = StatCard(color: UIColor(hex: "#1A56DB"))
    private let pendingCard   = StatCard(color: UIColor(hex: "#B45309"))
    private let confirmedCard = StatCard(color: UIColor(hex: "#057A55"))
    private let rejectedCard  = StatCard(color: UIColor(hex: "#791F1F"))
    private let filter        = UISegmentedControl(items: ["", "", ""])

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        title = L.s("admin.title")
        navigationItem.rightBarButtonItem?.title = L.s("btn.logout")
        updateFilterTitles()
        tableView.reloadData()
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemGroupedBackground
        title = L.s("admin.title")

        navigationItem.rightBarButtonItem = UIBarButtonItem(
            title: L.s("btn.logout"), style: .plain,
            target: self, action: #selector(logoutTapped))
        navigationItem.leftBarButtonItem = UIBarButtonItem(
            title: "ҚАЗ/РУС/ENG", style: .plain,
            target: self, action: #selector(langTapped))

        setupUI()
        updateFilterTitles()
        loadData()
    }

    private func setupUI() {
        // Карточки статистики
        let row1 = UIStackView(arrangedSubviews: [totalCard, pendingCard])
        row1.axis = .horizontal; row1.spacing = 10; row1.distribution = .fillEqually

        let row2 = UIStackView(arrangedSubviews: [confirmedCard, rejectedCard])
        row2.axis = .horizontal; row2.spacing = 10; row2.distribution = .fillEqually

        let dashGrid = UIStackView(arrangedSubviews: [row1, row2])
        dashGrid.axis = .vertical; dashGrid.spacing = 10

        // Фильтр
        filter.selectedSegmentIndex = 0
        filter.selectedSegmentTintColor = .archiveBlue
        filter.setTitleTextAttributes([.foregroundColor: UIColor.white], for: .selected)
        filter.addTarget(self, action: #selector(filterChanged), for: .valueChanged)

        // Общий стек вверху
        let topStack = UIStackView(arrangedSubviews: [dashGrid, filter])
        topStack.axis = .vertical; topStack.spacing = 14
        topStack.translatesAutoresizingMaskIntoConstraints = false

        let topContainer = UIView()
        topContainer.backgroundColor = .systemGroupedBackground
        topContainer.translatesAutoresizingMaskIntoConstraints = false
        topContainer.addSubview(topStack)
        NSLayoutConstraint.activate([
            topStack.topAnchor.constraint(equalTo: topContainer.topAnchor, constant: 14),
            topStack.leadingAnchor.constraint(equalTo: topContainer.leadingAnchor, constant: 16),
            topStack.trailingAnchor.constraint(equalTo: topContainer.trailingAnchor, constant: -16),
            topStack.bottomAnchor.constraint(equalTo: topContainer.bottomAnchor, constant: -14),
            row1.heightAnchor.constraint(equalToConstant: 72),
            row2.heightAnchor.constraint(equalToConstant: 72),
            filter.heightAnchor.constraint(equalToConstant: 36)
        ])

        // Таблица
        tableView.translatesAutoresizingMaskIntoConstraints = false
        tableView.dataSource = self; tableView.delegate = self
        tableView.register(AdminBookingCell.self, forCellReuseIdentifier: "cell")
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 140
        tableView.refreshControl = refresh
        tableView.backgroundColor = .systemGroupedBackground
        tableView.separatorStyle = .none
        refresh.addTarget(self, action: #selector(loadData), for: .valueChanged)

        view.addSubview(topContainer)
        view.addSubview(tableView)
        NSLayoutConstraint.activate([
            topContainer.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            topContainer.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            topContainer.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.topAnchor.constraint(equalTo: topContainer.bottomAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }

    private func updateFilterTitles() {
        filter.setTitle(L.s("admin.all"),       forSegmentAt: 0)
        filter.setTitle(L.s("admin.pending"),   forSegmentAt: 1)
        filter.setTitle(L.s("admin.confirmed"), forSegmentAt: 2)
    }

    private func updateDash() {
        totalCard.configure(title: "Всего",                  value: "\(bookings.count)")
        pendingCard.configure(title: L.s("status.pending"),  value: "\(bookings.filter { $0.status == "PENDING" }.count)")
        confirmedCard.configure(title: L.s("status.confirmed"), value: "\(bookings.filter { $0.status == "CONFIRMED" }.count)")
        rejectedCard.configure(title: L.s("status.rejected"),   value: "\(bookings.filter { $0.status == "REJECTED" }.count)")
    }

    @objc private func loadData() {
        APIClient.shared.getAdminBookings { [weak self] result in
            self?.refresh.endRefreshing()
            if case .success(let b) = result {
                self?.bookings = b
                self?.updateDash()
                self?.filterChanged()
            }
        }
    }

    @objc private func filterChanged() {
        switch filter.selectedSegmentIndex {
        case 1: filtered = bookings.filter { $0.status == "PENDING" }
        case 2: filtered = bookings.filter { $0.status == "CONFIRMED" }
        default: filtered = bookings
        }
        tableView.reloadData()
    }

    func tableView(_ tv: UITableView, numberOfRowsInSection s: Int) -> Int { max(filtered.count, 1) }

    func tableView(_ tv: UITableView, cellForRowAt ip: IndexPath) -> UITableViewCell {
        if filtered.isEmpty {
            let c = UITableViewCell()
            c.textLabel?.text = "Нет заявок"
            c.textLabel?.textColor = .secondaryLabel
            c.textLabel?.textAlignment = .center
            c.backgroundColor = .systemGroupedBackground
            return c
        }
        let c = tv.dequeueReusableCell(withIdentifier: "cell", for: ip) as! AdminBookingCell
        c.configure(with: filtered[ip.row],
            onConfirm: { [weak self] in self?.confirmBooking(self!.filtered[ip.row]) },
            onReject:  { [weak self] in self?.rejectBooking(self!.filtered[ip.row]) })
        return c
    }

    private func confirmBooking(_ b: BookingModel) {
        APIClient.shared.updateBookingStatus(id: b.id, status: "CONFIRMED") { [weak self] _ in self?.loadData() }
    }

    private func rejectBooking(_ b: BookingModel) {
        let alert = UIAlertController(title: L.s("admin.reject.reason"), message: nil, preferredStyle: .alert)
        alert.addTextField { $0.placeholder = L.s("admin.reject.hint") }
        alert.addAction(UIAlertAction(title: L.s("btn.cancel"), style: .cancel))
        alert.addAction(UIAlertAction(title: L.s("admin.reject"), style: .destructive) { [weak self] _ in
            let reason = alert.textFields?.first?.text ?? ""
            APIClient.shared.updateBookingStatus(id: b.id, status: "REJECTED", reason: reason) { _ in self?.loadData() }
        })
        present(alert, animated: true)
    }

    @objc private func langTapped() {
        let alert = UIAlertController(title: L.s("profile.lang.title"), message: nil, preferredStyle: .actionSheet)
        for (name, code) in [("Русский","ru"),("Қазақша","kk"),("English","en")] {
            let mark = L.shared.currentLang == code ? "✓ " : ""
            alert.addAction(UIAlertAction(title: "\(mark)\(name)", style: .default) { [weak self] _ in
                L.shared.currentLang = code
                self?.title = L.s("admin.title")
                self?.navigationItem.rightBarButtonItem?.title = L.s("btn.logout")
                self?.updateFilterTitles()
                self?.updateDash()
                self?.tableView.reloadData()
            })
        }
        alert.addAction(UIAlertAction(title: L.s("btn.cancel"), style: .cancel))
        if let pop = alert.popoverPresentationController { pop.barButtonItem = navigationItem.leftBarButtonItem }
        present(alert, animated: true)
    }

    @objc private func logoutTapped() {
        let a = UIAlertController(title: L.s("profile.logout.title"), message: nil, preferredStyle: .alert)
        a.addAction(UIAlertAction(title: L.s("btn.cancel"), style: .cancel))
        a.addAction(UIAlertAction(title: L.s("btn.logout"), style: .destructive) { _ in
            APIClient.shared.logout()
            UIApplication.shared.windows.first?.rootViewController =
                UINavigationController(rootViewController: LoginViewController())
        })
        present(a, animated: true)
    }
}

// MARK: - StatCard

final class StatCard: UIView {
    private let valueLbl = UILabel()
    private let titleLbl = UILabel()

    init(color: UIColor) {
        super.init(frame: .zero)
        backgroundColor = color; layer.cornerRadius = 12
        valueLbl.font = .systemFont(ofSize: 26, weight: .bold); valueLbl.textColor = .white
        titleLbl.font = .systemFont(ofSize: 12, weight: .medium)
        titleLbl.textColor = UIColor.white.withAlphaComponent(0.85); titleLbl.numberOfLines = 2
        let stack = UIStackView(arrangedSubviews: [valueLbl, titleLbl])
        stack.axis = .vertical; stack.spacing = 2
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 12),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -8),
            stack.centerYAnchor.constraint(equalTo: centerYAnchor)
        ])
    }
    required init?(coder: NSCoder) { fatalError() }
    func configure(title: String, value: String) { titleLbl.text = title; valueLbl.text = value }
}

// MARK: - AdminBookingCell

final class AdminBookingCell: UITableViewCell {
    private let nameLabel    = UILabel()
    private let timeLabel    = UILabel()
    private let purposeLabel = UILabel()
    private let commentLabel = UILabel()
    private let badge        = UILabel()
    private let confirmBtn   = UIButton(type: .system)
    private let rejectBtn    = UIButton(type: .system)
    private let btnStack     = UIStackView()
    private var onConfirm: (() -> Void)?
    private var onReject:  (() -> Void)?

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        backgroundColor = .systemBackground
        selectionStyle = .none
        layer.cornerRadius = 12; clipsToBounds = true

        nameLabel.font    = .systemFont(ofSize: 15, weight: .medium)
        timeLabel.font    = .systemFont(ofSize: 13); timeLabel.textColor    = .secondaryLabel
        purposeLabel.font = .systemFont(ofSize: 13); purposeLabel.textColor = .secondaryLabel
        commentLabel.font = .systemFont(ofSize: 12); commentLabel.textColor = .secondaryLabel
        commentLabel.numberOfLines = 2

        badge.font = .systemFont(ofSize: 11, weight: .medium)
        badge.layer.cornerRadius = 6; badge.clipsToBounds = true; badge.textAlignment = .center

        confirmBtn.setTitle(L.s("admin.confirm"), for: .normal)
        confirmBtn.setTitleColor(.white, for: .normal)
        confirmBtn.titleLabel?.font = .systemFont(ofSize: 13, weight: .medium)
        confirmBtn.backgroundColor = .archiveBlue; confirmBtn.layer.cornerRadius = 8
        confirmBtn.heightAnchor.constraint(equalToConstant: 36).isActive = true

        rejectBtn.setTitle(L.s("admin.reject"), for: .normal)
        rejectBtn.setTitleColor(UIColor(hex: "#791F1F"), for: .normal)
        rejectBtn.titleLabel?.font = .systemFont(ofSize: 13, weight: .medium)
        rejectBtn.backgroundColor = UIColor(hex: "#FCEBEB"); rejectBtn.layer.cornerRadius = 8
        rejectBtn.heightAnchor.constraint(equalToConstant: 36).isActive = true

        btnStack.axis = .horizontal; btnStack.spacing = 8; btnStack.distribution = .fillEqually
        btnStack.addArrangedSubview(confirmBtn); btnStack.addArrangedSubview(rejectBtn)

        let topRow = UIStackView(arrangedSubviews: [nameLabel, badge])
        topRow.axis = .horizontal; topRow.alignment = .center; topRow.distribution = .equalSpacing

        let stack = UIStackView(arrangedSubviews: [topRow, timeLabel, purposeLabel, commentLabel, btnStack])
        stack.axis = .vertical; stack.spacing = 4
        stack.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 12),
            stack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            stack.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -12)
        ])
        confirmBtn.addTarget(self, action: #selector(confirmTapped), for: .touchUpInside)
        rejectBtn.addTarget(self, action: #selector(rejectTapped), for: .touchUpInside)
    }
    required init?(coder: NSCoder) { fatalError() }

    func configure(with b: BookingModel, onConfirm: @escaping () -> Void, onReject: @escaping () -> Void) {
        self.onConfirm = onConfirm; self.onReject = onReject
        nameLabel.text = b.fullName

        let hallT: String
        switch b.hall {
        case "Читальный зал 1": hallT = L.s("hall.1")
        case "Читальный зал 2": hallT = L.s("hall.2")
        default: hallT = b.hall
        }
        timeLabel.text = "\(hallT) · \(b.timeSlot) · \(b.visitDate)"

        let purposeT: String
        switch b.purpose {
        case "RESEARCH":  purposeT = L.s("purpose.research")
        case "REFERENCE": purposeT = L.s("purpose.reference")
        case "OTHER":     purposeT = L.s("purpose.other")
        default:          purposeT = b.purposeDisplay
        }
        purposeLabel.text = purposeT + (b.fund.isEmpty ? "" : " · \(b.fund)")

        commentLabel.text = b.comment
        commentLabel.isHidden = b.comment.isEmpty

        let statusT: String
        switch b.status {
        case "PENDING":   statusT = L.s("status.pending")
        case "CONFIRMED": statusT = L.s("status.confirmed")
        case "REJECTED":  statusT = L.s("status.rejected")
        case "CANCELLED": statusT = L.s("status.cancelled")
        default:          statusT = b.statusDisplay
        }
        badge.text = "  \(statusT)  "
        let st = b.bookingStatus
        badge.backgroundColor = st.color; badge.textColor = st.textColor

        confirmBtn.setTitle(L.s("admin.confirm"), for: .normal)
        rejectBtn.setTitle(L.s("admin.reject"), for: .normal)
        // Кнопки только для PENDING
        btnStack.isHidden = b.status != "PENDING"
    }

    @objc private func confirmTapped() { onConfirm?() }
    @objc private func rejectTapped()  { onReject?() }
}
