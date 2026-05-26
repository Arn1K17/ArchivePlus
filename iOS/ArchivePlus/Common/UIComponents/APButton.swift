import UIKit

final class APButton: UIButton {
    enum Style { case primary, outline, destructive }
    init(title: String, style: Style = .primary) {
        super.init(frame: .zero)
        setTitle(title, for: .normal)
        titleLabel?.font = .systemFont(ofSize: 16, weight: .medium)
        layer.cornerRadius = 12
        translatesAutoresizingMaskIntoConstraints = false
        heightAnchor.constraint(equalToConstant: 50).isActive = true
        switch style {
        case .primary:
            backgroundColor = .archiveBlue; setTitleColor(.white, for: .normal)
        case .outline:
            backgroundColor = .clear; setTitleColor(.archiveBlue, for: .normal)
            layer.borderWidth = 0.5; layer.borderColor = UIColor.archiveBlue.cgColor
        case .destructive:
            backgroundColor = UIColor(hex: "#FCEBEB"); setTitleColor(UIColor(hex: "#791F1F"), for: .normal)
        }
    }
    required init?(coder: NSCoder) { fatalError() }

    func setLoading(_ on: Bool) {
        isEnabled = !on; alpha = on ? 0.7 : 1.0
        if on {
            let s = UIActivityIndicatorView(style: .medium)
            s.color = .white; s.tag = 99; s.translatesAutoresizingMaskIntoConstraints = false
            addSubview(s)
            NSLayoutConstraint.activate([
                s.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -16),
                s.centerYAnchor.constraint(equalTo: centerYAnchor)
            ])
            s.startAnimating()
        } else { viewWithTag(99)?.removeFromSuperview() }
    }
}
