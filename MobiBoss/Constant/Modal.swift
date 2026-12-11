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
    var partsCost: Double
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


/// A lump sum payment stamped onto the purchase that was the newest one
/// at the moment the shop was paid. Lets the list show "we paid the shop
/// around the time we bought this item", whether it was a half or full pay.
struct PurchasePaymentStamp {
    let amount: Double
    let date: Date
    let remainingBalance: Double
    /// Older payments that landed on the same purchase, so the cell can hint at them.
    let earlierPaymentsCount: Int

    var isFullSettlement: Bool { remainingBalance <= 0.009 }
}

struct PurchaseItem {
    let id: String
    let itemName: String
    let itemCost: Double
    let status: String
    let date: Date
    let shopName: String
    let repairJobID: String?
    var deviceModel: String?
    /// Filled in locally from the shop's Payments collection, not stored on the purchase doc.
    var lastPayment: PurchasePaymentStamp? = nil
}


struct LocalProduct: Codable {
    var id: String? // Add this to track existing Firestore docs
        let productName: String
        let partPrice: Double
        let shopName: String
       let status: String
    var originalShopName: String?
}


struct ShopPayment {
    let id: String
    let amount: Double
    let date: Date
    let note: String
    let totalOwedAtTime: Double  // NEW
    let remainingBalance: Double // NEW
}

struct EmployeePayment {
    let id: String
    let amount: Double
    let date: Date
    let note: String
    let employeeId: String
    let totalOwedAtTime: Double  // NEW
    let remainingBalance: Double // NEW
    var type: String = ""        // "Payment", "Salary Due", "Earnings", ...

    /// True when this record is cash the owner actually paid to the employee (pay or advance).
    var isCashPaid: Bool {
        if type.isEmpty { return amount > 0 } // older records saved without a type
        return type == "Payment"
    }
}
