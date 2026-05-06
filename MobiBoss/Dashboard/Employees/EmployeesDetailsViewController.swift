//
//  EditEmployeesViewController.swift
//  MobiBoss
//
//  Created by Moin Janjua on 07/02/2026.
//

import UIKit
import FirebaseFirestore
import FirebaseAuth

class EmployeesDetailsViewController: UIViewController, UITextFieldDelegate {

    @IBOutlet weak var nameLabel: UILabel!
    @IBOutlet weak var categoryLabel: UILabel!
    @IBOutlet weak var shareLabel: UILabel!
    @IBOutlet weak var contactLabel: UILabel!
    @IBOutlet weak var dateLabel: UILabel!
    
    @IBOutlet weak var payView: UIView!
    @IBOutlet weak var payAmoiuntTF: UITextField!
    @IBOutlet weak var reminderTF: UITextField!
    @IBOutlet weak var employeelb: UILabel!
    @IBOutlet weak var totalAmountpaidlb: UILabel!
    @IBOutlet weak var balanceAmountlb: UILabel!
    @IBOutlet weak var paymentDaetLb: UITextField!
    
    var selectedEmployee: Employee?
    let db = Firestore.firestore()
    var employeeListener: ListenerRegistration?
    let datePicker = UIDatePicker()
    var selectedPaymentDate = Date()
    
    var totalEarned: Double = 0.0
    var totalPaid: Double = 0.0

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupDatePicker()
        observeEmployeeDetails()
        fetchEmployeeFinancials()
    }
    
    func setupDatePicker() {
            paymentDaetLb.delegate = self
            datePicker.datePickerMode = .dateAndTime
            if #available(iOS 14, *) {
                datePicker.preferredDatePickerStyle = .wheels
            }

            // Set the inputView of the text field to the date picker
            paymentDaetLb.inputView = datePicker

            // Add a Toolbar with a Done button
            let toolbar = UIToolbar()
            toolbar.sizeToFit()
            let doneBtn = UIBarButtonItem(title: "Done", style: .plain, target: self, action: #selector(donePickerTapped))
            let flexSpace = UIBarButtonItem(barButtonSystemItem: .flexibleSpace, target: nil, action: nil)
            toolbar.setItems([flexSpace, doneBtn], animated: true)
            
            paymentDaetLb.inputAccessoryView = toolbar
            
            // Set initial text to current date
            updatePaymentDateLabel(date: Date())
        }
    
 
    @objc func donePickerTapped() {
            selectedPaymentDate = datePicker.date
            updatePaymentDateLabel(date: selectedPaymentDate)
            self.view.endEditing(true)
        }

        func updatePaymentDateLabel(date: Date) {
            let formatter = DateFormatter()
            formatter.dateFormat = "dd-MMM-yyyy hh:mm a"
            paymentDaetLb.text = formatter.string(from: date)
        }

    // Clean up the listener when the screen is closed
    deinit {
        employeeListener?.remove()
    }
    
    
    func fetchEmployeeFinancials() {
        guard let technicianId = selectedEmployee?.id else { return }

        // ONLY fetch from EmployeePayments.
        // This collection already has the +5000 (Advance) and the -250 (Earnings)
        db.collection("EmployeePayments")
            .whereField("employeeId", isEqualTo: technicianId)
            .addSnapshotListener { [weak self] (snapshot, error) in
                guard let self = self, let docs = snapshot?.documents else { return }
                
                // Summing everything directly: (5000) + (-250) + (-250) = 4500
                let runningBalance = docs.compactMap { $0.data()["amountPaid"] as? Double }.reduce(0, +)
                
                DispatchQueue.main.async {
                    self.updateUIWithBalance(balance: runningBalance)
                }
            }
    }
    
    func updateUIWithBalance(balance: Double) {
        if balance > 0 {
            // The employee has extra money from you
            self.balanceAmountlb.text = String(format: "Advance: %.0f PKR", balance)
            self.balanceAmountlb.textColor = .systemBlue
        } else if balance < 0 {
            // You still need to pay the employee for their work
            self.balanceAmountlb.text = String(format: "To Pay: %.0f PKR", abs(balance))
            self.balanceAmountlb.textColor = .systemRed
        } else {
            // Everything is 0
            self.balanceAmountlb.text = "All Clear: 0 PKR"
            self.balanceAmountlb.textColor = .systemGreen
        }
    }

    func updateBalanceUI() {
        DispatchQueue.main.async {
            guard let employee = self.selectedEmployee else { return }
            
            // 1. Expected Total (Profit from jobs)
            let expectedTotal = (employee.category == "Fixed Monthly Salary") ? (Double(employee.shareValue) ?? 0.0) : self.totalEarned
            
            // 2. FIX: Add totalPaid because Earnings are already saved as negative in your DB
            // If totalPaid contains -250 (earnings) and +250 (cash given), it will equal 0.
            let balance = expectedTotal + self.totalPaid
            
            // 3. Update the label logic based on the new sum
            if balance < 0 {
                // Negative: They have earned more than you have paid them (You owe them)
                self.balanceAmountlb.text = String(format: "Amount to Pay: %.2f PKR", abs(balance))
                self.balanceAmountlb.textColor = .systemRed
            } else if balance > 0 {
                // Positive: You have paid them more than they earned (Advance)
                self.balanceAmountlb.text = String(format: "Advance: %.2f PKR", balance)
                self.balanceAmountlb.textColor = .systemBlue
            } else {
                self.balanceAmountlb.text = "Settled: 0.00 PKR"
                self.balanceAmountlb.textColor = .systemGreen
            }
        }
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
        payView.isHidden = true
        
        // Hide these because you only want to see the balanceAmountlb
        totalAmountpaidlb.isHidden = true
        employeelb.isHidden = true
        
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
    
   
    @IBAction func payViewBtnTapped(_ sender: Any) {
        payView.isHidden = !payView.isHidden
        if !payView.isHidden {
            payAmoiuntTF.becomeFirstResponder() // Open keyboard automatically
        }
    }
    
    
    @IBAction func payBtnTapped(_ sender: Any) {
        guard let amountString = payAmoiuntTF.text,
              let amountDouble = Double(amountString),
              amountDouble > 0 else {
            showAlert(title: "Invalid Amount", message: "Please e   nter a valid amount.")
            return
        }
        
        guard let employee = selectedEmployee else { return }
        
        // 1. Determine what the employee is supposed to be paid this month
        var expectedEarnings: Double = 0.0
        
        if employee.category == "Fixed Monthly Salary" {
            // Use the fixed salary from shareValue
            expectedEarnings = Double(employee.shareValue) ?? 0.0
        } else {
            // Use the dynamically calculated profit from repair jobs
            expectedEarnings = totalEarned
        }
        
        // 2. Calculate current debt (Expected - what we already paid this month)
        let currentBalance = expectedEarnings - totalPaid
        
        // 3. Calculate remaining balance after this specific payment
        // If amountDouble is higher than currentBalance, this becomes negative (Advance)
        let remainingBalance = currentBalance - amountDouble
        
        let employeeId = employee.id
        guard let currentOwnerId = Auth.auth().currentUser?.uid else { return }
        let noteText = reminderTF.text ?? ""
        let finalNote = noteText.isEmpty ? (remainingBalance < 0 ? "Salary Payment" : "Advance") : noteText
        // 4. Prepare data for Firestore
        let paymentData: [String: Any] = [
            "owner_id": currentOwnerId,
            "employeeId": employeeId,
            "employeeName": employee.name,
            "amountPaid": amountDouble,
            "totalOwedAtTime": currentBalance,
            "remainingBalance": remainingBalance,
            "category": employee.category, // To track if this was a fixed or share-based payment
            "note":finalNote,
            "date": Timestamp(date: selectedPaymentDate)
        ]

        db.collection("EmployeePayments").addDocument(data: paymentData) { [weak self] error in
            if let err = error {
                print("Payment Error: \(err.localizedDescription)")
            } else {
                DispatchQueue.main.async {
                    self?.ViewCloseTapped(sender)
                    self?.dismiss(animated: true)
                }
            }
        }
    }
    
    
    func textField(_ textField: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
            if textField == paymentDaetLb {
                return false // 🛑 Prevents manual typing/pasting
            }
            return true
        }
    
    override func canPerformAction(_ action: Selector, withSender sender: Any?) -> Bool {
        if paymentDaetLb.isFirstResponder {
            return false
        }
        return super.canPerformAction(action, withSender: sender)
    }
    
    @IBAction func ViewCloseTapped(_ sender: Any) {
        self.payAmoiuntTF.text = ""
            self.payAmoiuntTF.text = ""
            self.reminderTF.text = ""
            self.payView.isHidden = true
            self.view.endEditing(true)
        }
    
    
    @IBAction func employeeHistoryTapped(_ sender: Any) {
        let storyBoard = UIStoryboard(name: "Main", bundle: nil)
        let vc = storyBoard.instantiateViewController(withIdentifier: "EmployeesHistoryViewController") as! EmployeesHistoryViewController
        vc.selectedEmployeeId = selectedEmployee?.id
        vc.selectedEmployeeName = selectedEmployee?.name
        vc.modalTransitionStyle = .crossDissolve
        vc.modalPresentationStyle = .fullScreen
        self.present(vc, animated: true, completion: nil)
    }
}
