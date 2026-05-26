import UIKit

enum BookingsMode { case active, history }

final class BookingsViewController: UIViewController, UITableViewDataSource, UITableViewDelegate {
    var mode: BookingsMode = .active
    private let tableView = UITableView(frame: .zero, style: .insetGrouped)
    private var bookings: [BookingModel] = []
    private let refresh = UIRefreshControl()

    override func viewDidLoad() {
        super.viewDidLoad()
        title = mode == .active ? L.s("bookings.title") : L.s("bookings.history")
        view.backgroundColor = .systemGroupedBackground
        tableView.translatesAutoresizingMaskIntoConstraints = false
        tableView.dataSource = self; tableView.delegate = self
        tableView.register(BookingCell.self, forCellReuseIdentifier: "cell")
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 120
        tableView.refreshControl = refresh
        refresh.addTarget(self, action: #selector(loadData), for: .valueChanged)
        view.addSubview(tableView); tableView.pinToEdges(of: view)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        title = mode == .active ? L.s("bookings.title") : L.s("bookings.history")
        loadData()
    }

    @objc private func loadData() {
        APIClient.shared.getMyBookings { [weak self] result in
            self?.refresh.endRefreshing()
            if case .success(let b) = result {
                let fmt = DateFormatter(); fmt.dateFormat = "yyyy-MM-dd"
                let today = Date()
                if self?.mode == .active {
                    // Активные — ожидающие + подтверждённые с будущей датой
                    self?.bookings = b.filter { booking in
                        if booking.status == "PENDING" { return true }
                        if booking.status == "CONFIRMED" {
                            if let d = fmt.date(from: booking.visitDate) { return d >= today }
                        }
                        return false
                    }
                } else {
                    // История — отказанные, отменённые + подтверждённые с прошедшей датой
                    self?.bookings = b.filter { booking in
                        if booking.status == "REJECTED" || booking.status == "CANCELLED" { return true }
                        if booking.status == "CONFIRMED" {
                            if let d = fmt.date(from: booking.visitDate) { return d < today }
                        }
                        return false
                    }
                }
                self?.tableView.reloadData()
            }
        }
    }

    func tableView(_ tv: UITableView, numberOfRowsInSection s: Int) -> Int { max(bookings.count, 1) }
    func tableView(_ tv: UITableView, titleForHeaderInSection s: Int) -> String? {
        mode == .active ? "Активные заявки" : "История посещений"
    }

    func tableView(_ tv: UITableView, cellForRowAt ip: IndexPath) -> UITableViewCell {
        if bookings.isEmpty {
            let c = UITableViewCell()
            c.textLabel?.text = mode == .active ? "Нет активных заявок" : "Нет посещений"
            c.textLabel?.textColor = .secondaryLabel
            c.textLabel?.numberOfLines = 0
            c.textLabel?.textAlignment = .center
            return c
        }
        let c = tv.dequeueReusableCell(withIdentifier: "cell", for: ip) as! BookingCell
        let booking = bookings[ip.row]
        c.configure(with: booking,
            onCancel: { [weak self] in self?.confirmCancel(booking: booking) },
            onEdit:   { [weak self] in self?.openEdit(booking: booking) }
        )
        return c
    }

    private func confirmCancel(booking: BookingModel) {
        let alert = UIAlertController(title: L.s("booking.cancel.confirm"), message: L.s("booking.cancel.confirm.msg"), preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: L.s("btn.cancel"), style: .cancel))
        alert.addAction(UIAlertAction(title: L.s("bookings.cancel"), style: .destructive) { [weak self] _ in
            APIClient.shared.cancelBooking(id: booking.id) { _ in self?.loadData() }
        })
        present(alert, animated: true)
    }

    private func openEdit(booking: BookingModel) {
        let vc = BookingFormViewController()
        vc.editingBooking = booking
        navigationController?.pushViewController(vc, animated: true)
    }
}

// MARK: - BookingCell

final class BookingCell: UITableViewCell {
    private let hallLabel    = UILabel()
    private let dateLabel    = UILabel()
    private let purposeLabel = UILabel()
    private let commentLabel = UILabel()
    private let badge        = UILabel()
    private let rejectLabel  = UILabel()
    private let editBtn      = UIButton(type: .system)
    private let cancelBtn    = UIButton(type: .system)
    private let btnStack     = UIStackView()
    private var onCancel: (() -> Void)?
    private var onEdit:   (() -> Void)?

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        selectionStyle = .none
        hallLabel.font    = .systemFont(ofSize: 15, weight: .medium)
        dateLabel.font    = .systemFont(ofSize: 13); dateLabel.textColor    = .secondaryLabel
        purposeLabel.font = .systemFont(ofSize: 13); purposeLabel.textColor = .secondaryLabel
        commentLabel.font = .systemFont(ofSize: 12); commentLabel.textColor = .secondaryLabel
        commentLabel.numberOfLines = 2
        badge.font = .systemFont(ofSize: 11, weight: .medium)
        badge.layer.cornerRadius = 6; badge.clipsToBounds = true; badge.textAlignment = .center
        rejectLabel.font = .systemFont(ofSize: 12); rejectLabel.textColor = UIColor(hex: "#791F1F")
        rejectLabel.numberOfLines = 0; rejectLabel.isHidden = true

        editBtn.setTitle(L.s("bookings.edit"), for: .normal)
        editBtn.setTitleColor(.archiveBlue, for: .normal)
        editBtn.titleLabel?.font = .systemFont(ofSize: 13, weight: .medium)
        editBtn.backgroundColor = .archiveLightBlue
        editBtn.layer.cornerRadius = 8
        editBtn.heightAnchor.constraint(equalToConstant: 34).isActive = true

        cancelBtn.setTitle(L.s("bookings.cancel"), for: .normal)
        cancelBtn.setTitleColor(UIColor(hex: "#791F1F"), for: .normal)
        cancelBtn.titleLabel?.font = .systemFont(ofSize: 13, weight: .medium)
        cancelBtn.backgroundColor = UIColor(hex: "#FCEBEB")
        cancelBtn.layer.cornerRadius = 8
        cancelBtn.heightAnchor.constraint(equalToConstant: 34).isActive = true

        btnStack.axis = .horizontal; btnStack.spacing = 8; btnStack.distribution = .fillEqually
        btnStack.addArrangedSubview(editBtn); btnStack.addArrangedSubview(cancelBtn)

        let topRow = UIStackView(arrangedSubviews: [hallLabel, badge])
        topRow.axis = .horizontal; topRow.alignment = .center; topRow.distribution = .equalSpacing

        let stack = UIStackView(arrangedSubviews: [topRow, dateLabel, purposeLabel, commentLabel, rejectLabel, btnStack])
        stack.axis = .vertical; stack.spacing = 4
        stack.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 12),
            stack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            stack.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -12)
        ])
        editBtn.addTarget(self, action: #selector(editTapped), for: .touchUpInside)
        cancelBtn.addTarget(self, action: #selector(cancelTapped), for: .touchUpInside)
    }
    required init?(coder: NSCoder) { fatalError() }

    func configure(with b: BookingModel, onCancel: @escaping () -> Void, onEdit: @escaping () -> Void) {
        self.onCancel = onCancel; self.onEdit = onEdit

        let hallTranslated: String
        switch b.hall {
        case "Читальный зал 1": hallTranslated = L.s("hall.1")
        case "Читальный зал 2": hallTranslated = L.s("hall.2")
        default: hallTranslated = b.hall
        }
        hallLabel.text = hallTranslated

        let dateFmt = DateFormatter(); dateFmt.dateFormat = "yyyy-MM-dd"
        if let date = dateFmt.date(from: b.visitDate) {
            let displayFmt = DateFormatter()
            displayFmt.locale = Locale(identifier: L.shared.currentLang == "en" ? "en_US" : L.shared.currentLang == "kk" ? "kk_KZ" : "ru_RU")
            displayFmt.dateFormat = "d MMMM yyyy"
            dateLabel.text = "\(displayFmt.string(from: date)) · \(b.timeSlot)"
        } else {
            dateLabel.text = "\(b.visitDate) · \(b.timeSlot)"
        }

        let purposeTranslated: String
        switch b.purpose {
        case "RESEARCH":  purposeTranslated = L.s("purpose.research")
        case "REFERENCE": purposeTranslated = L.s("purpose.reference")
        case "OTHER":     purposeTranslated = L.s("purpose.other")
        default:          purposeTranslated = b.purposeDisplay
        }
        purposeLabel.text = purposeTranslated + (b.fund.isEmpty ? "" : " · \(b.fund)")

        if !b.comment.isEmpty {
            commentLabel.text = b.comment; commentLabel.isHidden = false
        } else { commentLabel.isHidden = true }

        let statusTranslated: String
        switch b.status {
        case "PENDING":   statusTranslated = L.s("status.pending")
        case "CONFIRMED": statusTranslated = L.s("status.confirmed")
        case "REJECTED":  statusTranslated = L.s("status.rejected")
        case "CANCELLED": statusTranslated = L.s("status.cancelled")
        default:          statusTranslated = b.statusDisplay
        }
        badge.text = "  \(statusTranslated)  "
        let st = b.bookingStatus
        badge.backgroundColor = st.color; badge.textColor = st.textColor

        if b.status == "REJECTED" && !b.rejectionReason.isEmpty {
            let reason = L.s("bookings.reason")
            rejectLabel.text = "\(reason) \(b.rejectionReason)"
            rejectLabel.isHidden = false
        } else { rejectLabel.isHidden = true }

        btnStack.isHidden = b.status != "PENDING"
        editBtn.setTitle(L.s("bookings.edit"), for: .normal)
        cancelBtn.setTitle(L.s("bookings.cancel"), for: .normal)
    }

    @objc private func editTapped()   { onEdit?() }
    @objc private func cancelTapped() { onCancel?() }
}
