//
//  PurchaseListTableViewCell.swift
//  MobiBoss
//
//  Created by Moin Janjua on 24/02/2026.
//

import UIKit

class PurchaseListTableViewCell: UITableViewCell {

    @IBOutlet weak var shopName: UILabel!
    @IBOutlet weak var itemNamelb: UILabel!
    @IBOutlet weak var itemCostlb: UILabel!
    @IBOutlet weak var datelb: UILabel!
    @IBOutlet weak var paymentStatusLblb: UILabel!
    @IBOutlet weak var paymentStatusView: UIView!
    @IBOutlet weak var bgView: UIView!
    var onDeleteTapped: (() -> Void)?
    
    override func awakeFromNib() {
        super.awakeFromNib()
        bgView.layer.cornerRadius = 10
        bgView.layer.shadowOpacity = 0.1
        bgView.layer.shadowRadius = 4
        bgView.layer.shadowOffset = CGSize(width: 0, height: 2)
        paymentStatusView.layer.cornerRadius = paymentStatusView.frame.height / 2
    }

    func configure(with item: PurchaseItem) {
        shopName.text = item.shopName
        itemNamelb.text = item.itemName
        itemCostlb.text = "PKR \(item.itemCost)"
        paymentStatusLblb.text = item.status.uppercased()
        
        // --- Date Formatting Fix ---
        let formatter = DateFormatter()
        formatter.dateFormat = "dd-MMM-yyyy" // Example: 24-Feb-2026
        datelb.text = formatter.string(from: item.date)
        // ----------------------------
        
        // Dynamic color based on status
        if item.status.lowercased() == "paid" {
            paymentStatusView.backgroundColor = .systemGreen
            paymentStatusLblb.textColor = .white
        } else if item.status.lowercased() == "unpaid" {
            paymentStatusView.backgroundColor = .systemRed
            paymentStatusLblb.textColor = .white
        }
        else
        {
            paymentStatusView.backgroundColor = .systemYellow
            paymentStatusLblb.textColor = .white
        }
    }
    
    @IBAction func deleteAction(_ sender: UIButton) {
            // Trigger the closure when the button is pressed
            onDeleteTapped?()
        }
    
}
