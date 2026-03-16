//
//  SceneDelegate.swift
//  AutoDoc
//
//  Created by Кирилл Винтюрин on 14.03.2026.
//

import UIKit

class SceneDelegate: UIResponder, UIWindowSceneDelegate {

    var window: UIWindow?

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        guard let windowScene = (scene as? UIWindowScene) else { return }
        
        let window = UIWindow(windowScene: windowScene)
           let viewModel = NewsViewModel()
           let rootVC = NewsViewController(viewModel: viewModel)
           let nav = UINavigationController(rootViewController: rootVC)
           window.rootViewController = nav
           window.makeKeyAndVisible()
           self.window = window
    }
}

