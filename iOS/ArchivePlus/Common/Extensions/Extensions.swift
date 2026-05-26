import UIKit

extension UIColor {
    static let archiveBlue      = UIColor(hex: "#185FA5")
    static let archiveLightBlue = UIColor(hex: "#E6F1FB")

    convenience init(hex: String) {
        var h = hex.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        if h.hasPrefix("#") { h.removeFirst() }
        var rgb: UInt64 = 0
        Scanner(string: h).scanHexInt64(&rgb)
        self.init(red: CGFloat((rgb >> 16) & 0xFF)/255,
                  green: CGFloat((rgb >> 8) & 0xFF)/255,
                  blue: CGFloat(rgb & 0xFF)/255, alpha: 1)
    }
}

extension Date {
    var displayString: String {
        let f = DateFormatter(); f.locale = Locale(identifier: "ru_RU"); f.dateFormat = "d MMMM yyyy"
        return f.string(from: self)
    }
}

extension UIView {
    func addSubviews(_ views: UIView...) { views.forEach { addSubview($0) } }
    func pinToEdges(of view: UIView, insets: UIEdgeInsets = .zero) {
        translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            topAnchor.constraint(equalTo: view.topAnchor, constant: insets.top),
            leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: insets.left),
            trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -insets.right),
            bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -insets.bottom)
        ])
    }
}

extension UIViewController {
    func showAlert(title: String, message: String, action: String = "OK", handler: (() -> Void)? = nil) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: action, style: .default) { _ in handler?() })
        present(alert, animated: true)
    }
}

extension BookingStatus {
    var color: UIColor {
        switch self {
        case .pending:   return UIColor(hex: "#FAEEDA")
        case .confirmed: return UIColor(hex: "#EAF3DE")
        case .rejected:  return UIColor(hex: "#FCEBEB")
        case .cancelled: return .secondarySystemBackground
        }
    }
    var textColor: UIColor {
        switch self {
        case .pending:   return UIColor(hex: "#633806")
        case .confirmed: return UIColor(hex: "#27500A")
        case .rejected:  return UIColor(hex: "#791F1F")
        case .cancelled: return .secondaryLabel
        }
    }
}
