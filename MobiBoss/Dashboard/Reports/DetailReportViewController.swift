//
//  DetailReportViewController.swift
//  MobiBoss
//
//  Created by Moin Janjua on 13/02/2026.
//

import UIKit
import FirebaseFirestore

class DetailReportViewController: UIViewController {

    // MARK: - Outlets
    @IBOutlet weak var customerNameLabel: UILabel!
    @IBOutlet weak var deviceModelLabel: UILabel!
   
    @IBOutlet weak var dateLabel: UILabel!
    
    @IBOutlet weak var technicianLabel: UILabel!
    
    @IBOutlet weak var ProductPaymentstatusLabel: UILabel!
    @IBOutlet weak var productstatusView: UIView!
    
    @IBOutlet weak var labourPaymentstatusLabel: UILabel!
    @IBOutlet weak var labourstatusView: UIView!
    
    @IBOutlet weak var partUsedLabel: UILabel!
   
    @IBOutlet weak var laboutCostlb: UILabel!
    @IBOutlet weak var totalBillLabel: UILabel!
    
    @IBOutlet weak var employeePayoutLabel: UILabel!
    @IBOutlet weak var shopNetProfitLabel: UILabel! // Total Profit (Labor + Part)
    @IBOutlet weak var productsellingCost: UILabel?
    
    @IBOutlet weak var emplyeeNmae: UILabel?
    
    @IBOutlet weak var totalProfitlb: UILabel?

    // MARK: - Variables
    var job: RepairJob?
    let db = Firestore.firestore()

    override func viewDidLoad() {
        super.viewDidLoad()
        displayJobDetails()
    }

    func displayJobDetails() {
        guard let job = job else { return }
        
        // 1. Basic Information
        customerNameLabel.text = job.customerName
        deviceModelLabel.text = job.deviceName
        ProductPaymentstatusLabel.text = job.productPaymentStatus
        labourPaymentstatusLabel.text = job.labourPaymentStatus
        technicianLabel.text = job.repairedBy
        partUsedLabel.text = job.partName
        emplyeeNmae?.text = "\(job.repairedBy)'s Profit"

        // 2. Safe Extraction of Part Cost
        var partOriginalCost: Double = job.buyingCost
        let sellingPrice = Double(job.partsCost)
        
        // 3. Conditional Profit Logic
        // Only calculate profit if PAID, otherwise 0
        let actualPartProfit = (job.productPaymentStatus.lowercased() == "paid") ? (sellingPrice - partOriginalCost) : 0.0
        
        // For Labour: If unpaid, employee gets 0.
        // We calculate the shop's labor profit by subtracting employee share from total labor cost
        let rawShopLabourProfit = job.totalProfitCost // This was calculated in AddRepairJobVC
        let actualEmployeeProfit = (job.labourPaymentStatus.lowercased() == "paid") ? job.employeeProfit : 0.0
        let actualShopLabourProfit = (job.labourPaymentStatus.lowercased() == "paid") ? rawShopLabourProfit : 0.0

        // Final Calculations for the UI
        let totalProfitForOwner = actualShopLabourProfit + actualPartProfit
        
        // 4. Formatting Numbers
        productsellingCost?.text = formatCurrency(sellingPrice)
        laboutCostlb.text = formatCurrency(job.labourCost)
        
        employeePayoutLabel.text = formatCurrency(actualEmployeeProfit) // Shows 0 if unpaid
        shopNetProfitLabel.text = formatCurrency(actualShopLabourProfit) // Only adds paid labor + paid part profit
        
        totalBillLabel.text = formatCurrency(job.labourCost + job.partsCost)
        totalProfitlb?.text = formatCurrency(totalProfitForOwner)
        
        // 5. Date Formatting
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        dateLabel.text = formatter.string(from: job.date)

        // 6. UI Styling
        ProductupdateStatusUI(status: job.productPaymentStatus)
        LabourupdateStatusUI(status: job.labourPaymentStatus)
    }

    // Helper: Professional Currency Formatter
    private func formatCurrency(_ amount: Double) -> String {
        return String(format: "PKR %.0f", amount)
    }

    // Helper: Status Color Management
    private func ProductupdateStatusUI(status: String) {
        let lowerStatus = status.lowercased()
        ProductPaymentstatusLabel.text = status
        
        if lowerStatus == "paid" {
            productstatusView.backgroundColor = .systemGreen
        } else if lowerStatus == "delivered" || lowerStatus == "in-progress" {
            productstatusView.backgroundColor = .systemYellow
        } else {
            productstatusView.backgroundColor = .systemRed
        }
    }

    private func LabourupdateStatusUI(status: String) {
        let lowerStatus = status.lowercased()
        labourPaymentstatusLabel.text = status
        
        if lowerStatus == "paid" {
            labourstatusView.backgroundColor = .systemGreen
        } else if lowerStatus == "received" || lowerStatus == "delivered" {
            labourstatusView.backgroundColor = .systemYellow
        } else {
            // FIXED: Changed from productstatusView to labourstatusView
            labourstatusView.backgroundColor = .systemRed
        }
    }

    @IBAction func backbtntapped(_ sender: Any) {
        self.dismiss(animated: true, completion: nil)
    }
}
