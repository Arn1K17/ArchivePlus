import UIKit

final class BookingFormViewController: UIViewController {

    var editingBooking: BookingModel?

    private let scroll  = UIScrollView()
    private let content = UIView()

    private lazy var fullNameField  = APTextField(label: L.s("booking.fullname"), placeholder: "")
    private lazy var fundField      = APTextField(label: L.s("booking.fund"), placeholder: L.s("booking.fund.hint"))
    private lazy var commentField   = APTextField(label: L.s("booking.comment"), placeholder: L.s("booking.comment.hint"), isMultiline: true)
    private lazy var purposeField   = APTextField(label: L.s("booking.purpose"), placeholder: L.s("booking.purpose.hint"))
    private lazy var hallField      = APTextField(label: L.s("booking.hall"), placeholder: "")
    private lazy var otherField     = APTextField(label: "Уточните цель обращения *", placeholder: "Опишите вашу цель подробнее...")
    private let datePicker          = UIDatePicker()
    private let dateLabel: UILabel  = {
        let l = UILabel(); l.font = .systemFont(ofSize: 12, weight: .medium); l.textColor = .secondaryLabel; return l
    }()
    private lazy var submitBtn      = APButton(title: L.s("booking.submit"))

    private let slotLabel: UILabel = {
        let l = UILabel(); l.font = .systemFont(ofSize: 12, weight: .medium); l.textColor = .secondaryLabel; return l
    }()
    private let noSlotsLabel: UILabel = {
        let l = UILabel(); l.font = .systemFont(ofSize: 13); l.textColor = .secondaryLabel; l.isHidden = true; return l
    }()
    private let loadingIndicator = UIActivityIndicatorView(style: .medium)
    private let errorLabel: UILabel = {
        let l = UILabel(); l.font = .systemFont(ofSize: 13); l.textColor = .systemRed
        l.numberOfLines = 0; l.isHidden = true; return l
    }()

    private let slotsContainer = UIView()
    private var slotsHeightConstraint: NSLayoutConstraint!
    private var otherFieldHeightConstraint: NSLayoutConstraint!

    private var selectedSlot: String?
    private var selectedPurpose = "RESEARCH"
    private var selectedHall    = "Читальный зал 1" // ключ для API, не перевод
    private var purposes: [(String, String)] {
        [(("RESEARCH", L.s("purpose.research"))),
         (("REFERENCE", L.s("purpose.reference"))),
         (("OTHER",     L.s("purpose.other")))]
    }
    private var halls: [String] {
        [L.s("hall.1"), L.s("hall.2")]
    }
    private var hallKeys = ["Читальный зал 1", "Читальный зал 2"]
    private var slots: [SlotModel] = []
    private var slotButtons: [UIButton] = []

    // Казахстанские праздники
    private let kazakhHolidays: Set<String> = {
        var days = Set<String>()
        let cal = Calendar.current
        let year = cal.component(.year, from: Date())
        let fmt = DateFormatter(); fmt.dateFormat = "yyyy-MM-dd"
        let fixed: [(Int,Int)] = [
            (1,1),(1,2),(3,8),(3,21),(3,22),(3,23),
            (5,1),(5,7),(5,9),(7,6),(8,30),(10,25),(12,16),(12,17)
        ]
        for y in [year, year+1] {
            for (m,d) in fixed {
                if let date = cal.date(from: DateComponents(year:y, month:m, day:d)) {
                    days.insert(fmt.string(from: date))
                }
            }
            for month in 1...12 {
                var comps = DateComponents(year: y, month: month)
                comps.weekday = 6; comps.weekdayOrdinal = -1
                if let date = cal.date(from: comps) { days.insert(fmt.string(from: date)) }
            }
        }
        return days
    }()

    // MARK: - Lifecycle

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        updateAllTexts()
    }

    private func updateAllTexts() {
        title = editingBooking != nil ? L.s("booking.edit.title") : L.s("booking.title")
        slotLabel.text    = L.s("booking.time")
        noSlotsLabel.text = L.s("booking.no.slots")
        submitBtn.setTitle(L.s("booking.submit"), for: .normal)
        // Обновляем лейблы полей
        fullNameField.updateLabel(L.s("booking.fullname"))
        purposeField.updateLabel(L.s("booking.purpose"))
        hallField.updateLabel(L.s("booking.hall"))
        fundField.updateLabel(L.s("booking.fund"))
        commentField.updateLabel(L.s("booking.comment"))
        dateLabel.text = L.s("booking.date")
        // Обновляем плейсхолдеры
        fundField.updatePlaceholder(L.s("booking.fund.hint"))
        commentField.updatePlaceholder(L.s("booking.comment.hint"))
        // Обновляем значения пикеров
        if purposeField.text == nil || purposeField.text?.isEmpty == true {
            purposeField.textField.text = L.s("purpose.research")
        } else {
            // Перепереводим текущее значение
            purposeField.textField.text = L.s("purpose.\(selectedPurpose.lowercased())")
        }
        let hallIdx = hallKeys.firstIndex(of: selectedHall) ?? 0
        hallField.textField.text = halls[hallIdx]
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = editingBooking != nil ? L.s("booking.edit.title") : L.s("booking.title")
        view.backgroundColor = .systemBackground
        slotLabel.text = L.s("booking.time")
        noSlotsLabel.text = L.s("booking.no.slots")
        setupUI(); prefill(); setupPickers(); setupKeyboard()
        let tap = UITapGestureRecognizer(target: view, action: #selector(UIView.endEditing))
        view.addGestureRecognizer(tap)
        loadSlots()
    }

    private func prefill() {
        if let b = editingBooking {
            fullNameField.textField.text = b.fullName
            commentField.textField.text  = b.comment
            fundField.textField.text     = b.fund
            let idx = purposes.firstIndex(where: { $0.0 == b.purpose }) ?? 0
            selectedPurpose = purposes[idx].0
            purposeField.textField.text = purposes[idx].1
            hallField.textField.text    = b.hall
            selectedHall = b.hall
            updateOtherField(visible: selectedPurpose == "OTHER")
            // Восстанавливаем выбранный слот
            selectedSlot = b.timeSlot
        } else {
            if let u = APIClient.shared.currentUser { fullNameField.textField.text = u.fullName }
            purposeField.textField.text = purposes[0].1
            hallField.textField.text    = L.s(selectedHall == "Читальный зал 1" ? "hall.1" : "hall.2")
            otherField.isHidden = true
            otherFieldHeightConstraint?.constant = 0
        }
    }

    // MARK: - UI Setup

    private func setupUI() {
        scroll.translatesAutoresizingMaskIntoConstraints = false
        content.translatesAutoresizingMaskIntoConstraints = false
        slotsContainer.translatesAutoresizingMaskIntoConstraints = false
        otherField.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scroll); scroll.addSubview(content)
        scroll.pinToEdges(of: view)
        NSLayoutConstraint.activate([
            content.topAnchor.constraint(equalTo: scroll.topAnchor),
            content.leadingAnchor.constraint(equalTo: scroll.leadingAnchor),
            content.trailingAnchor.constraint(equalTo: scroll.trailingAnchor),
            content.bottomAnchor.constraint(equalTo: scroll.bottomAnchor),
            content.widthAnchor.constraint(equalTo: scroll.widthAnchor)
        ])

        dateLabel.text = L.s("booking.date")

        datePicker.datePickerMode = .date
        datePicker.minimumDate = Calendar.current.date(byAdding: .day, value: 1, to: Date())
        datePicker.preferredDatePickerStyle = .compact
        datePicker.locale = Locale(identifier: "ru_RU")
        datePicker.tintColor = .archiveBlue
        datePicker.translatesAutoresizingMaskIntoConstraints = false
        datePicker.addTarget(self, action: #selector(dateChanged), for: .valueChanged)

        let dateRow = UIStackView(arrangedSubviews: [dateLabel, UIView(), datePicker])
        dateRow.axis = .horizontal; dateRow.alignment = .center

        loadingIndicator.hidesWhenStopped = true
        let slotHeaderRow = UIStackView(arrangedSubviews: [slotLabel, loadingIndicator])
        slotHeaderRow.axis = .horizontal; slotHeaderRow.spacing = 8; slotHeaderRow.alignment = .center

        slotsHeightConstraint = slotsContainer.heightAnchor.constraint(equalToConstant: 44)
        slotsHeightConstraint.isActive = true

        // otherField изначально скрыт
        otherField.isHidden = true
        otherFieldHeightConstraint = otherField.heightAnchor.constraint(equalToConstant: 0)
        otherFieldHeightConstraint.isActive = true

        let stack = UIStackView(arrangedSubviews: [
            fullNameField, purposeField, otherField, hallField, fundField,
            dateRow, slotHeaderRow, slotsContainer, noSlotsLabel,
            commentField, errorLabel, submitBtn
        ])
        stack.axis = .vertical; stack.spacing = 14
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.setCustomSpacing(4, after: slotHeaderRow)
        stack.setCustomSpacing(6, after: slotsContainer)
        stack.setCustomSpacing(20, after: commentField)
        content.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: content.topAnchor, constant: 20),
            stack.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -20),
            stack.bottomAnchor.constraint(equalTo: content.bottomAnchor, constant: -30)
        ])
        submitBtn.addTarget(self, action: #selector(submitTapped), for: .touchUpInside)
    }

    private func updateOtherField(visible: Bool) {
        UIView.animate(withDuration: 0.25) {
            self.otherField.isHidden = !visible
            self.otherFieldHeightConstraint.constant = visible ? 70 : 0
            self.view.layoutIfNeeded()
        }
    }

    // MARK: - Pickers

    private func setupPickers() {
        let pv1 = UIPickerView(); pv1.delegate = self; pv1.dataSource = self; pv1.tag = 0
        let pv2 = UIPickerView(); pv2.delegate = self; pv2.dataSource = self; pv2.tag = 1
        let toolbar = UIToolbar(); toolbar.sizeToFit()
        let done = UIBarButtonItem(title: L.s("btn.done"), style: .done, target: self, action: #selector(donePicker))
        done.tintColor = .archiveBlue
        toolbar.items = [UIBarButtonItem(barButtonSystemItem: .flexibleSpace, target: nil, action: nil), done]
        purposeField.textField.inputView = pv1; purposeField.textField.inputAccessoryView = toolbar
        hallField.textField.inputView = pv2; hallField.textField.inputAccessoryView = toolbar
    }

    // MARK: - Slots

    private func loadSlots() {
        loadingIndicator.startAnimating()
        slotLabel.text = L.s("booking.loading")
        noSlotsLabel.isHidden = true
        clearSlotButtons()

        let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"
        let dateStr = f.string(from: datePicker.date)

        if kazakhHolidays.contains(dateStr) {
            loadingIndicator.stopAnimating()
            slotLabel.text = L.s("booking.time")
            let holidayText = L.s("holiday")
            noSlotsLabel.text = "🎌 \(holidayText) — выберите другой день"
            noSlotsLabel.isHidden = false
            slotsHeightConstraint.constant = 0
            return
        }

        APIClient.shared.getSlots(date: dateStr) { [weak self] result in
            guard let self = self else { return }
            self.loadingIndicator.stopAnimating()
            self.slotLabel.text = L.s("booking.time")
            switch result {
            case .success(let all):
                let forHall = all.filter { $0.hall == self.selectedHall }
                if forHall.isEmpty { self.showDefaultSlots() } else { self.buildSlotButtons(forHall) }
            case .failure:
                self.showDefaultSlots()
            }
        }
    }

    private func showDefaultSlots() {
        noSlotsLabel.isHidden = true
        let defaults = ["09:00","10:00","11:00","13:00","14:00","15:00"]
        slots = defaults.map { SlotModel(id: 0, date: "", timeSlot: $0, hall: selectedHall, availableCount: 5, isBlocked: false) }
        buildSlotButtons(slots)
    }

    private func buildSlotButtons(_ list: [SlotModel]) {
        clearSlotButtons(); slots = list
        let btnW: CGFloat = 82; let btnH: CGFloat = 40; let gap: CGFloat = 8
        let maxW = UIScreen.main.bounds.width - 40
        var x: CGFloat = 0; var y: CGFloat = 0
        for (i, slot) in list.enumerated() {
            if x + btnW > maxW { x = 0; y += btnH + gap }
            let isAvailable = !slot.isBlocked && slot.availableCount > 0
            let btn = UIButton(type: .system)
            if isAvailable {
                btn.setTitle(slot.timeSlot, for: .normal)
                btn.setTitleColor(.archiveBlue, for: .normal)
                btn.backgroundColor = .archiveLightBlue
                btn.layer.borderColor = UIColor.archiveBlue.withAlphaComponent(0.3).cgColor
                btn.isEnabled = true
            } else {
                // Недоступный слот — серый с текстом "занято"
                let title = slot.timeSlot + "\n" + (slot.isBlocked ? "закрыто" : "занято")
                let attrStr = NSMutableAttributedString(string: slot.timeSlot,
                    attributes: [.font: UIFont.systemFont(ofSize: 13, weight: .medium),
                                 .foregroundColor: UIColor.tertiaryLabel])
                let subStr = NSAttributedString(string: "\n" + (slot.isBlocked ? "закрыто" : "занято"),
                    attributes: [.font: UIFont.systemFont(ofSize: 9),
                                 .foregroundColor: UIColor.tertiaryLabel])
                attrStr.append(subStr)
                btn.setAttributedTitle(attrStr, for: .normal)
                btn.backgroundColor = UIColor.systemGray6
                btn.layer.borderColor = UIColor.separator.cgColor
                btn.isEnabled = false
                btn.titleLabel?.numberOfLines = 2
                btn.titleLabel?.textAlignment = .center
            }
            btn.layer.cornerRadius = 8
            btn.layer.borderWidth = 0.5
            btn.frame = CGRect(x: x, y: y, width: btnW, height: btnH)
            btn.tag = i
            // Если редактируем и это тот же слот — выделяем
            if let editing = editingBooking, editing.timeSlot == slot.timeSlot && isAvailable {
                btn.backgroundColor = .archiveBlue
                btn.setTitleColor(.white, for: .normal)
                selectedSlot = slot.timeSlot
            }
            if isAvailable {
                btn.addTarget(self, action: #selector(slotTapped(_:)), for: .touchUpInside)
            }
            slotsContainer.addSubview(btn); slotButtons.append(btn)
            x += btnW + gap
        }
        slotsHeightConstraint.constant = y + btnH
        UIView.animate(withDuration: 0.2) { self.view.layoutIfNeeded() }
    }

    private func clearSlotButtons() {
        slotButtons.forEach { $0.removeFromSuperview() }
        slotButtons.removeAll(); selectedSlot = nil
        slotsHeightConstraint?.constant = 44
    }

    // MARK: - Actions

    @objc private func slotTapped(_ sender: UIButton) {
        slotButtons.forEach { $0.backgroundColor = .archiveLightBlue; $0.setTitleColor(.archiveBlue, for: .normal) }
        sender.backgroundColor = .archiveBlue; sender.setTitleColor(.white, for: .normal)
        selectedSlot = slots[sender.tag].timeSlot
        errorLabel.isHidden = true
    }

    @objc private func dateChanged() { loadSlots() }
    @objc private func donePicker()  { view.endEditing(true) }

    @objc private func submitTapped() {
        view.endEditing(true)

        // Валидация цели
        guard !selectedPurpose.isEmpty else {
            showError(L.s("booking.fill.purpose")); return
        }

        // Если "Иное" — нужно уточнение
        var finalComment = commentField.text ?? ""
        if selectedPurpose == "OTHER" {
            guard let otherText = otherField.text, !otherText.trimmingCharacters(in: .whitespaces).isEmpty else {
                showError("Пожалуйста, уточните цель обращения")
                otherField.shake(); return
            }
            // Добавляем уточнение к комментарию
            finalComment = otherText + (finalComment.isEmpty ? "" : "\n\(finalComment)")
        }

        guard !finalComment.trimmingCharacters(in: .whitespaces).isEmpty else {
            showError(L.s("booking.fill.comment")); commentField.shake(); return
        }
        guard let slot = selectedSlot else {
            showError(L.s("booking.select.time")); return
        }

        errorLabel.isHidden = true; submitBtn.setLoading(true)
        let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"

        if let existing = editingBooking {
            // Обновляем через PATCH — не отменяем!
            updateBooking(id: existing.id, slot: slot, comment: finalComment, dateFormatter: f)
        } else {
            createBooking(slot: slot, comment: finalComment, dateFormatter: f)
        }
    }

    private func updateBooking(id: Int, slot: String, comment: String, dateFormatter: DateFormatter) {
        APIClient.shared.updateBooking(
            id: id,
            fullName: fullNameField.text ?? "",
            purpose: selectedPurpose,
            fund: fundField.text ?? "",
            visitDate: dateFormatter.string(from: datePicker.date),
            timeSlot: slot, hall: selectedHall,
            comment: comment
        ) { [weak self] (result: Result<BookingModel, Error>) in
            self?.submitBtn.setLoading(false)
            switch result {
            case .success:
                self?.showAlert(title: "Заявка обновлена!", message: "Изменения сохранены.") {
                    self?.navigationController?.popViewController(animated: true)
                }
            case .failure(let err):
                self?.showError(err.localizedDescription)
            }
        }
    }

    private func createBooking(slot: String, comment: String, dateFormatter: DateFormatter) {
        APIClient.shared.createBooking(
            fullName: fullNameField.text ?? APIClient.shared.currentUser?.fullName ?? "",
            purpose: selectedPurpose, fund: fundField.text ?? "",
            visitDate: dateFormatter.string(from: datePicker.date),
            timeSlot: slot, hall: selectedHall, comment: comment
        ) { [weak self] result in
            self?.submitBtn.setLoading(false)
            switch result {
            case .success:
                self?.showAlert(title: L.s("booking.sent.title"), message: L.s("booking.sent.msg")) {
                    self?.navigationController?.popViewController(animated: true)
                }
            case .failure(let err):
                self?.showError(err.localizedDescription)
            }
        }
    }

    private func showError(_ msg: String) {
        errorLabel.text = msg; errorLabel.isHidden = false
        scroll.setContentOffset(.zero, animated: true)
    }

    private func setupKeyboard() {
        NotificationCenter.default.addObserver(self, selector: #selector(kbShow), name: UIResponder.keyboardWillShowNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(kbHide), name: UIResponder.keyboardWillHideNotification, object: nil)
    }
    @objc private func kbShow(_ n: Notification) {
        if let f = n.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect { scroll.contentInset.bottom = f.height + 20 }
    }
    @objc private func kbHide(_ n: Notification) { scroll.contentInset.bottom = 0 }
}

// MARK: - Picker

extension BookingFormViewController: UIPickerViewDelegate, UIPickerViewDataSource {
    func numberOfComponents(in p: UIPickerView) -> Int { 1 }
    func pickerView(_ p: UIPickerView, numberOfRowsInComponent c: Int) -> Int { p.tag == 1 ? halls.count : purposes.count }
    func pickerView(_ p: UIPickerView, titleForRow row: Int, forComponent c: Int) -> String? { p.tag == 1 ? halls[row] : purposes[row].1 }
    func pickerView(_ p: UIPickerView, didSelectRow row: Int, inComponent c: Int) {
        if p.tag == 1 {
            selectedHall = hallKeys[row]; hallField.textField.text = halls[row]; loadSlots()
        } else {
            selectedPurpose = purposes[row].0
            purposeField.textField.text = purposes[row].1
            updateOtherField(visible: selectedPurpose == "OTHER")
        }
    }
}
