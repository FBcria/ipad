import UIKit

/// Painel — mesmo tema do layout de referência (escuro + esmeralda).
final class PanelView: UIView {

    let accent = UIColor(red: 0, green: 0.9, blue: 0.63, alpha: 1)
    let header = UIView()
    let tabs = UIStackView()
    let content = UIView()
    let clock = UILabel()
    let fpsLabel = UILabel()

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = UIColor(white: 0.05, alpha: 0.94)
        layer.cornerRadius = 18
        layer.cornerCurve = .continuous
        layer.borderWidth = 1
        layer.borderColor = UIColor(white: 1, alpha: 0.10).cgColor
        build()
    }

    required init?(coder: NSCoder) { fatalError() }

    private func build() {
        header.translatesAutoresizingMaskIntoConstraints = false
        addSubview(header)

        let dot = UIView()
        dot.backgroundColor = accent
        dot.layer.cornerRadius = 4
        dot.translatesAutoresizingMaskIntoConstraints = false
        header.addSubview(dot)

        let title = label("FF EXTERNAL", size: 12, weight: .bold, color: accent)
        header.addSubview(title)

        fpsLabel.translatesAutoresizingMaskIntoConstraints = false
        fpsLabel.textColor = .white
        fpsLabel.font = .monospacedDigitSystemFont(ofSize: 12, weight: .semibold)
        header.addSubview(fpsLabel)

        clock.translatesAutoresizingMaskIntoConstraints = false
        clock.textColor = .white
        clock.font = .monospacedDigitSystemFont(ofSize: 12, weight: .regular)
        header.addSubview(clock)

        let close = UIButton(type: .system)
        close.setImage(UIImage(systemName: "xmark"), for: .normal)
        close.tintColor = UIColor(white: 1, alpha: 0.6)
        close.addTarget(self, action: #selector(closeTapped), for: .touchUpInside)
        close.translatesAutoresizingMaskIntoConstraints = false
        header.addSubview(close)

        tabs.axis = .horizontal
        tabs.distribution = .fillEqually
        tabs.spacing = 6
        tabs.translatesAutoresizingMaskIntoConstraints = false
        addSubview(tabs)

        content.translatesAutoresizingMaskIntoConstraints = false
        addSubview(content)

        NSLayoutConstraint.activate([
            header.topAnchor.constraint(equalTo: topAnchor, constant: 8),
            header.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 14),
            header.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -14),
            header.heightAnchor.constraint(equalToConstant: 22),

            dot.centerYAnchor.constraint(equalTo: header.centerYAnchor),
            dot.leadingAnchor.constraint(equalTo: header.leadingAnchor),
            dot.widthAnchor.constraint(equalToConstant: 8),
            dot.heightAnchor.constraint(equalToConstant: 8),

            title.centerYAnchor.constraint(equalTo: header.centerYAnchor),
            title.leadingAnchor.constraint(equalTo: dot.trailingAnchor, constant: 8),

            fpsLabel.centerYAnchor.constraint(equalTo: header.centerYAnchor),
            fpsLabel.leadingAnchor.constraint(equalTo: title.trailingAnchor, constant: 14),

            clock.centerYAnchor.constraint(equalTo: header.centerYAnchor),
            clock.leadingAnchor.constraint(equalTo: fpsLabel.trailingAnchor, constant: 14),

            close.trailingAnchor.constraint(equalTo: header.trailingAnchor),
            close.centerYAnchor.constraint(equalTo: header.centerYAnchor),
            close.widthAnchor.constraint(equalToConstant: 24),

            tabs.topAnchor.constraint(equalTo: header.bottomAnchor, constant: 10),
            tabs.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 14),
            tabs.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -14),
            tabs.heightAnchor.constraint(equalToConstant: 34),

            content.topAnchor.constraint(equalTo: tabs.bottomAnchor, constant: 10),
            content.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 14),
            content.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -14),
            content.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -14)
        ])
    }

    func setTabs(_ names: [String], selected: Int, target: Any, action: Selector) {
        tabs.arrangedSubviews.forEach { $0.removeFromSuperview() }
        for (i, n) in names.enumerated() {
            let b = UIButton(type: .system)
            b.setTitle(n, for: .normal)
            b.titleLabel?.font = .systemFont(ofSize: 12, weight: .semibold)
            b.layer.cornerRadius = 10
            b.layer.cornerCurve = .continuous
            b.backgroundColor = i == selected ? accent.withAlphaComponent(0.18) : UIColor(white: 1, alpha: 0.06)
            b.setTitleColor(i == selected ? accent : UIColor(white: 1, alpha: 0.6), for: .normal)
            b.tag = i
            b.addTarget(target, action: action, for: .touchUpInside)
            tabs.addArrangedSubview(b)
        }
    }

    func label(_ s: String, size: CGFloat, weight: UIFont.Weight = .regular, color: UIColor = .white) -> UILabel {
        let l = UILabel()
        l.text = s
        l.font = .systemFont(ofSize: size, weight: weight)
        l.textColor = color
        l.translatesAutoresizingMaskIntoConstraints = false
        return l
    }

    var onClose: (() -> Void)?
    @objc private func closeTapped() { onClose?() }
}
