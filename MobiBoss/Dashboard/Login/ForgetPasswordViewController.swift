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
        guard let email = emailTf.text, !email.isEmpty else { return }

        Auth.auth().sendPasswordReset(withEmail: email) { error in
            if let err = error {
                print("Error: \(err.localizedDescription)")
            } else {
                print("Password reset email sent!")
                self.dismiss(animated: true)
            }
        }
    }
    
    @IBAction func backbtnTapped(_ sender: Any) {
        self.dismiss(animated: true, completion: nil)
    }
}
