//
//  LoginViewController.swift
//  MobiBoss
//
//  Created by Moin Janjua on 06/02/2026.
//

import UIKit
import FirebaseAuth
import NVActivityIndicatorView

class LoginViewController: UIViewController {

    @IBOutlet weak var emailTf: UITextField!
    @IBOutlet weak var passwordTf: UITextField!
    @IBOutlet weak var activityIndicator: NVActivityIndicatorView!
    
        override func viewDidLoad() {
            super.viewDidLoad()
        }

        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            
            // Check if user is already logged in

        }

        @IBAction func loginTapped(_ sender: Any) {
            guard let email = emailTf.text, !email.isEmpty,
                  let password = passwordTf.text, !password.isEmpty else {
                showAlert(title: "Error", message: "Please enter email and password")
                return
            }

            startAnimating(view: activityIndicator)
            Auth.auth().signIn(withEmail: email, password: password) { result, error in
                if let err = error {
                    stopAnimating(view: self.activityIndicator)
                    self.showAlert(title: "Login Failed", message: err.localizedDescription)
                    return
                }
                stopAnimating(view: self.activityIndicator)
                self.navigateToDashboard()
            }
        }

        // Helper function to avoid repeating code
    func navigateToDashboard() {
        let storyBoard = UIStoryboard(name: "Main", bundle: nil)
        let dashboardVC = storyBoard.instantiateViewController(withIdentifier: "DashboardViewController") as! DashboardViewController
        dashboardVC.modalPresentationStyle = .fullScreen
        dashboardVC.modalTransitionStyle = .crossDissolve
        self.present(dashboardVC, animated: true, completion: nil)
    }
    
    
    @IBAction func signUpTapped(_ sender: Any) {
        
        let storyBoard = UIStoryboard(name: "Main", bundle: nil)
        let loginVC = storyBoard.instantiateViewController(withIdentifier: "SignUpViewController") as! SignUpViewController
        loginVC.modalPresentationStyle = .fullScreen
        loginVC.modalTransitionStyle = .crossDissolve
        present(loginVC, animated: true, completion: nil)
    }

    @IBAction func forgetPasswordTapped(_ sender: Any) {
        
        let storyBoard = UIStoryboard(name: "Main", bundle: nil)
        let loginVC = storyBoard.instantiateViewController(withIdentifier: "ForgetPasswordViewController") as! ForgetPasswordViewController
        loginVC.modalPresentationStyle = .fullScreen
        loginVC.modalTransitionStyle = .crossDissolve
        present(loginVC, animated: true, completion:nil)
    }
}
