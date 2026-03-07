//
//  DetailsRepairJobViewController.swift
//  MobiBoss
//
//  Created by Moin Janjua on 06/02/2026.
//

import UIKit
import FirebaseFirestore
import FirebaseAuth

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
    @IBOutlet weak var productstatusView: UIView!
    @IBOutlet weak var productPaymentstatusLb: UILabel!
    
    var repair: RepairJob?
    let db = Firestore.firestore()
    var jobListener: ListenerRegistration?

    override func viewDidLoad() {
        super.viewDidLoad()
        upDateUI()
        observeJobChanges()
    }

    deinit {
        jobListener?.remove()
    }

    func observeJobChanges() {
        guard let id = repair?.id else { return }
        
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
      
        productPaymentstatusLb.text = displayStatus
        // Update a label if you have one for status, e.g., statusLabel.text = displayStatus

        switch displayStatus.uppercased() {
        case "PAID":
            productstatusView.backgroundColor = .systemGreen
        case "RECEIVED", "IN-PROGRESS":
            productstatusView.backgroundColor = .systemYellow
        case "RETURN":
            productstatusView.backgroundColor = .systemGray
        default:
            productstatusView.backgroundColor = .systemRed
        }
    }

    // MARK: - NEW: Edit Action
    @IBAction func editBtnTapped(_ sender: Any) {
        let storyBoard = UIStoryboard(name: "Main", bundle: nil)
        if let editVC = storyBoard.instantiateViewController(withIdentifier: "AddRepairJobViewController") as? AddRepairJobViewController {
            
            // Pass the current repair object to the Edit screen
            editVC.jobToEdit = self.repair
            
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
                    // --- STEP 2: Update Shop Records using Collection Group ---
                    self.updateShopPurchasesViaJobID(jobId: jobId)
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
        let alert = UIAlertController(title: "Delete Job", message: "This will also remove linked costs from Shop records. Proceed?", preferredStyle: .actionSheet)
        
        alert.addAction(UIAlertAction(title: "Delete", style: .destructive, handler: { _ in
            guard let id = self.repair?.id else { return }
            
            // 1. Delete the Repair Job
            self.db.collection("RepairJobs").document(id).delete { _ in
                
                // 2. Find and Delete all linked purchases in any shop
                self.db.collectionGroup("Purchases")
                    .whereField("repairJobID", isEqualTo: id)
                    .getDocuments { snapshot, _ in
                        let batch = self.db.batch()
                        snapshot?.documents.forEach { batch.deleteDocument($0.reference) }
                        batch.commit()
                        
                        self.dismiss(animated: true)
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
