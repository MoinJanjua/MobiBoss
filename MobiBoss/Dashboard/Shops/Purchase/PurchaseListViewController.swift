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
    var allTimePurchases: [PurchaseItem] = []

    /// repairJobID -> deviceModel, for older purchase records saved before
    /// the device model was stored on the purchase document itself.
    private var deviceModelCache: [String: String] = [:]

    /// purchaseID -> the lump sum payment that was made right after that purchase.
    private var paymentStamps: [String: PurchasePaymentStamp] = [:]
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupTableView()
        setupDatePickers()
        setDefaultDates()
        fetchPurchases()
        fetchAllTimePurchases()
        fetchPayments()
        payView.isHidden = true
    }
    
    private func fetchAllTimePurchases() {
        guard let shopId = selectedShopId, let ownerId = Auth.auth().currentUser?.uid else { return }
        
        // Notice: No date filters here. Fetching EVERYTHING for this shop.
        db.collection("ShopDetails").document(shopId).collection("Purchases")
            .whereField("owner_id", isEqualTo: ownerId)
            .addSnapshotListener { [weak self] (snapshot, error) in
                guard let self = self, let docs = snapshot?.documents else { return }
                
                self.allTimePurchases = docs.compactMap { doc -> PurchaseItem? in
                    let data = doc.data()
                    return PurchaseItem(
                        id: doc.documentID,
                        itemName: data["itemName"] as? String ?? "",
                        itemCost: data["itemCost"] as? Double ?? 0.0,
                        status: data["status"] as? String ?? "Unpaid",
                        date: (data["date"] as? Timestamp)?.dateValue() ?? Date(),
                        shopName: self.selectedShopName ?? "Shop",
                        repairJobID: data["repairJobID"] as? String,
                        deviceModel: data["deviceModel"] as? String
                    )
                }
                // Recalculate labels whenever the all-time pool changes
                self.updateTotalLabels()
                self.rebuildPaymentStamps()
            }
    }
    
    private func updateTotalLabels() {
        // 1. Calculate how much has been paid directly (ALL TIME)
        let directlyPaidTotal = allTimePurchases
            .filter { $0.status.lowercased() == "paid" }
            .reduce(0) { $0 + $1.itemCost }

        // 2. The Debt Pool (ALL TIME UNPAID)
        let unpaidItemsPool = allTimePurchases
            .filter { $0.status.lowercased() == "unpaid" }
            .reduce(0) { $0 + $1.itemCost }
        
        // 3. The Lump Sum Pool (Already fetched globally in fetchPayments)
        let totalLumpSumPaid = payments.reduce(0) { $0 + $1.amount }
        
        // 4. Final Remaining Debt
        let remainingDebt = unpaidItemsPool - totalLumpSumPaid
        let displayDue = remainingDebt > 0 ? remainingDebt : 0.0
        
        // 5. Update UI
        DispatchQueue.main.async {
            let combinedPaid = directlyPaidTotal + totalLumpSumPaid
            self.totalpaidAmount.text = String(format: "Total Paid: PKR %.2f", combinedPaid)
            self.totalUnpaidamount.text = String(format: "Due: PKR %.2f", displayDue)
        }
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
                        date: (data["date"] as? Timestamp)?.dateValue() ?? Date(),
                        note: data["note"] as? String ?? "",
                        totalOwedAtTime: data["totalOwedAtTime"] as? Double ?? 0.0,
                        remainingBalance: data["remainingBalance"] as? Double ?? 0.0

                    )
                }
                self.updateTotalLabels()
                self.rebuildPaymentStamps()
            }
    }

    // MARK: - Last Payment Stamps

    /// Attaches every lump sum payment to the purchase that was the most recent
    /// one when that payment was made, so the list shows where each payment landed.
    private func rebuildPaymentStamps() {
        var grouped: [String: [ShopPayment]] = [:]
        let ordered = allTimePurchases.sorted(by: { $0.date < $1.date })

        if let earliest = ordered.first {
            for payment in payments {
                // Newest purchase that already existed when the shop was paid.
                let anchor = ordered.last(where: { $0.date <= payment.date }) ?? earliest
                grouped[anchor.id, default: []].append(payment)
            }
        }

        var stamps: [String: PurchasePaymentStamp] = [:]
        for (purchaseID, group) in grouped {
            guard let latest = group.max(by: { $0.date < $1.date }) else { continue }
            stamps[purchaseID] = PurchasePaymentStamp(
                amount: latest.amount,
                date: latest.date,
                remainingBalance: latest.remainingBalance,
                earlierPaymentsCount: group.count - 1
            )
        }

        paymentStamps = stamps
        applyPaymentStamps()
    }

    private func applyPaymentStamps() {
        for index in purchases.indices {
            purchases[index].lastPayment = paymentStamps[purchases[index].id]
        }
        tableView.reloadData()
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
                query = query.whereField("status", isEqualTo: "Paid")
            } else if segmentedctrl.selectedSegmentIndex == 2 {
                query = query.whereField("status", isEqualTo: "Unpaid")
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
                        status: data["status"] as? String ?? "Unpaid",
                        date: (data["date"] as? Timestamp)?.dateValue() ?? Date(),
                        shopName: self.selectedShopName ?? "Shop",
                        repairJobID: data["repairJobID"] as? String,
                        deviceModel: data["deviceModel"] as? String
                    )
                }

                self.purchases.sort(by: { $0.date > $1.date })
                self.nodataImage.isHidden = !self.purchases.isEmpty
                self.updateTotalLabels()
                self.applyPaymentStamps()
                self.backfillDeviceModels()
            }
        }
    
    
    // MARK: - Device Model Backfill

    /// Older purchase records don't carry "deviceModel", so pull it from the
    /// linked RepairJob and cache it per job ID.
    private func backfillDeviceModels() {
        let missingJobIDs = Set(purchases.compactMap { item -> String? in
            guard (item.deviceModel ?? "").isEmpty,
                  let jobID = item.repairJobID, !jobID.isEmpty,
                  deviceModelCache[jobID] == nil else { return nil }
            return jobID
        })

        guard !missingJobIDs.isEmpty else {
            applyCachedDeviceModels()
            return
        }

        let group = DispatchGroup()
        for jobID in missingJobIDs {
            group.enter()
            db.collection("RepairJobs").document(jobID).getDocument { [weak self] (snapshot, _) in
                defer { group.leave() }
                guard let self = self else { return }
                let model = snapshot?.data()?["deviceModel"] as? String ?? ""
                self.deviceModelCache[jobID] = model
            }
        }

        group.notify(queue: .main) { [weak self] in
            self?.applyCachedDeviceModels()
        }
    }

    private func applyCachedDeviceModels() {
        var didChange = false
        for index in purchases.indices {
            guard (purchases[index].deviceModel ?? "").isEmpty,
                  let jobID = purchases[index].repairJobID,
                  let model = deviceModelCache[jobID], !model.isEmpty else { continue }
            purchases[index].deviceModel = model
            didChange = true
        }
        if didChange {
            tableView.reloadData()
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
    
    
    func addLumpSumPayment(amount: Double, remainingBalance: Double, totalOwedAtTime: Double) {
        guard let shopId = selectedShopId, let ownerId = Auth.auth().currentUser?.uid else { return }
        
        let reminderNotes = reminderTF.text
        
        let paymentData: [String: Any] = [
            "amount": amount,
            "date": Timestamp(date: Date()),
            "owner_id": ownerId,
            "totalOwedAtTime": totalOwedAtTime,      // How much you owed before tapping pay
            "remainingBalance": remainingBalance,    // The balance left after this pay
            "note": reminderNotes ?? "Lump sum payment"
        ]
        
        db.collection("ShopDetails").document(shopId).collection("Payments").addDocument(data: paymentData) { [weak self] error in
            if let error = error {
                print("Error recording payment: \(error.localizedDescription)")
            } else {
                print("Payment recorded! Remaining Balance: \(remainingBalance)")
                
                DispatchQueue.main.async {
                    self?.payAmoiuntTF.text = ""
                    self?.reminderTF.text = "" // Added to clear the note as well
                    self?.payView.isHidden = true
                    self?.view.endEditing(true)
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
    
    @IBAction func payBtnTapped(_ sender: Any)
    {
        guard let amountString = payAmoiuntTF.text,
              let amountDouble = Double(amountString),
              amountDouble > 0 else { return }
        
        // 1. Calculate debt using ALL TIME data, not the filtered 'purchases'
        let unpaidItemsPool = allTimePurchases
            .filter { $0.status.lowercased() == "unpaid" }
            .reduce(0) { $0 + $1.itemCost }
        
        let totalLumpSumPaid = payments.reduce(0) { $0 + $1.amount }
        
        // This is the true balance of the shop across all dates
        let currentDebt = unpaidItemsPool - totalLumpSumPaid
        
        // 2. Validation
        if currentDebt <= 0 {
            showAlert(title: "No Debt", message: "This shop has no outstanding unpaid items to pay for.")
            return
        }
        
        if amountDouble > currentDebt {
            showAlert(title: "Limit Exceeded",
                      message: String(format: "The total outstanding balance is PKR %.2f. You cannot pay more than that.", currentDebt))
            return
        }

        // 3. Calculate remaining balance
        let remainingDebtAfterPayment = currentDebt - amountDouble

        // 4. Save to Firebase
        addLumpSumPayment(amount: amountDouble,
                          remainingBalance: remainingDebtAfterPayment,
                          totalOwedAtTime: currentDebt)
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
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        
        let selectedPurchase = purchases[indexPath.row]
        
        // 1. Verify we have a Job ID to go to
        guard let jobID = selectedPurchase.repairJobID, !jobID.isEmpty else {
            let alert = UIAlertController(title: "Notice", message: "This item is not linked to a repair job.", preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "OK", style: .default))
            self.present(alert, animated: true)
            return
        }
        
        // 2. Navigate to DetailsRepairJobViewController
        let storyBoard = UIStoryboard(name: "Main", bundle: nil)
        if let detailsVC = storyBoard.instantiateViewController(withIdentifier: "DetailsRepairJobViewController") as? DetailsRepairJobViewController {
            
            // We pass a "shell" RepairJob object containing ONLY the ID.
            // Your Details screen already has 'observeJobChanges()' which will
            // automatically fetch the full details from Firestore using this ID.
            detailsVC.repair = RepairJob(
                id: jobID,
                customerName: "Loading...",
                deviceName: "",
                repairedBy: "",
                technicianId: "",
                partName: "",
                labourCost: 0,
                partsCost: 0,
                buyingCost: 0,
                totalBill: 0,
                employeeProfit: 0,
                totalProfitCost: 0,
                status: "",
                date: Date(),
                shareType: "",
                isManualPart: false,
                labourPaymentStatus: "",
                productPaymentStatus: "",
                shopName: "",
                originalShareValue: 0
            )
            
            detailsVC.modalPresentationStyle = .fullScreen
            detailsVC.modalTransitionStyle = .coverVertical
            self.present(detailsVC, animated: true)
        }
    }
}
