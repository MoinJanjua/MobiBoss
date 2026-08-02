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
    
    // Live running balance for this employee = sum of every EmployeePayments.amountPaid.
    //   positive  -> owner has paid MORE than the employee is owed  => Advance
    //   negative  -> owner still owes the employee                   => Balance (To Pay)
    //   zero      -> settled / level
    var currentBalance: Double = 0.0

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupDatePicker()
        observeEmployeeDetails()
        // For salaried staff, make sure every month's salary has been booked as
        // "owed" before we read the balance. Safe/idempotent to call every time.
        ensureSalaryAccruals()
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

        // ONLY fetch from EmployeePayments. This collection holds:
        //   + cash the owner paid out          (positive amountPaid)
        //   - money owed to the employee        (negative amountPaid: job earnings + monthly salary due)
        db.collection("EmployeePayments")
            .whereField("employeeId", isEqualTo: technicianId)
            .addSnapshotListener { [weak self] (snapshot, error) in
                guard let self = self, let docs = snapshot?.documents else { return }

                // e.g. paid 5000, earned/owed -250 -250  ->  balance 4500 (advance)
                let runningBalance = docs.compactMap { $0.data()["amountPaid"] as? Double }.reduce(0, +)

                self.currentBalance = runningBalance
                DispatchQueue.main.async {
                    self.updateUIWithBalance(balance: runningBalance)
                }
            }
    }

    func updateUIWithBalance(balance: Double) {
        // Round to whole PKR to avoid tiny floating-point residue showing as a
        // stray "Balance: 0 PKR" when things are actually settled.
        let rounded = (balance).rounded()

        if rounded > 0 {
            // Owner has paid the employee more than they are owed.
            self.balanceAmountlb.text = String(format: "Advance: %.0f PKR", rounded)
            self.balanceAmountlb.textColor = .systemBlue
        } else if rounded < 0 {
            // Owner still owes the employee (unpaid salary / earnings).
            self.balanceAmountlb.text = String(format: "Balance (To Pay): %.0f PKR", abs(rounded))
            self.balanceAmountlb.textColor = .systemRed
        } else {
            self.balanceAmountlb.text = "Settled: 0 PKR"
            self.balanceAmountlb.textColor = .systemGreen
        }
    }

    // MARK: - Monthly Salary Accrual
    // Fixed-salary employees never get per-job earning entries, so their salary
    // must be booked as "owed" once per month (on the 1st). This creates one
    // -salary record for every month from the join month up to the current
    // month that doesn't already have one. Deterministic doc IDs make it safe
    // to call on every screen load without creating duplicates.
    func ensureSalaryAccruals() {
        guard let employee = selectedEmployee,
              employee.category == "Fixed Monthly Salary",
              let ownerID = Auth.auth().currentUser?.uid else { return }

        let salary = Double(employee.shareValue) ?? 0.0
        guard salary > 0 else { return }

        let calendar = Calendar.current
        guard let startMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: employee.joinDate)),
              let currentMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: Date())) else { return }

        let keyFormatter = DateFormatter()
        keyFormatter.dateFormat = "yyyy_MM"
        let monthNameFormatter = DateFormatter()
        monthNameFormatter.dateFormat = "MMMM yyyy"

        // Fetch existing rows once: figure out which months are already booked
        // and where the running balance currently stands.
        db.collection("EmployeePayments")
            .whereField("employeeId", isEqualTo: employee.id)
            .getDocuments { [weak self] (snapshot, error) in
                guard let self = self else { return }
                let docs = snapshot?.documents ?? []

                var accruedKeys = Set<String>()
                for doc in docs {
                    let data = doc.data()
                    if (data["type"] as? String) == "Salary Due",
                       let ts = data["date"] as? Timestamp {
                        accruedKeys.insert(keyFormatter.string(from: ts.dateValue()))
                    }
                }

                var runningBalance = docs.compactMap { $0.data()["amountPaid"] as? Double }.reduce(0, +)

                let batch = self.db.batch()
                var didAdd = false
                var cursor = startMonth

                while cursor <= currentMonth {
                    let key = keyFormatter.string(from: cursor)
                    if !accruedKeys.contains(key) {
                        let before = runningBalance
                        runningBalance -= salary

                        let docId = "salary_\(employee.id)_\(key)"
                        let ref = self.db.collection("EmployeePayments").document(docId)
                        let record: [String: Any] = [
                            "owner_id": ownerID,
                            "employeeId": employee.id,
                            "employeeName": employee.name,
                            "amountPaid": -salary,               // salary becomes money owed
                            "note": "Salary Due - \(monthNameFormatter.string(from: cursor))",
                            "date": Timestamp(date: cursor),      // 1st of that month
                            "type": "Salary Due",
                            "category": employee.category,
                            "totalOwedAtTime": before,
                            "remainingBalance": runningBalance
                        ]
                        batch.setData(record, forDocument: ref)
                        didAdd = true
                    }

                    guard let next = calendar.date(byAdding: .month, value: 1, to: cursor) else { break }
                    cursor = next
                }

                if didAdd {
                    batch.commit { err in
                        if let err = err {
                            print("Salary accrual error: \(err.localizedDescription)")
                        }
                        // The live listener in fetchEmployeeFinancials picks up the
                        // new rows automatically and refreshes the balance label.
                    }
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
        guard let currentOwnerId = Auth.auth().currentUser?.uid else { return }

        // 1. Start from the REAL running balance (sum of every EmployeePayments
        //    row), not a re-derived guess. This keeps the history snapshot in
        //    sync with the balance label the user sees.
        let balanceBefore = self.currentBalance

        // 2. A manual payment is cash paid OUT to the employee (positive entry).
        //    If it exceeds what we owe, the balance goes positive => Advance.
        let balanceAfter = balanceBefore + amountDouble

        // 3. Auto-note describes the effect of this payment (user can override).
        let noteText = reminderTF.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let autoNote: String
        if balanceAfter.rounded() > 0 {
            autoNote = "Advance Payment"
        } else if balanceAfter.rounded() == 0 {
            autoNote = "Full Settlement"
        } else {
            autoNote = "Partial Payment"
        }
        let finalNote = noteText.isEmpty ? autoNote : noteText

        // 4. Prepare data for Firestore
        let paymentData: [String: Any] = [
            "owner_id": currentOwnerId,
            "employeeId": employee.id,
            "employeeName": employee.name,
            "amountPaid": amountDouble,
            "totalOwedAtTime": balanceBefore,
            "remainingBalance": balanceAfter,
            "category": employee.category, // To track if this was a fixed or share-based payment
            "type": "Payment",
            "note": finalNote,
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
