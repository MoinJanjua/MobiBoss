//
//  LumSumHistoryViewController.swift
//  MobiBoss
//
//  Created by Moin Janjua on 28/02/2026.
//

import UIKit
import FirebaseFirestore

class LumSumHistoryViewController: UIViewController {

    @IBOutlet weak var tv: UITableView!
    @IBOutlet weak var FromdateTF: UITextField!
    @IBOutlet weak var TodateTF: UITextField!
    
    // MARK: - Variables
    var selectedShopId: String?
    var payments: [ShopPayment] = []
    let db = Firestore.firestore()
    var snapshotListener: ListenerRegistration?
    
    let fromDatePicker = UIDatePicker()
    let toDatePicker = UIDatePicker()

    override func viewDidLoad() {
        super.viewDidLoad()
        setupTableView()
        setupDatePickers()
        setDefaultDates()
        fetchPaymentHistory() // Initial fetch with default dates
    }
    
    private func setupTableView() {
        tv.delegate = self
        tv.dataSource = self
    }

    // MARK: - Date Picker Setup
    private func setupDatePickers() {
        fromDatePicker.datePickerMode = .date
        toDatePicker.datePickerMode = .date
        if #available(iOS 14, *) {
            fromDatePicker.preferredDatePickerStyle = .wheels
            toDatePicker.preferredDatePickerStyle = .wheels
        }

        FromdateTF.inputView = fromDatePicker
        TodateTF.inputView = toDatePicker

        let toolbar = UIToolbar()
        toolbar.sizeToFit()
        let doneBtn = UIBarButtonItem(title: "Done", style: .plain, target: self, action: #selector(donePicker))
        toolbar.setItems([doneBtn], animated: true)
        
        FromdateTF.inputAccessoryView = toolbar
        TodateTF.inputAccessoryView = toolbar
    }

    @objc func donePicker() {
        let formatter = DateFormatter()
        formatter.dateFormat = "dd-MM-yyyy"
        
        FromdateTF.text = formatter.string(from: fromDatePicker.date)
        TodateTF.text = formatter.string(from: toDatePicker.date)
        
        self.view.endEditing(true)
        fetchPaymentHistory() // Refresh query when dates change
    }

    private func setDefaultDates() {
        let calendar = Calendar.current
        let now = Date()
        
        // 1st of current month
        let components = calendar.dateComponents([.year, .month], from: now)
        if let firstDay = calendar.date(from: components) {
            fromDatePicker.date = firstDay
            let formatter = DateFormatter()
            formatter.dateFormat = "dd-MM-yyyy"
            FromdateTF.text = formatter.string(from: firstDay)
        }
        
        toDatePicker.date = now
        let formatter = DateFormatter()
        formatter.dateFormat = "dd-MM-yyyy"
        TodateTF.text = formatter.string(from: now)
    }

    // MARK: - Fetch Logic
    private func fetchPaymentHistory() {
        guard let shopId = selectedShopId else { return }
        
        // Remove existing listener before creating a new one
        snapshotListener?.remove()

        let calendar = Calendar.current
        let startDate = calendar.startOfDay(for: fromDatePicker.date)
        let endDate = calendar.date(bySettingHour: 23, minute: 59, second: 59, of: toDatePicker.date) ?? toDatePicker.date
        
        // Filtered Query
        snapshotListener = db.collection("ShopDetails").document(shopId).collection("Payments")
            .whereField("date", isGreaterThanOrEqualTo: Timestamp(date: startDate))
            .whereField("date", isLessThanOrEqualTo: Timestamp(date: endDate))
            .addSnapshotListener { [weak self] (snapshot, error) in
                guard let docs = snapshot?.documents else {
                    print("Error: \(error?.localizedDescription ?? "Unknown")")
                    return
                }
                
                self?.payments = docs.compactMap { doc in
                    let data = doc.data()
                    return ShopPayment(
                        id: doc.documentID,
                        amount: data["amount"] as? Double ?? 0.0,
                        date: (data["date"] as? Timestamp)?.dateValue() ?? Date(),
                        note: data["note"] as? String ?? "Lum Sum Amount",
                        totalOwedAtTime: data["totalOwedAtTime"] as? Double ?? 0.0,
                        remainingBalance: data["remainingBalance"] as? Double ?? 0.0
                    )
                }
                
                // Since Firestore order(by:) might conflict with whereField filters
                // without an index, we sort locally for safety.
                self?.payments.sort(by: { $0.date > $1.date })
                
                DispatchQueue.main.async {
                    self?.tv.reloadData()
                }
            }
    }
    
    @IBAction func backBtnTapped(_ sender: Any) {
        self.dismiss(animated: true)
    }
    
    deinit {
        snapshotListener?.remove()
    }
}


extension LumSumHistoryViewController: UITableViewDelegate, UITableViewDataSource {
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return payments.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "cell", for: indexPath) as! LumSumHistoryTableViewCell
        
        let payment = payments[indexPath.row]
        
        let formatter = DateFormatter()
        formatter.dateFormat = "dd-MMM-yyyy hh:mm a"
        
        cell.amountlb.text = "PKR \(payment.amount)"
        cell.datelb.text = formatter.string(from: payment.date)
        cell.commentslb.text = "Note: \(payment.note)"
        
        // UPDATE YOUR NEW LABELS:
        cell.ownAmountAtTimelb.text = "PKR \(payment.totalOwedAtTime)"
        cell.balanceAmountlb.text = "PKR \(payment.remainingBalance)"
    
        
        return cell
    }
    
    func tableView(_ tableView: UITableView, commit editingStyle: UITableViewCell.EditingStyle, forRowAt indexPath: IndexPath) {
        if editingStyle == .delete {
            let payment = payments[indexPath.row]
            guard let shopId = selectedShopId else { return }
            
            // Use .alert here
            let alert = UIAlertController(title: "Delete Payment?",
                                          message: "This will remove the payment of PKR \(payment.amount). Your 'Remaining Due' balance will increase. Continue?",
                                          preferredStyle: .alert)
            
            // Use .destructive here to make the button text Red
            let deleteAction = UIAlertAction(title: "Delete", style: .destructive) { _ in
                self.db.collection("ShopDetails").document(shopId)
                    .collection("Payments").document(payment.id).delete { error in
                        if let error = error {
                            print("DEBUG: Error deleting payment: \(error.localizedDescription)")
                        } else {
                            print("DEBUG: Payment deleted successfully")
                        }
                    }
            }
            
            let cancelAction = UIAlertAction(title: "Cancel", style: .cancel)
            
            alert.addAction(deleteAction)
            alert.addAction(cancelAction)
            
            present(alert, animated: true)
        }
    }
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return 133 // Adjust based on your UI design
    }
}
