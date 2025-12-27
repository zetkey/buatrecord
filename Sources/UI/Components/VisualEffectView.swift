import SwiftUI

struct VisualEffectView: NSViewRepresentable {
    let material: NSVisualEffectView.Material
    let blendingMode: NSVisualEffectView.BlendingMode
    let isRounded: Bool
    let cornerRadius: CGFloat

    init(material: NSVisualEffectView.Material, blendingMode: NSVisualEffectView.BlendingMode, isRounded: Bool = true, cornerRadius: CGFloat = 12) {
        self.material = material
        self.blendingMode = blendingMode
        self.isRounded = isRounded
        self.cornerRadius = cornerRadius
    }

    func makeNSView(context: Context) -> NSView {
        let container = NSView()
        container.wantsLayer = true
        container.layer?.cornerRadius = isRounded ? cornerRadius : 0
        
        let view = NSVisualEffectView()
        view.material = material
        view.blendingMode = blendingMode
        view.state = .active
        view.frame = container.bounds
        view.autoresizingMask = [.width, .height]
        
        // Always apply corner radius to the visual effect view for full coverage
        if isRounded {
            view.layer?.cornerRadius = cornerRadius
            view.layer?.masksToBounds = true
        }
        
        container.addSubview(view)
        return container
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        nsView.layer?.cornerRadius = isRounded ? cornerRadius : 0
        
        if let visualEffectView = nsView.subviews.first as? NSVisualEffectView {
            visualEffectView.material = material
            visualEffectView.blendingMode = blendingMode
            
            if isRounded {
                visualEffectView.layer?.cornerRadius = cornerRadius
                visualEffectView.layer?.masksToBounds = true
            }
        }
    }
}
