//
//  SignUpViewController.swift
//  MobiBoss
//
//  Created by Moin Janjua on 06/02/2026.
//

import UIKit
import FirebaseAuth
import FirebaseFirestore
import NVActivityIndicatorView

class SignUpViewController: UIViewController {

    @IBOutlet weak var usernameTf: UITextField!
    @IBOutlet weak var emailTf: UITextField!
    @IBOutlet weak var passwordTf: UITextField!
    @IBOutlet weak var confirmPasswordTf: UITextField!
    @IBOutlet weak var activityIndicator: NVActivityIndicatorView!

    let db = Firestore.firestore()

    override func viewDidLoad() {
        super.viewDidLoad()
        activityIndicator.isHidden = true
    }

    @IBAction func signUpTapped(_ sender: Any) {
        guard let email = emailTf.text, !email.isEmpty,
              let password = passwordTf.text, password == confirmPasswordTf.text,
              let username = usernameTf.text, !username.isEmpty else {
            self.showAlert(title: "Error!", message: "Please fill all fields and match passwords.")
            return
        }

        // 1. Create User in Firebase Auth
        startAnimating(view: activityIndicator)
        Auth.auth().createUser(withEmail: email, password: password) { authResult, error in
            if let err = error {
                stopAnimating(view: self.activityIndicator)
                self.showAlert(title: "Error!", message: err.localizedDescription)
                return
            }

            // 2. Success! Now call the save function
            if let user = authResult?.user {
                self.saveUserToFirestore(user: user, username: username, email: email)
            }
        }
    }

    // MARK: - Firebase Helper Function
    func saveUserToFirestore(user: User, username: String, email: String) {
        let userData: [String: Any] = [
            "uid": user.uid,
            "username": username,
            "email": email,
            "role": "Owner",
            "isApproved": false, // new field
            "createdAt": FieldValue.serverTimestamp()
        ]

        db.collection("Users").document(user.uid).setData(userData) { error in
            if let err = error {
                stopAnimating(view: self.activityIndicator)
                self.showAlert(title: "Error", message: "Auth created, but Firestore failed: \(err.localizedDescription)")
            } else {
                stopAnimating(view: self.activityIndicator)
                print("Successfully saved to Firestore!")
                self.showAlert(title: "Success", message: "Account created successfully! Please wait for admin approval or contact admin via WhatsApp at 03120152783.")
                self.navigateToLogin()
            }
        }
    }
    // Helper to keep code clean
    func navigateToLogin() {
        let storyBoard = UIStoryboard(name: "Main", bundle: nil)
        let loginVC = storyBoard.instantiateViewController(withIdentifier: "LoginViewController") as! LoginViewController
        loginVC.modalPresentationStyle = .fullScreen
        self.present(loginVC, animated: true, completion: nil)
    }

   

    @IBAction func loginTapped(_ sender: Any) {
        self.dismiss(animated: true)
    }
}
