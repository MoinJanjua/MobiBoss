//
//  AddPartsViewController.swift
//  MobiBoss
//
//  Created by Moin Janjua on 04/02/2026.
//

import UIKit
import FirebaseFirestore
import FirebaseAuth
import NVActivityIndicatorView

class AddPartsViewController: UIViewController {

    @IBOutlet weak var partNameTf: UITextField!
    @IBOutlet weak var shopNameDD: DropDown!
    @IBOutlet weak var costTf: UITextField!
    @IBOutlet weak var sourceType: DropDown!
    @IBOutlet weak var purchaserDropDown: DropDown!
    @IBOutlet weak var statusType: DropDown!
    @IBOutlet weak var datePicker: UIDatePicker!
    @IBOutlet weak var saveBtn: UIButton!
    @IBOutlet weak var activityIndicator: NVActivityIndicatorView!

    let db = Firestore.firestore()
    var partToEdit: Part? // If not nil, we are editing
    var shopsList: [String] = []
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupDropDowns()
        fetchRealStaff() // Replace dummy data with real staff
        fetchShops()
        if let part = partToEdit {
            setupEditMode(with: part)
        }
        
 
        costTf?.keyboardType = .decimalPad
        costTf?.delegate = self // This is important for the next step
            

    }
    
    
    func fetchShops() {
            guard let ownerID = Auth.auth().currentUser?.uid else { return }
            
            db.collection("ShopDetails").whereField("owner_id", isEqualTo: ownerID).getDocuments { (snapshot, error) in
                if let docs = snapshot?.documents {
                    // Get all shop names from the documents
                    self.shopsList = docs.compactMap { $0.data()["shopName"] as? String }
                    
                    DispatchQueue.main.async {
                        self.shopNameDD.optionArray = self.shopsList
                    }
                }
            }
        }

    func setupEditMode(with part: Part) {
            partNameTf.text = part.partName
            sourceType.text = part.source
            shopNameDD.text = part.shopName
            costTf.text = "\(part.cost)"
            purchaserDropDown.text = part.purchaser
            statusType.text = part.status
            datePicker.date = part.date
            saveBtn.setTitle("Update Part", for: .normal)
        }

    func fetchRealStaff() {
            guard let ownerID = Auth.auth().currentUser?.uid else { return }
            
            db.collection("Employees").whereField("owner_id", isEqualTo: ownerID).getDocuments { (snapshot, error) in
                var staffList = ["Owner"]
                
                if let docs = snapshot?.documents {
                    let names = docs.compactMap { $0.data()["name"] as? String }
                    staffList.append(contentsOf: names)
                }
                
                DispatchQueue.main.async {
                    self.purchaserDropDown.optionArray = staffList
                }
            }
        }

    func setupDropDowns() {
            sourceType.optionArray = ["Internal Stock", "External Shop"]
            sourceType.placeholder = "Select Source"
            
            sourceType.didSelect { (selectedText, index, id) in
                let isInternal = selectedText == "Internal Stock"
                
                if isInternal {
                    self.shopNameDD.text = "Internal Inventory"
                    self.shopNameDD.isEnabled = false
                    self.shopNameDD.alpha = 0.5
                } else {
                    self.shopNameDD.text = ""
                    self.shopNameDD.isEnabled = true
                    self.shopNameDD.alpha = 1.0
                    self.shopNameDD.placeholder = "Select Shop"
                }
            }

            statusType.optionArray = ["Paid", "Unpaid","Return"]
            statusType.placeholder = "Payment Status"
        }
    @IBAction func saveBtnTapped(_ sender: Any) {
        guard let name = partNameTf.text, !name.isEmpty,
                      let source = sourceType.text, !source.isEmpty,
            
                      let costStr = costTf.text, let cost = Double(costStr),
                      let ownerID = Auth.auth().currentUser?.uid else {
                    alertUser(message: "Please fill all fields correctly.")
                    return
                }
        
        let shopName = ( shopNameDD.text?.isEmpty ?? true) ? "No Name" :  shopNameDD.text!

        self.activityIndicator.startAnimating()
        self.activityIndicator.startAnimating()
                let partData: [String: Any] = [
                    "partName": name,
                    "source": source,
                    "shopName": shopName,
                    "cost": cost,
                    "purchaser": purchaserDropDown.text ?? "Owner",
                    "status": statusType.text ?? "Unpaid",
                    "date": Timestamp(date: datePicker.date),
                    "owner_id": ownerID
                ]

        if let id = partToEdit?.id {
            // Update Existing
            db.collection("Parts").document(id).setData(partData, merge: true) { error in
                self.handleFirebaseResponse(error: error)
            }
        } else {
            // Save New
            db.collection("Parts").addDocument(data: partData) { error in
                self.handleFirebaseResponse(error: error)
            }
        }
    }

    func handleFirebaseResponse(error: Error?) {
        self.activityIndicator.stopAnimating()
        if let err = error {
            alertUser(message: "Error: \(err.localizedDescription)")
        } else {
            self.dismiss(animated: true)
        }
    }

    @IBAction func backBtnTapped(_ sender: Any) {
        self.dismiss(animated: true)
    }
    
    func alertUser(message: String) {
        let alert = UIAlertController(title: "MobiBoss", message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
    
    
    
}

extension AddPartsViewController: UITextFieldDelegate {
    func textField(_ textField: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
        
        // Allow the backspace
        if string.isEmpty { return true }
        
        // Check if the specific text fields are being edited
        if textField == costTf {
            
            // Allow only numbers and a single decimal point
            let allowedCharacters = CharacterSet(charactersIn: "0123456789.")
            let characterSet = CharacterSet(charactersIn: string)
            
            // Check if user is trying to add a second decimal point
            if string == "." && (textField.text?.contains(".") ?? false) {
                return false
            }
            
            return allowedCharacters.isSuperset(of: characterSet)
        }
        return true
    }
}
