//
//  PurchaseListViewController.swift
//  MobiBoss
//
//  Created by Moin Janjua on 24/02/2026.
//

import UIKit
import FirebaseFirestore
import FirebaseAuth

class PurchaseListViewController: UIViewController {

    @IBOutlet weak var tableView: UITableView!
    @IBOutlet weak var nodataImage: UIImageView!
    @IBOutlet weak var FromdateTF: UITextField!
    @IBOutlet weak var TodateTF: UITextField!
    @IBOutlet weak var segmentedctrl: UISegmentedControl!
    @IBOutlet weak var totalpaidAmount: UILabel!
    @IBOutlet weak var totalUnpaidamount: UILabel!
    @IBOutlet weak var payView: UIView!
    @IBOutlet weak var payAmoiuntTF: UITextField!
    @IBOutlet weak var reminderTF: UITextField!
    
    
    // MARK: - Variables
    var selectedShopId: String?     // Pass this from the Shop List screen
    var selectedShopName: String?   // Pass this to display in cells
    var purchases: [PurchaseItem] = []
    let db = Firestore.firestore()
    
    let fromDatePicker = UIDatePicker()
    let toDatePicker = UIDatePicker()
    var snapshotListener: ListenerRegistration?
    var payments: [ShopPayment] = []
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupTableView()
        setupDatePickers()
        setDefaultDates()
        fetchPurchases()
        fetchPayments()
        payView.isHidden = true
    }
    
    private func updateTotalLabels() {
        // 1. Calculate how much has been paid directly on individual items
        let directlyPaidTotal = purchases
            .filter { $0.status.lowercased() == "paid" }
            .reduce(0) { $0 + $1.itemCost }

        // 2. The Debt Pool: Items waiting to be cleared by Lump Sums
        let unpaidItemsPool = purchases
            .filter { $0.status.lowercased() == "unpaid" }
            .reduce(0) { $0 + $1.itemCost }
        
        // 3. The Lump Sum Pool: Payments from your new History subcollection
        let totalLumpSumPaid = payments.reduce(0) { $0 + $1.amount }
        
        // 4. Final Remaining Debt
        let remainingDebt = unpaidItemsPool - totalLumpSumPaid
        let displayDue = remainingDebt > 0 ? remainingDebt : 0.0
        
        // 5. Update UI
        // totalpaidAmount: Shows what was paid directly + what was paid via lump sum
        let combinedPaid = directlyPaidTotal + totalLumpSumPaid
        self.totalpaidAmount.text = "Total Paid: PKR \(combinedPaid)"
        
        // totalUnpaidamount: Shows only what is truly left to pay
        self.totalUnpaidamount.text = "Due: PKR \(displayDue)"
       
    }
    
    private func fetchPayments() {
        guard let shopId = selectedShopId else { return }
        
        db.collection("ShopDetails").document(shopId).collection("Payments")
            .addSnapshotListener { (snapshot, error) in
                guard let docs = snapshot?.documents else { return }
                
                self.payments = docs.compactMap { doc in
                    let data = doc.data()
                    return ShopPayment(
                        id: doc.documentID,
                        amount: data["amount"] as? Double ?? 0.0,
                        date: (data["date"] as? Timestamp)?.dateValue() ?? Date(), note: ""
                    )
                }
                self.updateTotalLabels()
            }
    }
    
    
    private func setupDatePickers() {
            // Configure DatePickers to show Calendar style
            fromDatePicker.datePickerMode = .date
            toDatePicker.datePickerMode = .date
            if #available(iOS 14, *) {
                fromDatePicker.preferredDatePickerStyle = .wheels
                toDatePicker.preferredDatePickerStyle = .wheels
            }

            // Set as input views
            FromdateTF.inputView = fromDatePicker
            TodateTF.inputView = toDatePicker

            // Create a Toolbar with a "Done" button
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
            fetchPurchases() // Refresh data with new dates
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
            
            // Current date
            toDatePicker.date = now
            let formatter = DateFormatter()
            formatter.dateFormat = "dd-MM-yyyy"
            TodateTF.text = formatter.string(from: now)
        }
    
    
    private func setupTableView() {
        tableView.delegate = self
        tableView.dataSource = self
        tableView.separatorStyle = .none // Since you use a bgView for cards
    }
    
    
    private func fetchPurchases() {
            guard let shopId = selectedShopId, let ownerId = Auth.auth().currentUser?.uid else { return }
            
            snapshotListener?.remove()

            let calendar = Calendar.current
            let startDate = calendar.startOfDay(for: fromDatePicker.date)
            let endDate = calendar.date(bySettingHour: 23, minute: 59, second: 59, of: toDatePicker.date) ?? toDatePicker.date

            // Base Query
            var query: Query = db.collection("ShopDetails").document(shopId).collection("Purchases")
                .whereField("owner_id", isEqualTo: ownerId)
                .whereField("date", isGreaterThanOrEqualTo: Timestamp(date: startDate))
                .whereField("date", isLessThanOrEqualTo: Timestamp(date: endDate))

            // Segment Filtering Logic
            // Index 0 = All, Index 1 = Paid, Index 2 = Unpaid
            if segmentedctrl.selectedSegmentIndex == 1 {
                query = query.whereField("status", isEqualTo: "paid")
            } else if segmentedctrl.selectedSegmentIndex == 2 {
                query = query.whereField("status", isEqualTo: "unpaid")
            }

            snapshotListener = query.addSnapshotListener { (snapshot, error) in
                if let error = error {
                    print("Error: \(error.localizedDescription)")
                    return
                }
                
                guard let docs = snapshot?.documents else {
                    self.purchases.removeAll()
                    self.tableView.reloadData()
                    return
                }
                
                self.purchases = docs.compactMap { doc -> PurchaseItem? in
                    let data = doc.data()
                    return PurchaseItem(
                        id: doc.documentID,
                        itemName: data["itemName"] as? String ?? "",
                        itemCost: data["itemCost"] as? Double ?? 0.0,
                        status: data["status"] as? String ?? "unpaid",
                        date: (data["date"] as? Timestamp)?.dateValue() ?? Date(),
                        shopName: self.selectedShopName ?? "Shop"
                    )
                }
                
                self.purchases.sort(by: { $0.date > $1.date })
                self.nodataImage.isHidden = !self.purchases.isEmpty
                self.updateTotalLabels()
                self.tableView.reloadData()
            }
        }
    
    
    // MARK: - Delete Logic
        
        func confirmDelete(at indexPath: IndexPath) {
            let purchase = purchases[indexPath.row]
            
            let alert = UIAlertController(title: "Delete Record",
                                          message: "Are you sure you want to delete the record for \(purchase.itemName)?",
                                          preferredStyle: .actionSheet)
            
            alert.addAction(UIAlertAction(title: "Delete", style: .destructive, handler: { _ in
                self.deletePurchaseFromFirebase(purchaseId: purchase.id, at: indexPath)
            }))
            
            alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
            
            // Support for iPad
            if let popoverController = alert.popoverPresentationController {
                popoverController.sourceView = self.view
                popoverController.sourceRect = CGRect(x: self.view.bounds.midX, y: self.view.bounds.midY, width: 0, height: 0)
                popoverController.permittedArrowDirections = []
            }
            
            self.present(alert, animated: true)
        }

        private func deletePurchaseFromFirebase(purchaseId: String, at indexPath: IndexPath) {
            guard let shopId = selectedShopId else { return }
            
            // Path: ShopDetails > [shopId] > Purchases > [purchaseId]
            db.collection("ShopDetails").document(shopId).collection("Purchases").document(purchaseId).delete { error in
                if let error = error {
                    print("Error deleting document: \(error.localizedDescription)")
                    // Optional: Show error alert to user
                } else {
                    print("Purchase successfully deleted!")
                    // Note: The SnapshotListener will automatically handle the UI update/reload
                }
            }
        }
    
    
    func addLumpSumPayment(amount: Double) {
        guard let shopId = selectedShopId, let ownerId = Auth.auth().currentUser?.uid else { return }
        
        let reminderNotes = reminderTF.text
        
        let paymentData: [String: Any] = [
            "amount": amount,
            "date": Timestamp(date: Date()),
            "owner_id": ownerId,
            "note": reminderNotes ?? "Lump sum payment"
        ]
        
        db.collection("ShopDetails").document(shopId).collection("Payments").addDocument(data: paymentData) { [weak self] error in
            if let error = error {
                print("Error recording payment: \(error.localizedDescription)")
            } else {
                print("Payment recorded!")
                
                // 3. UI Cleanup on success
                DispatchQueue.main.async {
                    self?.payAmoiuntTF.text = ""
                    self?.payView.isHidden = true
                    self?.view.endEditing(true)
                    // The fetchPayments() listener we created earlier will
                    // automatically catch this new doc and update the labels!
                }
            }
        }
    }

  
    
    @IBAction func backBtnTapped(_ sender: Any) {
        self.dismiss(animated: true)
    }
    
    @IBAction func payViewBtnTapped(_ sender: Any) {
        payView.isHidden = !payView.isHidden
        if !payView.isHidden {
            payAmoiuntTF.becomeFirstResponder() // Open keyboard automatically
        }
    }
    
    @IBAction func payBtnTapped(_ sender: Any) {
        guard let amountString = payAmoiuntTF.text, let amountDouble = Double(amountString) else { return }
        
        // Recalculate debt pool
        let unpaidItemsPool = purchases.filter { $0.status.lowercased() == "unpaid" }.reduce(0) { $0 + $1.itemCost }
        let totalLumpSumPaid = payments.reduce(0) { $0 + $1.amount }
        let currentDebt = unpaidItemsPool - totalLumpSumPaid
        
        if currentDebt <= 0 {
            showAlert(title: "No Debt", message: "All unpaid items are already covered by your lump sum payments.")
            return
        }
        
        if amountDouble > currentDebt {
            showAlert(title: "Limit Exceeded", message: "You only owe PKR \(currentDebt). Please enter a smaller amount.")
            return
        }

        addLumpSumPayment(amount: amountDouble)
    }
    
    @IBAction func ViewCloseTapped(_ sender: Any) {
        self.payAmoiuntTF.text = ""
        self.payView.isHidden = true
        self.view.endEditing(true)
    }
    
    @IBAction func segmentChanged(_ sender: UISegmentedControl) {
            fetchPurchases() // Refresh query when user taps Paid or Unpaid
        }
    
    @IBAction func historyBtnTapped(_ sender: Any) {
        
        let storyBoard = UIStoryboard(name: "Main", bundle: nil)
        let loginVC = storyBoard.instantiateViewController(withIdentifier: "LumSumHistoryViewController") as! LumSumHistoryViewController
        loginVC.modalPresentationStyle = .fullScreen
        loginVC.selectedShopId = selectedShopId
        loginVC.modalTransitionStyle = .crossDissolve
        self.present(loginVC, animated: true, completion: nil)
        
    }
    
}

// MARK: - TableView Extensions
extension PurchaseListViewController: UITableViewDelegate, UITableViewDataSource {
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return purchases.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "cell", for: indexPath) as! PurchaseListTableViewCell
        
        let item = purchases[indexPath.row]
        cell.configure(with: item)
        
        cell.onDeleteTapped = { [weak self] in
                self?.confirmDelete(at: indexPath)
            }
        return cell
    }
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        140
    }
}
