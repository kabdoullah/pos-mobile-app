import CoreText
import Flutter
import UIKit

/// Vraie barre d'onglets d'iOS, affichée par `lib/core/widgets/native_tab_bar.dart`.
/// iOS choisit lui-même son aspect : verre depuis iOS 26, barre standard avant.
final class NativeTabBarFactory: NSObject, FlutterPlatformViewFactory {
  static let viewType = "ci.pos.macaisse/tab_bar"

  private let registrar: FlutterPluginRegistrar

  init(registrar: FlutterPluginRegistrar) {
    self.registrar = registrar
  }

  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    FlutterStandardMessageCodec.sharedInstance()
  }

  func create(
    withFrame frame: CGRect, viewIdentifier viewId: Int64, arguments args: Any?
  ) -> FlutterPlatformView {
    NativeTabBar(
      frame: frame, id: viewId, args: args as? [String: Any] ?? [:], registrar: registrar)
  }
}

final class NativeTabBar: NSObject, FlutterPlatformView, UITabBarDelegate {
  private let bar: UITabBar
  private let container: TabBarContainer
  private let channel: FlutterMethodChannel

  init(frame: CGRect, id: Int64, args: [String: Any], registrar: FlutterPluginRegistrar) {
    bar = UITabBar(frame: frame)
    container = TabBarContainer(bar: bar, frame: frame)
    channel = FlutterMethodChannel(
      name: "\(NativeTabBarFactory.viewType)/\(id)", binaryMessenger: registrar.messenger())
    super.init()

    let iconFont = Self.font(registrar, args["iconFont"] as? String, size: 25)
    let labelFont = Self.font(registrar, args["labelFont"] as? String, size: 11, weight: 600)
    let items = args["items"] as? [[String: Any]] ?? []
    bar.items = items.enumerated().map { index, item in
      let image = iconFont.flatMap { Self.glyph(item["icon"] as? Int ?? 0, font: $0) }
      let tab = UITabBarItem(title: item["label"] as? String, image: image, tag: index)
      if let labelFont {
        tab.setTitleTextAttributes([.font: labelFont], for: .normal)
        tab.setTitleTextAttributes([.font: labelFont], for: .selected)
      }
      return tab
    }
    bar.delegate = self
    apply(args)

    channel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "update" else { return result(FlutterMethodNotImplemented) }
      self?.apply(call.arguments as? [String: Any] ?? [:])
      result(nil)
    }
  }

  func view() -> UIView { container }

  func tabBar(_ tabBar: UITabBar, didSelect item: UITabBarItem) {
    channel.invokeMethod("select", arguments: item.tag)
  }

  private func apply(_ args: [String: Any]) {
    if let index = args["selected"] as? Int, let items = bar.items, items.indices.contains(index) {
      bar.selectedItem = items[index]
    }
    if let isDark = args["isDark"] as? Bool {
      bar.overrideUserInterfaceStyle = isDark ? .dark : .light
    }
    if let tint = args["tint"] as? Int {
      bar.tintColor = Self.color(tint)
    }
  }

  private static func color(_ argb: Int) -> UIColor {
    UIColor(
      red: CGFloat((argb >> 16) & 0xFF) / 255, green: CGFloat((argb >> 8) & 0xFF) / 255,
      blue: CGFloat(argb & 0xFF) / 255, alpha: CGFloat((argb >> 24) & 0xFF) / 255)
  }

  /// Police déjà embarquée par Flutter : rien n'est dupliqué dans l'app.
  private static func font(
    _ registrar: FlutterPluginRegistrar, _ asset: String?, size: CGFloat, weight: CGFloat? = nil
  ) -> UIFont? {
    guard let asset,
      let path = Bundle.main.path(forResource: registrar.lookupKey(forAsset: asset), ofType: nil),
      let descriptors = CTFontManagerCreateFontDescriptorsFromURL(
        URL(fileURLWithPath: path) as CFURL) as? [CTFontDescriptor],
      var descriptor = descriptors.first
    else { return nil }
    if let weight {
      let weightAxis = 0x7767_6874  // « wght »
      descriptor = CTFontDescriptorCreateCopyWithVariation(
        descriptor, weightAxis as CFNumber, weight)
    }
    return CTFontCreateWithFontDescriptor(descriptor, size, nil) as UIFont
  }

  /// Icône de la police, en modèle : iOS la teinte comme les siennes.
  private static func glyph(_ code: Int, font: UIFont) -> UIImage? {
    guard let scalar = UnicodeScalar(code) else { return nil }
    let text = NSAttributedString(
      string: String(Character(scalar)),
      attributes: [.font: font, .foregroundColor: UIColor.black])
    let size = CGSize(width: font.pointSize, height: font.pointSize)
    return UIGraphicsImageRenderer(size: size).image { _ in
      let box = text.size()
      text.draw(at: CGPoint(x: (size.width - box.width) / 2, y: (size.height - box.height) / 2))
    }.withRenderingMode(.alwaysTemplate)
  }
}

/// Pose la barre au bas de la place réservée. Le reflet et l'ombre du verre
/// dépassent de la barre : hors de la vue, ils resteraient visibles devant les
/// feuilles de Flutter, donc on les coupe à son bord.
private final class TabBarContainer: UIView {
  private let bar: UITabBar

  init(bar: UITabBar, frame: CGRect) {
    self.bar = bar
    super.init(frame: frame)
    clipsToBounds = true
    addSubview(bar)
  }

  @available(*, unavailable)
  required init?(coder: NSCoder) { fatalError("init(coder:) indisponible") }

  override func layoutSubviews() {
    super.layoutSubviews()
    let height = min(bounds.height, bar.sizeThatFits(bounds.size).height)
    bar.frame = CGRect(x: 0, y: bounds.height - height, width: bounds.width, height: height)
  }
}
