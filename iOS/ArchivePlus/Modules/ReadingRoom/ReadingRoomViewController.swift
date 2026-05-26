import UIKit

final class ReadingRoomViewController: UIViewController {
    private let scroll  = UIScrollView()
    private let content = UIView()

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        title = L.s("room.title")
        content.subviews.forEach { $0.removeFromSuperview() }
        buildUI()
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = L.s("room.title")
        view.backgroundColor = .systemGroupedBackground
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
        buildUI()
    }

    private func buildUI() {
        // Hero карточка — без лого, только текст и кнопка
        let hero = UIView()
        hero.backgroundColor = .archiveBlue
        hero.layer.cornerRadius = 16
        hero.translatesAutoresizingMaskIntoConstraints = false

        let titleLbl = UILabel()
        titleLbl.text = L.s("room.title")
        titleLbl.font = .systemFont(ofSize: 24, weight: .bold)
        titleLbl.textColor = .white

        let subLbl = UILabel()
        subLbl.text = L.s("room.subtitle")
        subLbl.font = .systemFont(ofSize: 14)
        subLbl.textColor = UIColor.white.withAlphaComponent(0.85)
        subLbl.numberOfLines = 2

        let bookBtn = UIButton(type: .system)
        bookBtn.setTitle(L.s("room.book"), for: .normal)
        bookBtn.setTitleColor(.archiveBlue, for: .normal)
        bookBtn.titleLabel?.font = .systemFont(ofSize: 16, weight: .semibold)
        bookBtn.backgroundColor = .white
        bookBtn.layer.cornerRadius = 12
        bookBtn.translatesAutoresizingMaskIntoConstraints = false
        bookBtn.heightAnchor.constraint(equalToConstant: 48).isActive = true
        bookBtn.addTarget(self, action: #selector(bookTapped), for: .touchUpInside)

        let heroStack = UIStackView(arrangedSubviews: [titleLbl, subLbl, bookBtn])
        heroStack.axis = .vertical
        heroStack.spacing = 10
        heroStack.translatesAutoresizingMaskIntoConstraints = false
        heroStack.setCustomSpacing(16, after: subLbl)
        hero.addSubview(heroStack)
        NSLayoutConstraint.activate([
            heroStack.topAnchor.constraint(equalTo: hero.topAnchor, constant: 20),
            heroStack.leadingAnchor.constraint(equalTo: hero.leadingAnchor, constant: 20),
            heroStack.trailingAnchor.constraint(equalTo: hero.trailingAnchor, constant: -20),
            heroStack.bottomAnchor.constraint(equalTo: hero.bottomAnchor, constant: -20)
        ])

        // Секция информации
        let infoTitle = UILabel()
        infoTitle.text = "Информация"
        infoTitle.font = .systemFont(ofSize: 17, weight: .semibold)

        let info2 = infoRow(icon: "clock",      title: L.s("room.hours"),     sub: L.s("room.hours.val"))
        let info3 = infoRow(icon: "doc.text",   title: L.s("room.required"),  sub: L.s("room.required.val"))
        let info4 = infoRow(icon: "bell",       title: L.s("room.notify"),    sub: L.s("room.notify.val"))

        let main = UIStackView(arrangedSubviews: [hero, infoTitle, info2, info3, info4])
        main.axis = .vertical
        main.spacing = 12
        main.translatesAutoresizingMaskIntoConstraints = false
        content.addSubview(main)
        NSLayoutConstraint.activate([
            main.topAnchor.constraint(equalTo: content.topAnchor, constant: 16),
            main.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 16),
            main.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -16),
            main.bottomAnchor.constraint(equalTo: content.bottomAnchor, constant: -20)
        ])
    }

    private func infoRow(icon: String, title: String, sub: String) -> UIView {
        let v = UIView()
        v.backgroundColor = .systemBackground
        v.layer.cornerRadius = 12
        v.translatesAutoresizingMaskIntoConstraints = false
        v.heightAnchor.constraint(equalToConstant: 72).isActive = true

        let img = UIImageView(image: UIImage(systemName: icon))
        img.tintColor = .archiveBlue
        img.translatesAutoresizingMaskIntoConstraints = false
        img.widthAnchor.constraint(equalToConstant: 24).isActive = true
        img.heightAnchor.constraint(equalToConstant: 24).isActive = true
        img.contentMode = .scaleAspectFit

        let t = UILabel(); t.text = title; t.font = .systemFont(ofSize: 14, weight: .medium)
        let s = UILabel(); s.text = sub; s.font = .systemFont(ofSize: 13); s.textColor = .secondaryLabel

        let ls = UIStackView(arrangedSubviews: [t, s])
        ls.axis = .vertical; ls.spacing = 2
        ls.translatesAutoresizingMaskIntoConstraints = false

        v.addSubviews(img, ls)
        NSLayoutConstraint.activate([
            img.leadingAnchor.constraint(equalTo: v.leadingAnchor, constant: 16),
            img.centerYAnchor.constraint(equalTo: v.centerYAnchor),
            ls.leadingAnchor.constraint(equalTo: img.trailingAnchor, constant: 12),
            ls.trailingAnchor.constraint(equalTo: v.trailingAnchor, constant: -16),
            ls.centerYAnchor.constraint(equalTo: v.centerYAnchor)
        ])
        return v
    }

    @objc private func bookTapped() {
        navigationController?.pushViewController(BookingFormViewController(), animated: true)
    }
}
