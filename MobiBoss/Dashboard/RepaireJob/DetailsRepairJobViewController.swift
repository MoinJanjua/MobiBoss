//
//  DetailsRepairJobViewController.swift
//  MobiBoss
//
//  Created by Moin Janjua on 06/02/2026.
//

import UIKit
import FirebaseFirestore
import FirebaseAuth
import NVActivityIndicatorView

class DetailsRepairJobViewController: UIViewController {

    @IBOutlet weak var customerNameLb: UILabel!
    @IBOutlet weak var deviceNmae: UILabel!
    @IBOutlet weak var repaireByLb: UILabel!
    @IBOutlet weak var partName: UILabel!
    @IBOutlet weak var partSellingCost: UILabel!
    @IBOutlet weak var labourpaymentstatuslb: UILabel!
    @IBOutlet weak var laboutCostlb: UILabel!
    @IBOutlet weak var datelb: UILabel!
    @IBOutlet weak var OwnerProfit: UILabel!
    @IBOutlet weak var totalProfit: UILabel!
    @IBOutlet weak var employeeProfittLb: UILabel!
    @IBOutlet weak var employeeName: UILabel!
    @IBOutlet weak var labourStatusstatusView: UIView!
    @IBOutlet weak var tableview: UITableView!
    @IBOutlet weak var lineItemHeight: NSLayoutConstraint!
   // @IBOutlet weak var productstatusView: UIView!
    //@IBOutlet weak var productPaymentstatusLb: UILabel!
    @IBOutlet weak var activityIndicator: NVActivityIndicatorView!
    
    var repair: RepairJob?
    // Called when the job is edited / returned / deleted so the list refreshes.
    var onDataChanged: (() -> Void)?
    let db = Firestore.firestore()
    var jobListener: ListenerRegistration?
    var localProducts: [LocalProduct] = []
    var shopName = String()
    
    override func viewDidLoad() {
        super.viewDidLoad()
        upDateUI()
        observeJobChanges()
    }
    
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        // Refresh line items just in case changes were made in the Edit screen
        if let id = repair?.id {
            fetchPurchasedParts(for: id)
        }
    }
    
    
    func updateProductsHeight()
    {
        if localProducts.count == 0
        {
            lineItemHeight.constant = 0
           
        }
        else if localProducts.count == 1
        {
            lineItemHeight.constant = 60
           
        }
        else if localProducts.count == 2
        {
            lineItemHeight.constant = 120
            
        }
        
        else if localProducts.count == 3
        {
            lineItemHeight.constant = 180
        }
    }

    deinit {
        jobListener?.remove()
    }

    func observeJobChanges() {
        guard let id = repair?.id else { return }
        fetchPurchasedParts(for: id)
        jobListener = db.collection("RepairJobs").document(id).addSnapshotListener { [weak self] snapshot, error in
                guard let self = self, let data = snapshot?.data(), snapshot?.exists == true else { return }
            
            // 1. Extract values with correct types first
            let customerName = data["customerName"] as? String ?? ""
            let deviceModel = data["deviceModel"] as? String ?? ""
            let technicianName = data["technicianName"] as? String ?? ""
            let technicianId = data["technicianId"] as? String ?? ""
            let partUsed = data["partUsed"] as? String ?? ""
            
            let labourCost = data["labourCost"] as? Double ?? 0.0
            let partsCost = data["partsCost"] as? Double ?? 0.0
            let buyingCost = data["buyingCost"] as? Double ?? 0.0
            let totalBill = data["totalBill"] as? Double ?? 0.0
            let employeeProfit = data["employeeProfit"] as? Double ?? 0.0
            let totalProfitCost = data["totalProfitCost"] as? Double ?? 0.0
            
            let status = data["productPaymentStatus"] as? String ?? ""
            let shareType = data["shareType"] as? String ?? ""
            let date = (data["date"] as? Timestamp)?.dateValue() ?? Date()
            
            let isManual = data["isManualPart"] as? Bool ?? false
            let labStatus = data["labourPaymentStatus"] as? String ?? "unpaid"
            let prodStatus = data["productPaymentStatus"] as? String ?? "unpaid"
            let shopName = data["shopName"] as? String ?? "NA"
            let originalShareValue = data["originalShareValue"] as? Double ?? 0.0

            // 2. Initialize using the EXACT order of your struct
            self.repair = RepairJob(
                id: snapshot!.documentID,
                customerName: customerName,
                deviceName: deviceModel,
                repairedBy: technicianName,
                technicianId: technicianId,
                partName: partUsed,
                labourCost: labourCost,
                partsCost: partsCost,
                buyingCost: buyingCost,
                totalBill: totalBill,
                employeeProfit: employeeProfit,
                totalProfitCost: totalProfitCost,
                status: status,
                date: date,
                shareType: shareType,
                isManualPart: isManual,
                labourPaymentStatus: labStatus,
                productPaymentStatus: prodStatus,
                shopName: shopName,
                originalShareValue: originalShareValue
            
            )
            
            DispatchQueue.main.async {
                self.upDateUI()
                self.fetchPurchasedParts(for: id)
            }
        }
    }

    func upDateUI() {
        guard let job = repair else { return }
        
        customerNameLb.text = job.customerName
        deviceNmae.text = job.deviceName
        repaireByLb.text = "\(job.repairedBy)\n\(job.shareType) - \(job.originalShareValue)"
        partName.text = job.partName
            
            partSellingCost.text = formatPKR(job.partsCost)
            laboutCostlb.text = formatPKR(job.labourCost)
            
            // 1. Calculate Product Profit
          
            // 2. Calculate Labour Profits (Only if labour is paid)
            let isLabourPaid = (job.labourPaymentStatus.lowercased() == "paid")
            
            let displayEmployeeProfit = isLabourPaid ? job.employeeProfit : 0.0
            // job.totalProfitCost contains the Owner's share of labour (e.g., 50 PKR)
            let displayOwnerLabourProfit = isLabourPaid ? job.totalProfitCost : 0.0
            
            employeeProfittLb.text = formatPKR(displayEmployeeProfit)
            employeeName.text = "\(job.repairedBy)'s Profit"
            
            // OWNER PROFIT LABEL: Should show the 50 PKR (Labour Share)
            OwnerProfit.text = formatPKR(displayOwnerLabourProfit)
            
            // 3. TOTAL PROFIT LABEL: Product Profit + Owner Labour Share
            // Example: 100 (Product) + 50 (Owner Labour) = 150
            let finalTotalProfit = displayOwnerLabourProfit
            totalProfit.text = formatPKR(finalTotalProfit)
        
        // 3. Status and Dates
        employeeName.text = "\(job.repairedBy)'s Profit"
        
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        datelb.text = formatter.string(from: job.date)
        
        updateStatusUI(status: job.labourPaymentStatus)
        ProductupdateStatusUI(status:  job.productPaymentStatus)
    }

    // Helper function to format 2750 -> "PKR 2750.00"
    func formatPKR(_ amount: Double) -> String {
        return String(format: "PKR %.2f", amount)
    }
    func updateStatusUI(status: String) {
        // If the status is empty, it means the Firebase key "status" wasn't found
        let displayStatus = status.isEmpty ? "Unknown" : status
      
        labourpaymentstatuslb.text = displayStatus
        // Update a label if you have one for status, e.g., statusLabel.text = displayStatus

        switch displayStatus.uppercased() {
        case "PAID":
            labourStatusstatusView.backgroundColor = .systemGreen
        case "RECEIVED", "DELIVERED":
            labourStatusstatusView.backgroundColor = .systemYellow
        case "RETURN":
            labourStatusstatusView.backgroundColor = .systemGray
        default:
            labourStatusstatusView.backgroundColor = .systemRed
        }
    }
    
    func ProductupdateStatusUI(status: String) {
        // If the status is empty, it means the Firebase key "status" wasn't found
        let displayStatus = status.isEmpty ? "Unknown" : status
      
    }

    // MARK: - NEW: Edit Action
    @IBAction func editBtnTapped(_ sender: Any) {
        let storyBoard = UIStoryboard(name: "Main", bundle: nil)
        if let editVC = storyBoard.instantiateViewController(withIdentifier: "AddRepairJobViewController") as? AddRepairJobViewController {
            
            // Pass the current repair object to the Edit screen
            editVC.jobToEdit = self.repair
            // Forward the refresh signal up to the list when the edit is saved.
            editVC.onDataChanged = self.onDataChanged

            editVC.modalPresentationStyle = .fullScreen
            editVC.modalTransitionStyle = .crossDissolve
            self.present(editVC, animated: true)
        }
    }

    // MARK: - Actions
    @IBAction func returnBtnTapped(_ sender: Any) {
        guard let job = repair else { return }
        let jobId = job.id
        
        let alert = UIAlertController(title: "Process Return?",
                                      message: "This will zero out profits in Repair records and costs in Shop records. Continue?",
                                      preferredStyle: .alert)
        
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Confirm Return", style: .destructive, handler: { _ in
            
            // --- STEP 1: Update RepairJobs Table ---
            let repairUpdate: [String: Any] = [
                "labourPaymentStatus": "RETURN",
                "productPaymentStatus": "RETURN",
                "totalProfitCost": 0.0,
                "employeeProfit": 0.0,
                "totalBill": 0.0,
                "partsCost": 0.0
            ]
            
            self.db.collection("RepairJobs").document(jobId).updateData(repairUpdate) { error in
                if let err = error {
                    print("DEBUG: RepairJob update failed: \(err.localizedDescription)")
                } else {
                    print("DEBUG: RepairJob updated successfully.")
                    // The job changed — let the list know it should refresh.
                    self.onDataChanged?()
                    // --- STEP 2: Update Shop Records using Collection Group ---
                    self.updateShopPurchasesViaJobID(jobId: jobId)
                    // Inside returnBtnTapped -> Confirm Return handler
                    self.db.collection("EmployeePayments")
                        .whereField("repairJobID", isEqualTo: jobId)
                        .getDocuments { snapshot, _ in
                            for doc in snapshot?.documents ?? [] {
                                doc.reference.updateData(["amountPaid": 0.0, "type": "Return/Cancelled"])
                            }
                        }
                }
            }
        }))
        
        present(alert, animated: true)
    }

    private func updateShopPurchasesViaJobID(jobId: String) {
        // collectionGroup looks through EVERY "Purchases" subcollection in the whole database
        db.collectionGroup("Purchases")
            .whereField("repairJobID", isEqualTo: jobId)
            .getDocuments { (snapshot, error) in
                
                if let error = error {
                    print("DEBUG: CollectionGroup Error: \(error.localizedDescription)")
                    return
                }
                
                guard let documents = snapshot?.documents, !documents.isEmpty else {
                    print("DEBUG: No linked parts found in any shop for JobID: \(jobId)")
                    return
                }
                
                let batch = self.db.batch()
                for doc in documents {
                    print("DEBUG: Found part to return in shop: \(doc.reference.path)")
                    batch.updateData([
                        "status": "Return",
                        "itemCost": 0.0
                    ], forDocument: doc.reference)
                }
                
                batch.commit { error in
                    if let err = error {
                        print("DEBUG: Shop Batch Update failed: \(err.localizedDescription)")
                    } else {
                        print("DEBUG: Successfully updated \(documents.count) shop records via Collection Group.")
                    }
                }
            }
    }
    
    private func syncReturnToShopPurchases(jobID: String, ownerID: String) {
        // We use a Collection Group query or iterate through shops to find the parts linked to this JobID
        // For simplicity, we'll look into the Shop listed in the Job
        let cleanShopName = self.repair?.shopName.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        shopName = cleanShopName
        db.collection("ShopDetails")
            .whereField("owner_id", isEqualTo: ownerID)
            .whereField("shopName", isEqualTo: cleanShopName)
            .getDocuments { snapshot, error in
                
                guard let shopDoc = snapshot?.documents.first else {
                    print("DEBUG: Shop '\(cleanShopName)' not found for sync")
                    return
                }
                
                // Find all purchases linked to this specific Repair Job ID
                shopDoc.reference.collection("Purchases")
                    .whereField("repairJobID", isEqualTo: jobID)
                    .getDocuments { pSnapshot, pError in
                        
                        guard let purchaseDocs = pSnapshot?.documents else { return }
                        
                        let batch = self.db.batch()
                        
                        for doc in purchaseDocs {
                            let docRef = doc.reference
                            batch.updateData([
                                "status": "Return",
                                "itemCost": 0.0
                            ], forDocument: docRef)
                        }
                        
                        // Commit all updates at once
                        batch.commit { error in
                            if let error = error {
                                print("DEBUG: Batch update failed: \(error.localizedDescription)")
                            } else {
                                print("DEBUG: Successfully zeroed out \(purchaseDocs.count) parts in Shop records.")
                            }
                        }
                    }
            }
    }
    
    
    
    @IBAction func deleteBtnTapped(_ sender: Any) {
        let alert = UIAlertController(title: "Delete Job", message: "This will remove this job from records, linked shop costs, and employee earnings. Proceed?", preferredStyle: .actionSheet)
        
        alert.addAction(UIAlertAction(title: "Delete", style: .destructive, handler: { _ in
            guard let id = self.repair?.id else { return }
            
            // 1. Delete the Repair Job Document
            self.db.collection("RepairJobs").document(id).delete { error in
                if let error = error {
                    print("DEBUG: Error deleting job: \(error.localizedDescription)")
                    return
                }
                
                let batch = self.db.batch()
                let dispatchGroup = DispatchGroup()

                // 2. Find and Delete linked Shop Purchases
                dispatchGroup.enter()
                self.db.collectionGroup("Purchases")
                    .whereField("repairJobID", isEqualTo: id)
                    .getDocuments { snapshot, _ in
                        snapshot?.documents.forEach { batch.deleteDocument($0.reference) }
                        dispatchGroup.leave()
                    }

                // 3. Find and Delete linked Employee Earnings History
                dispatchGroup.enter()
                self.db.collection("EmployeePayments")
                    .whereField("repairJobID", isEqualTo: id)
                    .getDocuments { snapshot, _ in
                        snapshot?.documents.forEach { batch.deleteDocument($0.reference) }
                        dispatchGroup.leave()
                    }

                // 4. Commit all deletions and dismiss
                dispatchGroup.notify(queue: .main) {
                    batch.commit { error in
                        if let error = error {
                            print("DEBUG: Batch delete failed: \(error.localizedDescription)")
                        } else {
                            print("DEBUG: Successfully deleted job, shop records, and employee earnings.")
                            // Job removed — refresh the list when we go back.
                            self.onDataChanged?()
                            self.dismiss(animated: true)
                        }
                    }
                }
            }
        }))
        
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        present(alert, animated: true)
    }
    @IBAction func backbtntapped(_ sender: Any) {
        self.dismiss(animated: true, completion: nil)
    }
}


extension DetailsRepairJobViewController:UITableViewDelegate, UITableViewDataSource
{
    
    
    private func fetchPurchasedParts(for jobID: String) {
        print("DEBUG: Starting fetch for JobID: \(jobID)") // Check if this prints
        guard let ownerID = Auth.auth().currentUser?.uid else { return }
        
        self.activityIndicator.startAnimating()
        
        db.collectionGroup("Purchases")
            .whereField("repairJobID", isEqualTo: jobID)
            .getDocuments { (snapshot, error) in
                
                DispatchQueue.main.async {
                    self.activityIndicator.stopAnimating()
                    
                    if let error = error {
                        print("DEBUG: Firestore Error: \(error.localizedDescription)")
                        return
                    }
                    
                    let count = snapshot?.documents.count ?? 0
                    print("DEBUG: Documents found: \(count)") // If this is 0, the query criteria didn't match anything
                    
                    if count == 0 {
                        // Try a secondary check: Are there any purchases at all?
                        print("DEBUG: No parts found for this jobID. Check if 'repairJobID' exists in Firestore.")
                    }

                    self.localProducts = snapshot?.documents.compactMap { doc -> LocalProduct? in
                        let data = doc.data()
                        
                        // The Purchase doc is at: ShopDetails/{shopID}/Purchases/{purchaseID}
                        // We need to look up to the ShopDetails document.
                        // doc.reference.parent is the "Purchases" collection
                        // doc.reference.parent.parent is the specific "ShopDetails" document reference
                        let shopRef = doc.reference.parent.parent
                        
                        // We can't do an async fetch inside a compactMap easily,
                        // but luckily your database structure seems to duplicate some info or
                        // we can use a DispatchGroup if needed.
                        // HOWEVER, the easiest fix is to fetch the shopName from the parent data:
                        
                        return LocalProduct(
                            id: doc.documentID,
                            productName: data["itemName"] as? String ?? "",
                            partPrice: data["itemCost"] as? Double ?? 0.0,
                            // Fallback to the job's shopName if individual lookup isn't available
                            shopName: data["shopName"] as? String ?? (self.repair?.shopName ?? "N/A"),
                            status: data["status"] as? String ?? ""
                        )
                    } ?? []
                    self.tableview.reloadData()
                    self.updateProductsHeight()
                   // self.updateProductsHeight()
                   // self.updateTotalCosts()
                }
            }
    }
    
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
            return localProducts.count
        }
        
        func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
            let cell = tableView.dequeueReusableCell(withIdentifier: "cell", for: indexPath) as! LocalProductsTableViewCell
            let item = localProducts[indexPath.row]
            cell.ProductNamelb?.text = item.productName
            cell.shopNamelb?.text =  item.shopName
            cell.partPricelb.text = "PKR \n\(item.partPrice)"
            cell.statuslb.text = item.status
            
            if item.status == "Paid"
            {
                cell.statuslb.textColor = .systemGreen
            }
            else
            {
                cell.statuslb.textColor = .systemRed
            }
            
            return cell
        }
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        60
    }
            
}
