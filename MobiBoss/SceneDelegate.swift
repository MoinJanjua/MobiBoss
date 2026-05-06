//
//  SceneDelegate.swift
//  MobiBoss
//
//  Created by Moin Janjua on 03/02/2026.
//

import UIKit
import FirebaseAuth

class SceneDelegate: UIResponder, UIWindowSceneDelegate {

    var window: UIWindow?


    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        guard let windowScene = (scene as? UIWindowScene) else { return }
        
        
        // 1. Initialize the window using the windowScene
        let window = UIWindow(windowScene: windowScene)
        self.window = window // CRITICAL: Assign it to the class property
        window.overrideUserInterfaceStyle = .light
        let storyboard = UIStoryboard(name: "Main", bundle: nil)
        
        // 2. Determine which screen to show
        if Auth.auth().currentUser != nil {
            print(" MosamPOS: Session active for \(Auth.auth().currentUser?.email ?? "User")")
            let dashboardVC = storyboard.instantiateViewController(withIdentifier: "DashboardViewController")
            window.rootViewController = dashboardVC
        } else {
            print("MobiBoss: No active session, showing Welcome")
            let welcomeVC = storyboard.instantiateViewController(withIdentifier: "WelcomeViewController")
            window.rootViewController = welcomeVC
        }
        
        // 3. Make the window visible
        window.makeKeyAndVisible()
    }
    func sceneDidDisconnect(_ scene: UIScene) {
        // Called as the scene is being released by the system.
        // This occurs shortly after the scene enters the background, or when its session is discarded.
        // Release any resources associated with this scene that can be re-created the next time the scene connects.
        // The scene may re-connect later, as its session was not necessarily discarded (see `application:didDiscardSceneSessions` instead).
    }

    func sceneDidBecomeActive(_ scene: UIScene) {
        // Called when the scene has moved from an inactive state to an active state.
        // Use this method to restart any tasks that were paused (or not yet started) when the scene was inactive.
    }

    func sceneWillResignActive(_ scene: UIScene) {
        // Called when the scene will move from an active state to an inactive state.
        // This may occur due to temporary interruptions (ex. an incoming phone call).
    }

    func sceneWillEnterForeground(_ scene: UIScene) {
        // Called as the scene transitions from the background to the foreground.
        // Use this method to undo the changes made on entering the background.
    }

    func sceneDidEnterBackground(_ scene: UIScene) {
        // Called as the scene transitions from the foreground to the background.
        // Use this method to save data, release shared resources, and store enough scene-specific state information
        // to restore the scene back to its current state.
    }


}

