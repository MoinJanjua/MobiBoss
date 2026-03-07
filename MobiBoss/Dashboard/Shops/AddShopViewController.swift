//
//  AddShopViewController.swift
//  MobiBoss
//
//  Created by Moin Janjua on 15/02/2026.
//

import UIKit
import FirebaseFirestore
import FirebaseAuth
import NVActivityIndicatorView

class AddShopViewController: UIViewController {
    
    @IBOutlet weak var shopNameTf: UITextField!
    @IBOutlet weak var ownernameTF: UITextField!
    @IBOutlet weak var conatctTF: UITextField!
    @IBOutlet weak var date: UIDatePicker!
    @IBOutlet weak var activityIndicator: NVActivityIndicatorView!
    
    let db = Firestore.firestore()
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
    }
    
    func setupUI() {
        // Sets the maximum date to today so they can't select a future opening date
        date.maximumDate = Date()
    }
    
    @IBAction func savetapped(_ sender: Any) {
        // 1. Validate Inputs
        guard let shopName = shopNameTf.text, !shopName.isEmpty
        else {
            showAlert(message: "Please fill the shop name field.")
            return
        }
        
        // 2. Get Current User ID
        guard let userId = Auth.auth().currentUser?.uid else {
            showAlert(message: "User session expired. Please log in again.")
            return
        }
        self.activityIndicator.startAnimating()
        let ownerName = (ownernameTF.text?.isEmpty ?? true) ? "No Name" : ownernameTF.text!
        let contact = (conatctTF.text?.isEmpty ?? true) ? "0000 000000" : conatctTF.text!
        
        // 3. Prepare Data
        let shopData: [String: Any] = [
            "shopName": shopName,
            "ownerName": ownerName ,
            "contact": contact,
            "openingDate": Timestamp(date: date.date),
            "owner_id": userId,
            "createdAt": FieldValue.serverTimestamp()
        ]
        
   
        db.collection("ShopDetails").addDocument(data: shopData) { [weak self] error in
            
            self?.activityIndicator.stopAnimating()
            
            if let err = error {
                self?.showAlert(message: "Error saving data: \(err.localizedDescription)")
            } else {
                self?.dismiss(animated: true, completion: nil)
            }
            
        }
    }
    
    // MARK: - Helpers
    
    func showAlert(message: String) {
        let alert = UIAlertController(title: "Alert", message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
    
  
    
    @IBAction func backTapped(_ sender: Any) {
        self.dismiss(animated: true, completion: nil)
    }
}
