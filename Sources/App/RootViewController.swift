import UIKit

final class RootViewController: UIViewController {

    private let status = UILabel()
    private let hudButton = UIButton(type: .system)
    private var ticker: Timer?

    private let panel = PanelView()
    private let screenView = UIView()
    private var markers: [UUID: UIView] = [:]
    private var tabIndex = 0
    private var capturing: UUID?

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(red: 0.04, green: 0.09, blue: 0.11, alpha: 1)
        build()
        ticker = Timer.scheduledTimer(withTimeInterval: 0.7, repeats: true) { [weak self] _ in
            self?.refresh()
        }
    }

    private func build() {
        let title = UILabel()
        title.text = "FF EXTERNAL"
        title.font = .systemFont(ofSize: 30, weight: .heavy)
        title.textColor = .white
        title.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(title)

        status.translatesAutoresizingMaskIntoConstraints = false
        status.font = .monospacedSystemFont(ofSize: 12, weight: .medium)
        status.textColor = .systemGray
        view.addSubview(status)

        hudButton.setTitle("ATIVAR HUD", for: .normal)
        hudButton.titleLabel?.font = .systemFont(ofSize: 15, weight: .bold)
        hudButton.layer.cornerRadius = 14
        hudButton.translatesAutoresizingMaskIntoConstraints = false
        hudButton.addTarget(self, action: #selector(toggleHUD), for: .touchUpInside)
        view.addSubview(hudButton)

        panel.translatesAutoresizingMaskIntoConstraints = false
        panel.onClose = { [weak self] in self?.panel.isHidden = true }
        view.addSubview(panel)

        screenView.translatesAutoresizingMaskIntoConstraints = false
        screenView.backgroundColor = UIColor(white: 0, alpha: 0.55)
        screenView.layer.cornerRadius = 12
        screenView.clipsToBounds = true
        screenView.isHidden = true
        view.addSubview(screenView)

        let tap = UITapGestureRecognizer(target: self, action: #selector(addMarker(_:)))
        screenView.addGestureRecognizer(tap)

        NSLayoutConstraint.activate([
            title.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 14),
            title.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),

            status.topAnchor.constraint(equalTo: title.bottomAnchor, constant: 2),
            status.leadingAnchor.constraint(equalTo: title.leadingAnchor),

            hudButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
            hudButton.centerYAnchor.constraint(equalTo: title.centerYAnchor),
            hudButton.widthAnchor.constraint(equalToConstant: 150),
            hudButton.heightAnchor.constraint(equalToConstant: 46),

            panel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
            panel.topAnchor.constraint(equalTo: hudButton.bottomAnchor, constant: 14),
            panel.widthAnchor.constraint(equalToConstant: 420),
            panel.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -14),

            screenView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            screenView.topAnchor.constraint(equalTo: status.bottomAnchor, constant: 12),
            screenView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -14),
            screenView.trailingAnchor.constraint(equalTo: panel.leadingAnchor, constant: -16)
        ])

        panel.setTabs(["Combat", "Visuals", "Engine", "Settings"], selected: 0,
                      target: self, action: #selector(tabTapped(_:)))
        showTab(0)
        refresh()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        PiPManager.shared.prepare(in: view)
        PiPManager.shared.onStart = { [weak self] in
            MappingEngine.shared.start()
            SystemPointer.hide(true)
            FreeFire.launch()
            self?.refresh()
        }
        PiPManager.shared.onStop = { [weak self] in
            MappingEngine.shared.stop()
            SystemPointer.hide(false)
            self?.refresh()
        }
        refresh()
    }

    // MARK: - Estado

    private func refresh() {
        let running = FreeFire.isRunning
        status.text = running ? "● Free Fire em execução — HUD liberado" : "○ Abra o Free Fire primeiro"
        status.textColor = running ? .systemGreen : .systemGray

        let active = PiPManager.shared.isActive
        hudButton.isEnabled = running || active
        hudButton.backgroundColor = active ? .systemRed : (running ? .white : UIColor(white: 1, alpha: 0.14))
        hudButton.setTitleColor(active ? .white : (running ? .black : UIColor(white: 1, alpha: 0.35)), for: .normal)
        hudButton.setTitle(active ? "DESATIVAR HUD" : "ATIVAR HUD", for: .normal)

        let f = DateFormatter(); f.dateFormat = "HH:mm:ss"
        panel.clock.text = f.string(from: Date())
        panel.fpsLabel.text = "\(MappingEngine.shared.fpsMode ? "FPS ON" : "FPS OFF")"
        panel.fpsLabel.textColor = MappingEngine.shared.fpsMode ? panel.accent : .white
    }

    @objc private func toggleHUD() {
        if PiPManager.shared.isActive {
            PiPManager.shared.stop()
        } else {
            PiPManager.shared.start()
        }
    }

    // MARK: - Abas

    @objc private func tabTapped(_ s: UIButton) { showTab(s.tag) }

    private func showTab(_ i: Int) {
        tabIndex = i
        panel.setTabs(["Combat", "Visuals", "Engine", "Settings"], selected: i,
                      target: self, action: #selector(tabTapped(_:)))
        panel.content.subviews.forEach { $0.removeFromSuperview() }
        screenView.isHidden = i != 0

        switch i {
        case 0: buildCombat()
        case 1: buildVisuals()
        case 2: buildEngine()
        default: buildSettings()
        }
        reloadMarkers()
    }

    private func section(_ t: String, in stack: UIStackView) {
        let l = panel.label(t.uppercased(), size: 10, weight: .bold, color: panel.accent.withAlphaComponent(0.8))
        stack.addArrangedSubview(l)
    }

    private func row(_ title: String, _ value: String, action: Selector? = nil) -> UIView {
        let v = UIView()
        v.backgroundColor = UIColor(white: 1, alpha: 0.05)
        v.layer.cornerRadius = 10
        let l = panel.label(title, size: 13)
        v.addSubview(l)
        let r = panel.label(value, size: 12, weight: .semibold, color: panel.accent)
        r.textAlignment = .right
        v.addSubview(r)
        NSLayoutConstraint.activate([
            v.heightAnchor.constraint(equalToConstant: 38),
            l.leadingAnchor.constraint(equalTo: v.leadingAnchor, constant: 12),
            l.centerYAnchor.constraint(equalTo: v.centerYAnchor),
            r.trailingAnchor.constraint(equalTo: v.trailingAnchor, constant: -12),
            r.centerYAnchor.constraint(equalTo: v.centerYAnchor)
        ])
        if let action {
            v.addGestureRecognizer(UITapGestureRecognizer(target: self, action: action))
        }
        return v
    }

    private func buildCombat() {
        let stack = UIStackView()
        stack.axis = .vertical; stack.spacing = 8
        stack.translatesAutoresizingMaskIntoConstraints = false
        panel.content.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: panel.content.topAnchor),
            stack.leadingAnchor.constraint(equalTo: panel.content.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: panel.content.trailingAnchor)
        ])
        section("Marcadores — toque na tela à esquerda", in: stack)
        for m in ProfileStore.shared.profile.markers {
            let v = row(m.label, keyName(m.key), action: #selector(captureKey(_:)))
            v.accessibilityIdentifier = m.id.uuidString
            stack.addArrangedSubview(v)
        }
        let hint = panel.label("Toque na prévia para criar marcador. Segure para remover.",
                               size: 10, color: UIColor(white: 1, alpha: 0.45))
        hint.numberOfLines = 2
        stack.addArrangedSubview(hint)
    }

    private func buildVisuals() {
        let stack = UIStackView()
        stack.axis = .vertical; stack.spacing = 10
        stack.translatesAutoresizingMaskIntoConstraints = false
        panel.content.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: panel.content.topAnchor),
            stack.leadingAnchor.constraint(equalTo: panel.content.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: panel.content.trailingAnchor)
        ])
        section("Sensibilidade", in: stack)
        let s = UISlider()
        s.minimumValue = 0.2; s.maximumValue = 4.0
        s.value = Float(ProfileStore.shared.profile.sensitivity)
        s.addTarget(self, action: #selector(sensChanged(_:)), for: .valueChanged)
        stack.addArrangedSubview(s)
        let note = panel.label("Calibre até o cursor alcançar as bordas com um movimento curto.",
                               size: 10, color: UIColor(white: 1, alpha: 0.45))
        note.numberOfLines = 2
        stack.addArrangedSubview(note)
    }

    private func buildEngine() {
        let stack = UIStackView()
        stack.axis = .vertical; stack.spacing = 8
        stack.translatesAutoresizingMaskIntoConstraints = false
        panel.content.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: panel.content.topAnchor),
            stack.leadingAnchor.constraint(equalTo: panel.content.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: panel.content.trailingAnchor)
        ])
        section("Injeção HID", in: stack)
        stack.addArrangedSubview(row("Bridge", TouchInjector.shared.isReady ? "OK" : "FALHA"))
        stack.addArrangedSubview(row("Multi-touch", "Coleção atômica"))
        stack.addArrangedSubview(row("Anti-ban", "Jitter + pressão + delay"))
        stack.addArrangedSubview(row("Tecla FPS", keyName(ProfileStore.shared.profile.fpsKey),
                                     action: #selector(captureFpsKey)))
    }

    private func buildSettings() {
        let stack = UIStackView()
        stack.axis = .vertical; stack.spacing = 8
        stack.translatesAutoresizingMaskIntoConstraints = false
        panel.content.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: panel.content.topAnchor),
            stack.leadingAnchor.constraint(equalTo: panel.content.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: panel.content.trailingAnchor)
        ])
        section("Perfil", in: stack)
        stack.addArrangedSubview(row("Bundle", FreeFire.bundleID))
        stack.addArrangedSubview(row("Restaurar layout", "PADRÃO", action: #selector(resetProfile)))
    }

    // MARK: - Marcadores

    private func reloadMarkers() {
        markers.values.forEach { $0.removeFromSuperview() }
        markers.removeAll()
        guard tabIndex == 0, !screenView.isHidden else { return }
        for m in ProfileStore.shared.profile.markers {
            let v = UIView()
            v.backgroundColor = panel.accent.withAlphaComponent(0.2)
            v.layer.borderColor = panel.accent.cgColor
            v.layer.borderWidth = 1.5
            v.layer.cornerRadius = 22
            v.isUserInteractionEnabled = true
            let l = panel.label(m.type == .fps ? "FPS" : m.label, size: 9, weight: .bold, color: .white)
            l.textAlignment = .center
            v.addSubview(l)
            NSLayoutConstraint.activate([
                l.centerXAnchor.constraint(equalTo: v.centerXAnchor),
                l.centerYAnchor.constraint(equalTo: v.centerYAnchor)
            ])
            screenView.addSubview(v)
            v.addGestureRecognizer(UIPanGestureRecognizer(target: self, action: #selector(dragMarker(_:))))
            v.addGestureRecognizer(UILongPressGestureRecognizer(target: self, action: #selector(removeMarker(_:))))
            markers[m.id] = v
        }
        layoutMarkers()
    }

    private func layoutMarkers() {
        let p = ProfileStore.shared.profile
        for m in p.markers {
            guard let v = markers[m.id] else { continue }
            let r = m.radius * screenView.bounds.width
            v.frame = CGRect(x: m.x * screenView.bounds.width - r,
                             y: m.y * screenView.bounds.height - r,
                             width: r * 2, height: r * 2)
            v.layer.cornerRadius = r
        }
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        layoutMarkers()
    }

    @objc private func dragMarker(_ g: UIPanGestureRecognizer) {
        guard let v = g.view, let id = markers.first(where: { $0.value === v })?.key else { return }
        let c = g.location(in: screenView)
        var p = ProfileStore.shared.profile
        guard let i = p.markers.firstIndex(where: { $0.id == id }) else { return }
        p.markers[i].x = min(max(c.x / screenView.bounds.width, 0.03), 0.97)
        p.markers[i].y = min(max(c.y / screenView.bounds.height, 0.05), 0.95)
        ProfileStore.shared.profile = p
        layoutMarkers()
    }

    @objc private func removeMarker(_ g: UILongPressGestureRecognizer) {
        guard g.state == .began, let v = g.view,
              let id = markers.first(where: { $0.value === v })?.key else { return }
        var p = ProfileStore.shared.profile
        p.markers.removeAll { $0.id == id }
        ProfileStore.shared.profile = p
        showTab(tabIndex)
    }

    @objc private func addMarker(_ g: UITapGestureRecognizer) {
        let c = g.location(in: screenView)
        var p = ProfileStore.shared.profile
        let types = MarkerType.allCases.filter { $0 != .fps }
        let t = types[p.markers.count % types.count]
        p.markers.append(Marker(type: t, key: 0x1F, label: "NOVO",
                                x: c.x / screenView.bounds.width,
                                y: c.y / screenView.bounds.height,
                                radius: 0.055))
        ProfileStore.shared.profile = p
        showTab(tabIndex)
    }

    // MARK: - Ações

    @objc private func sensChanged(_ s: UISlider) {
        var p = ProfileStore.shared.profile
        p.sensitivity = CGFloat(s.value)
        ProfileStore.shared.profile = p
    }

    @objc private func resetProfile() {
        ProfileStore.shared.profile = .freeFireDefault
        showTab(tabIndex)
    }

    @objc private func captureFpsKey() {
        capturing = nil
        startCapture { [weak self] k in
            guard let self else { return }
            var p = ProfileStore.shared.profile
            p.fpsKey = k
            ProfileStore.shared.profile = p
            self.showTab(self.tabIndex)
        }
    }

    @objc private func captureKey(_ g: UITapGestureRecognizer) {
        guard let id = g.view?.accessibilityIdentifier, let uuid = UUID(uuidString: id) else { return }
        startCapture { [weak self] k in
            guard let self else { return }
            var p = ProfileStore.shared.profile
            if let i = p.markers.firstIndex(where: { $0.id == uuid }) {
                p.markers[i].key = k
                ProfileStore.shared.profile = p
            }
            self.showTab(self.tabIndex)
        }
    }

    private func startCapture(_ done: @escaping (Int) -> Void) {
        let alert = UIAlertController(title: "Pressione a tecla",
                                      message: "Ou toque para usar mouse esquerdo",
                                      preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Mouse Esquerdo", style: .default) { _ in done(-1) })
        alert.addAction(UIAlertAction(title: "Cancelar", style: .cancel))
        present(alert, animated: true)

        let monitor = InputMonitor.shared
        let previous = monitor.onKey
        monitor.onKey = { code, pressed in
            guard pressed else { return }
            monitor.onKey = previous
            alert.dismiss(animated: true) { done(code) }
        }
    }

    private func keyName(_ k: Int) -> String {
        if k == -1 { return "LMB" }
        if k == -2 { return "RMB" }
        if k >= 0x04 && k <= 0x1D { return String(UnicodeScalar(UInt8(65 + k - 0x04))) }
        if k == 0x2C { return "SPACE" }
        return "K\(k)"
    }
}
