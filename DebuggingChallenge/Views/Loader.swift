import Combine
import SwiftUI
import UIKit



final class LoaderView: UIView {
    var animated: Bool = false {
        didSet {
            guard animated != oldValue else { return }
            animated ? startTimer() : stopTimer()
        }
    }

    private(set) var progressSubject = CurrentValueSubject<Float, Never>(0.0)

    private var timer: Timer?
    private let progressLayer = CAShapeLayer()
    private let trackLayer = CAShapeLayer()
    private let lineWidth: CGFloat = 8.0

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupLayers()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        stopTimer()
    }

    private func setupLayers() {
        trackLayer.fillColor = UIColor.clear.cgColor
        trackLayer.strokeColor = UIColor.lightGray.cgColor
        trackLayer.lineWidth = lineWidth
        trackLayer.lineCap = .round
        trackLayer.strokeEnd = 1.0
        layer.addSublayer(trackLayer)

        progressLayer.fillColor = UIColor.clear.cgColor
        progressLayer.strokeColor = UIColor.darkGray.cgColor
        progressLayer.lineWidth = lineWidth
        progressLayer.lineCap = .round
        progressLayer.strokeStart = 0.0
        progressLayer.strokeEnd = 0.0
        layer.addSublayer(progressLayer)
    }

    override func layoutSubviews() {
        super.layoutSubviews()

        let radius = min(bounds.width, bounds.height) / 2 - (lineWidth / 2)
        let centerPoint = CGPoint(x: bounds.midX, y: bounds.midY)

        let circularPath = UIBezierPath(
            arcCenter: centerPoint,
            radius: radius,
            startAngle: -.pi / 2,
            endAngle: 1.5 * .pi,
            clockwise: true
        )

        trackLayer.frame = bounds
        progressLayer.frame = bounds
        trackLayer.path = circularPath.cgPath
        progressLayer.path = circularPath.cgPath
    }

    private func startTimer() {
        guard timer == nil else { return }

        timer = Timer.scheduledTimer(withTimeInterval: 0.04, repeats: true) { [weak self] _ in
            guard let self else { return }

            var newValue = self.progressSubject.value + 0.02
            if newValue > 1.0 {
                newValue = 0.0
            }

            self.progressSubject.send(newValue)
            self.progressLayer.strokeEnd = CGFloat(newValue)
        }

        RunLoop.main.add(timer!, forMode: .common)
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }
}

struct Loader: UIViewRepresentable {
    @Binding var progress: Float
    var animated: Bool

    func makeCoordinator() -> Coordinator {
        Coordinator(progress: $progress)
    }

    func makeUIView(context: Context) -> LoaderView {
        let view = LoaderView(frame: .zero)

        view.progressSubject
            .receive(on: DispatchQueue.main)
            .sink { context.coordinator.updateProgress($0) }
            .store(in: &context.coordinator.subscriptions)

        view.animated = animated
        return view
    }

    func updateUIView(_ uiView: LoaderView, context: Context) {
        uiView.animated = animated
    }

    final class Coordinator: NSObject {
        var progress: Binding<Float>
        var subscriptions = Set<AnyCancellable>()

        init(progress: Binding<Float>) {
            self.progress = progress
        }

        func updateProgress(_ newProgress: Float) {
            progress.wrappedValue = newProgress
        }
    }
}
