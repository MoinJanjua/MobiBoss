//
//  Modal.swift
//  MobiBoss
//
//  Created by Moin Janjua on 03/02/2026.
//

import UIKit

enum EmployeeType: String {
    case percentage = "Profit Share (%)"
    case jobBased = "Fixed Per Job"
}

struct Employee {
    let id: String
    let name: String
    let category: String
    let shareValue: String
    let contact: String
    let joinDate: Date // Added this
}


struct RepairJob {
    let id: String
    let customerName: String
    let deviceName: String
    let repairedBy: String
    let technicianId: String
    let partName: String
    let labourCost: Double
    let partsCost: Double
    let buyingCost: Double
    let totalBill: Double
    let employeeProfit: Double
    let totalProfitCost: Double
    let status: String
    let date: Date
    let shareType: String
    let isManualPart: Bool
    let labourPaymentStatus: String
    let productPaymentStatus: String
    let shopName: String
    let originalShareValue : Double
}



struct Part {
    let id: String
    let partName: String
    let source: String
    let shopName: String
    let cost: Double
    let purchaser: String
    let status: String
    let date: Date
}


//SHop

struct Shop {
    let id: String
    let name: String
    let ownerName: String
    let contact: String
    let date: Date
}


struct PurchaseItem {
    let id: String
    let itemName: String
    let itemCost: Double
    let status: String
    let date: Date
    let shopName: String
}


struct LocalProduct: Codable {
    var id: String? // Add this to track existing Firestore docs
        let productName: String
        let partPrice: Double
        let shopName: String
}


struct ShopPayment {
    let id: String
    let amount: Double
    let date: Date
    let note: String
}
