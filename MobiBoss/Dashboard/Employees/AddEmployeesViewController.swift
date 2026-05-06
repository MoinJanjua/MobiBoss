//
//  AddEmployeesViewController.swift
//  MobiBoss
//
//  Created by Moin Janjua on 03/02/2026.
//
import UIKit
import FirebaseFirestore
import FirebaseAuth
import NVActivityIndicatorView

class AddEmployeesViewController: UIViewController {
    
    @IBOutlet weak var nameTf: UITextField!
    @IBOutlet weak var categoryTf: DropDown!
    @IBOutlet weak var shareTf: DropDown!
    @IBOutlet weak var conatctTf: UITextField!
    @IBOutlet weak var fixjobTF: UITextField!
    @IBOutlet weak var date: UIDatePicker!
    @IBOutlet weak var activityIndicator: NVActivityIndicatorView!
    @IBOutlet weak var submitbtn: UIButton!

    let db = Firestore.firestore()
    var employeeToEdit: Employee?
    
    override func viewDidLoad() {
        super.viewDidLoad()
        activityIndicator.isHidden = true
        setupDropDowns()
        
        if let employee = employeeToEdit {
            setupEditMode(with: employee)
        } else {
            // Default state for new employee
            submitbtn.setTitle("Save Records", for: .normal)
            fixjobTF.isHidden = true
        }
    }
    
    func setupEditMode(with employee: Employee) {
        nameTf.text = employee.name
        categoryTf.text = employee.category
        conatctTf.text = employee.contact
        date.date = employee.joinDate
        submitbtn.setTitle("Update Records", for: .normal)
        
        if employee.category == "Percentage (Profit Share)" {
            shareTf.text = "\(employee.shareValue)%" // Add % back for display if needed
            shareTf.isHidden = false
            fixjobTF.isHidden = true
        } else {
            // This covers both "Job Based" and "Monthly Salary"
            fixjobTF.text = employee.shareValue
            shareTf.isHidden = true
            fixjobTF.isHidden = false
            
            // Update placeholder based on category
            fixjobTF.placeholder = (employee.category == "Fixed Monthly Salary") ? "Enter Monthly Salary (PKR)" : "Enter Fixed Rate (PKR)"
        }
    }
    func setupDropDowns()
    {
        categoryTf.optionArray = ["Percentage (Profit Share)", "Job Based (Fixed)", "Fixed Monthly Salary"]
        categoryTf.placeholder = "Select Category"
        categoryTf.didSelect { (selectedText, index, id) in
            self.updateShareOptions(for: selectedText)
        }
    }
    
    func updateShareOptions(for category: String) {
        shareTf.text = ""
        fixjobTF.text = ""
        
        switch category {
        case "Percentage (Profit Share)":
            shareTf.optionArray = ["10%", "20%","25%", "30%","35%", "40%","45%", "50%","55%", "60%","65%","70%","75%"]
            shareTf.isHidden = false
            fixjobTF.isHidden = true
            
        case "Job Based (Fixed)":
            shareTf.isHidden = true
            fixjobTF.isHidden = false
            fixjobTF.placeholder = "Enter Fixed Rate per Job (PKR)"
            fixjobTF.keyboardType = .numberPad
            
        case "Fixed Monthly Salary":
            shareTf.isHidden = true
            fixjobTF.isHidden = false
            fixjobTF.placeholder = "Enter Monthly Salary (PKR)"
            fixjobTF.keyboardType = .numberPad
            
        default:
            break
        }
    }
    
    @IBAction func savetapped(_ sender: Any) {
        // 1. Basic validation
        guard let name = nameTf.text, !name.isEmpty,
              let category = categoryTf.text, !category.isEmpty else {
            showAlert(title: "Required", message: "Please fill Name and Category.")
            return
        }

        // 2. Determine which share value to take
        var finalShareValue = ""
        if category == "Percentage (Profit Share)" {
            finalShareValue = shareTf.text ?? ""
        } else {
            finalShareValue = fixjobTF.text ?? ""
        }

        // 3. Final validation for share
        guard !finalShareValue.isEmpty else {
            showAlert(title: "Required", message: "Please enter the share percentage or fixed rate.")
            return
        }

        // Clean data (Remove % symbol if it exists)
        finalShareValue = finalShareValue.replacingOccurrences(of: "%", with: "")

        saveEmployeeToFirebase(name: name, category: category, share: finalShareValue)
    }
    
    func saveEmployeeToFirebase(name: String, category: String, share: String) {
        guard let ownerID = Auth.auth().currentUser?.uid else { return }
        self.activityIndicator.startAnimating()
        
        let employeeData: [String: Any] = [
            "name": name,
            "category": category,
            "share_value": share,
            "contact": conatctTf.text ?? "",
            "join_date": Timestamp(date: date.date),
            "owner_id": ownerID
        ]

        let collectionRef = db.collection("Employees")
        
        let completion: (Error?) -> Void = { error in
            self.activityIndicator.stopAnimating()
            if let err = error {
                self.showAlert(title: "Error", message: err.localizedDescription)
            } else {
                self.dismiss(animated: true)
            }
        }

        if let id = employeeToEdit?.id {
            collectionRef.document(id).setData(employeeData, merge: true, completion: completion)
        } else {
            collectionRef.addDocument(data: employeeData, completion: completion)
        }
    }

    @IBAction func backbtntapped(_ sender: Any) {
        self.dismiss(animated: true, completion: nil)
    }
}
