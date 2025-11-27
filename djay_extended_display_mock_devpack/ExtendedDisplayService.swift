//
//  ExtendedDisplayService.swift
//  djayPro
//
//  Mock implementation for secondary display support.
//  Provides external waveform + deck metadata renderer.
//

import UIKit
import AVFoundation

final class ExtendedDisplayService {
    
    private var externalWindow: UIWindow?
    private var rootView: UIImageView?
    private var displayLink: CADisplayLink?
    
    private let deckRenderer: DJDeckRenderer
    
    init(renderer: DJDeckRenderer) {
        self.deckRenderer = renderer
        registerScreenNotifications()
    }
    
    private func registerScreenNotifications() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(screenDidConnect(_:)),
            name: UIScreen.didConnectNotification,
            object: nil
        )
        
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(screenDidDisconnect(_:)),
            name: UIScreen.didDisconnectNotification,
            object: nil
        )
    }
    
    @objc private func screenDidConnect(_ note: Notification) {
        guard let screen = note.object as? UIScreen else { return }
        
        let window = UIWindow(frame: screen.bounds)
        window.screen = screen
        
        let imageView = UIImageView(frame: window.bounds)
        imageView.backgroundColor = .black
        imageView.contentMode = .scaleAspectFit
        
        window.addSubview(imageView)
        window.isHidden = false
        
        externalWindow = window
        rootView = imageView
        
        startRenderLoop()
    }
    
    @objc private func screenDidDisconnect(_ note: Notification) {
        stopRenderLoop()
        externalWindow = nil
        rootView = nil
    }
    
    private func startRenderLoop() {
        displayLink = CADisplayLink(target: self, selector: #selector(renderFrame))
        displayLink?.add(to: .main, forMode: .default)
    }
    
    private func stopRenderLoop() {
        displayLink?.invalidate()
        displayLink = nil
    }
    
    @objc private func renderFrame() {
        guard let root = rootView else { return }
        
        let image = deckRenderer.renderCompositeFrame(
            size: root.bounds.size,
            includeWaveform: true,
            includeMetadata: true,
            includeVU: true
        )
        
        root.image = image
    }
}
