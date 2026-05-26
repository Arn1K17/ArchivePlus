import UIKit

final class APTextField: UIView {
    var text: String? {
        if isMultiline {
            // Возвращаем nil если показывается placeholder
            guard textView.textColor != .placeholderText,
                  !textView.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
            return textView.text
        }
        return textField.text
    }
    var onTextChanged: ((String) -> Void)?
    let textField = UITextField()
    let textView  = UITextView()
    private let label     = UILabel()
    private let container = UIView()
    private var eyeBtn: UIButton?
    private let isMultiline: Bool

    init(label labelText: String, placeholder: String = "",
         keyboard: UIKeyboardType = .default, isSecure: Bool = false,
         isMultiline: Bool = false) {
        self.isMultiline = isMultiline
        super.init(frame: .zero)
        label.text = labelText
        label.font = .systemFont(ofSize: 12, weight: .medium)
        label.textColor = .secondaryLabel
        container.backgroundColor = .secondarySystemBackground
        container.layer.cornerRadius = 10
        container.layer.borderWidth = 0.5
        container.layer.borderColor = UIColor.separator.cgColor

        if isMultiline {
            textView.font = .systemFont(ofSize: 16)
            textView.backgroundColor = .clear
            textView.isScrollEnabled = false
            textView.textContainerInset = UIEdgeInsets(top: 12, left: 10, bottom: 12, right: 10)
            textView.delegate = self
            // Placeholder via text color trick
            textView.text = placeholder
            textView.textColor = .placeholderText
            container.addSubview(textView)
            textView.translatesAutoresizingMaskIntoConstraints = false
            NSLayoutConstraint.activate([
                textView.topAnchor.constraint(equalTo: container.topAnchor),
                textView.leadingAnchor.constraint(equalTo: container.leadingAnchor),
                textView.trailingAnchor.constraint(equalTo: container.trailingAnchor),
                textView.bottomAnchor.constraint(equalTo: container.bottomAnchor),
                textView.heightAnchor.constraint(greaterThanOrEqualToConstant: 100)
            ])
        } else {
            textField.placeholder = placeholder
            textField.font = .systemFont(ofSize: 16)
            textField.keyboardType = keyboard
            textField.isSecureTextEntry = isSecure
            textField.autocapitalizationType = (keyboard == .emailAddress || isSecure) ? .none : .words
            textField.autocorrectionType = .no
            textField.delegate = self
            textField.addTarget(self, action: #selector(changed), for: .editingChanged)
            container.addSubview(textField)
            textField.translatesAutoresizingMaskIntoConstraints = false
            NSLayoutConstraint.activate([
                textField.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 14),
                textField.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: isSecure ? -46 : -14),
                textField.centerYAnchor.constraint(equalTo: container.centerYAnchor),
                container.heightAnchor.constraint(equalToConstant: 50)
            ])
            if isSecure { addEyeButton() }
        }

        addSubviews(label, container)
        [label, container].forEach { $0.translatesAutoresizingMaskIntoConstraints = false }
        NSLayoutConstraint.activate([
            label.topAnchor.constraint(equalTo: topAnchor),
            label.leadingAnchor.constraint(equalTo: leadingAnchor),
            label.trailingAnchor.constraint(equalTo: trailingAnchor),
            container.topAnchor.constraint(equalTo: label.bottomAnchor, constant: 6),
            container.leadingAnchor.constraint(equalTo: leadingAnchor),
            container.trailingAnchor.constraint(equalTo: trailingAnchor),
            container.bottomAnchor.constraint(equalTo: bottomAnchor),
        ])
    }
    required init?(coder: NSCoder) { fatalError() }

    private func addEyeButton() {
        let btn = UIButton(type: .system)
        btn.setImage(UIImage(systemName: "eye"), for: .normal)
        btn.tintColor = .tertiaryLabel
        btn.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(btn)
        NSLayoutConstraint.activate([
            btn.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -14),
            btn.centerYAnchor.constraint(equalTo: container.centerYAnchor),
            btn.widthAnchor.constraint(equalToConstant: 24),
            btn.heightAnchor.constraint(equalToConstant: 24)
        ])
        btn.addTarget(self, action: #selector(toggleEye), for: .touchUpInside)
        eyeBtn = btn
    }

    @objc private func toggleEye() {
        textField.isSecureTextEntry.toggle()
        eyeBtn?.setImage(UIImage(systemName: textField.isSecureTextEntry ? "eye" : "eye.slash"), for: .normal)
    }
    @objc private func changed() { onTextChanged?(textField.text ?? "") }

    func shake() {
        let a = CAKeyframeAnimation(keyPath: "transform.translation.x")
        a.values = [-8,8,-6,6,-3,3,0]; a.duration = 0.4
        container.layer.add(a, forKey: nil)
    }

    func updateLabel(_ text: String) {
        label.text = text
    }

    func updatePlaceholder(_ placeholder: String) {
        if isMultiline {
            if textView.textColor == .placeholderText {
                textView.text = placeholder
            }
        } else {
            textField.placeholder = placeholder
        }
    }

    private func highlight(_ on: Bool) {
        UIView.animate(withDuration: 0.2) {
            self.container.layer.borderColor = on ? UIColor.archiveBlue.cgColor : UIColor.separator.cgColor
            self.container.layer.borderWidth = on ? 1.5 : 0.5
        }
    }
}

extension APTextField: UITextFieldDelegate {
    func textFieldDidBeginEditing(_ t: UITextField) { highlight(true) }
    func textFieldDidEndEditing(_ t: UITextField)   { highlight(false) }
}

extension APTextField: UITextViewDelegate {
    func textViewDidBeginEditing(_ t: UITextView) {
        highlight(true)
        if t.textColor == .placeholderText { t.text = nil; t.textColor = .label }
    }
    func textViewDidEndEditing(_ t: UITextView) {
        highlight(false)
        if t.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            t.text = (label.text ?? "").replacingOccurrences(of: " *", with: "")
            t.textColor = .placeholderText
        }
    }
    func textViewDidChange(_ t: UITextView) { onTextChanged?(t.text) }
}
