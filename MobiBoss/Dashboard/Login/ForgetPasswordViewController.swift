//
//  ForgetPasswordViewController.swift
//  MobiBoss
//
//  Created by Moin Janjua on 06/02/2026.
//

import UIKit
import FirebaseAuth

class ForgetPasswordViewController: UIViewController {

    @IBOutlet weak var emailTf: UITextField!

    override func viewDidLoad() {
        super.viewDidLoad()
    }

    @IBAction func resetTapped(_ sender: Any) {
            guard let email = emailTf.text, !email.isEmpty else {
                showAlert(title: "Error", message: "Please enter your email for password reset.")
                return
            }

            Auth.auth().sendPasswordReset(withEmail: email) { error in
                if let err = error {
                    self.showAlert(title: "Error", message: err.localizedDescription)
                } else {
                    let alert = UIAlertController(title: "Success", message: "Password reset email sent successfully. Check your inbox.", preferredStyle: .alert)
                    alert.addAction(UIAlertAction(title: "OK", style: .default, handler: { _ in
                        self.dismiss(animated: true)
                    }))
                    self.present(alert, animated: true)
                }
            }
        }
    
    @IBAction func backbtnTapped(_ sender: Any) {
        self.dismiss(animated: true, completion: nil)
    }
}
