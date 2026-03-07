//
//  EditEmployeesViewController.swift
//  MobiBoss
//
//  Created by Moin Janjua on 07/02/2026.
//

import UIKit
import FirebaseFirestore

class EmployeesDetailsViewController: UIViewController {

    @IBOutlet weak var nameLabel: UILabel!
    @IBOutlet weak var categoryLabel: UILabel!
    @IBOutlet weak var shareLabel: UILabel!
    @IBOutlet weak var contactLabel: UILabel!
    @IBOutlet weak var dateLabel: UILabel!
    
    var selectedEmployee: Employee?
    let db = Firestore.firestore()
    var employeeListener: ListenerRegistration?

    override func viewDidLoad() {
        super.viewDidLoad()
        // 1. Show initial data immediately
        setupUI()
        // 2. Start listening for real-time changes to THIS specific employee
        observeEmployeeDetails()
    }

    // Clean up the listener when the screen is closed
    deinit {
        employeeListener?.remove()
    }

    func observeEmployeeDetails() {
        guard let employeeID = selectedEmployee?.id else { return }

        // Listen only to this specific document
        employeeListener = db.collection("Employees").document(employeeID)
            .addSnapshotListener { [weak self] (documentSnapshot, error) in
                guard let self = self, let document = documentSnapshot, document.exists else {
                    print("Error or Document deleted")
                    return
                }

                let data = document.data() ?? [:]
                let name = data["name"] as? String ?? ""
                let category = data["category"] as? String ?? ""
                let share = data["share_value"] as? String ?? ""
                let contact = data["contact"] as? String ?? ""
                let timestamp = data["join_date"] as? Timestamp
                let dateValue = timestamp?.dateValue() ?? Date()

                // Update the local variable
                self.selectedEmployee = Employee(id: employeeID,
                                                name: name,
                                                category: category,
                                                shareValue: share,
                                                contact: contact,
                                                joinDate: dateValue)

                // Refresh the UI on the main thread
                DispatchQueue.main.async {
                    self.setupUI()
                }
            }
    }

    func setupUI() {
        guard let employee = selectedEmployee else { return }
        
        nameLabel.text = employee.name
        categoryLabel.text = employee.category
        
        let unit = employee.category.contains("Percentage") ? "%" : " PKR"
        shareLabel.text = "Rate: \(employee.shareValue)\(unit)"
        
        contactLabel.text = "Contact: \(employee.contact)"
        
        let formatter = DateFormatter()
        formatter.dateFormat = "dd MMMM yyyy"
        dateLabel.text = "Joined: \(formatter.string(from: employee.joinDate))"
    }

    @IBAction func backbtntapped(_ sender: Any) {
        self.dismiss(animated: true, completion: nil)
    }
    
    @IBAction func deletebtntapped(_ sender: Any) {
        guard let employeeID = selectedEmployee?.id else { return }
        
        let alert = UIAlertController(title: "Delete Employee", message: "Are you sure you want to remove \(selectedEmployee?.name ?? "this employee")?", preferredStyle: .actionSheet)
        
        alert.addAction(UIAlertAction(title: "Delete", style: .destructive, handler: { _ in
            self.db.collection("Employees").document(employeeID).delete { error in
                if let err = error {
                    print("Error: \(err.localizedDescription)")
                } else {
                    self.dismiss(animated: true, completion: nil)
                }
            }
        }))
        
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        self.present(alert, animated: true)
    }
    
    @IBAction func editbtntapped(_ sender: Any) {
        let storyBoard = UIStoryboard(name: "Main", bundle: nil)
        let editVC = storyBoard.instantiateViewController(withIdentifier: "AddEmployeesViewController") as! AddEmployeesViewController
        editVC.employeeToEdit = selectedEmployee
        editVC.modalTransitionStyle = .crossDissolve
        editVC.modalPresentationStyle = .fullScreen
        self.present(editVC, animated: true, completion: nil)
    }
    
   
}
